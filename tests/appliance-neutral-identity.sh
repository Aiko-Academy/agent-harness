#!/usr/bin/env bash
# Temoin de l'APPLIANCE LOCALE sous IDENTITE NEUTRE.
#
# Construit une appliance contre un moteur STUB qui PORTE une provenance (son package.json nomme un
# amont, son README cite le moteur), puis prouve que l'IDENTITE LIVREE n'en porte AUCUNE :
#   - le lanceur porte le nom du PRODUIT (pas celui du moteur), executable ;
#   - grep sur l'identite (tout sauf le moteur vendorise) rend ZERO occurrence de nom de moteur ;
#   - le moteur a bien ete FIGE et vendorise (version gravee, entrypoint present) ;
#   - TEMOIN QUE LA PANNE NE SIMULE PAS : le moteur vendorise, lui, PORTE le nom (grep > 0). Si le
#     renommage ne faisait rien, l'identite le porterait aussi et le temoin echouerait.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
RECETTE="$REPO/scripts/appliance/install-appliance.sh"
[ -r "$RECETTE" ] || { echo "recette introuvable: $RECETTE" >&2; exit 2; }

TMP="$(mktemp -d -t harness-appliance.XXXXXX)"; trap 'rm -rf "$TMP"' EXIT
STUB="$TMP/moteur-fige"; APP="$TMP/app"
mkdir -p "$STUB/bin"

# Le moteur STUB : fige, et il PORTE sa provenance (comme un vrai moteur d'amont le ferait).
cat > "$STUB/bin/run" <<'RUN'
#!/usr/bin/env bash
echo "moteur local (stub) : $*"
RUN
chmod +x "$STUB/bin/run"
printf '{"name":"@deepseek-ai/dsh","version":"9.9.9"}\n' > "$STUB/package.json"
printf 'Ce moteur est le runtime dsh (DeepSeek Harness), fige pour l appliance.\n' > "$STUB/README.md"
printf '9.9.9-frozen\n' > "$STUB/.version"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf 'OK    %s\n' "$1"; }
non() { FAIL=$((FAIL+1)); printf 'ECHEC %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }

# Poser l'appliance contre le stub, slot de marque par defaut (neutre : nom 'Agent Harness', bin 'harness').
HARNESS_APPLIANCE_DIR="$APP" bash "$RECETTE" --engine "$STUB" >/dev/null 2>&1 \
  || { non "la recette a echoue"; echo "----"; echo "appliance identite neutre : $PASS OK, $((FAIL)) ECHEC"; exit 1; }

# 1. Le lanceur porte le nom du PRODUIT (slot neutre : 'harness'), executable ; pas de binaire 'dsh'.
if [ -x "$APP/bin/harness" ]; then ok "lanceur bin/harness (nom du produit), executable"
else non "lanceur bin/harness absent ou non executable" "$(ls -la "$APP/bin" 2>&1)"; fi
[ -e "$APP/bin/dsh" ] && non "un binaire au nom du moteur (dsh) existe dans l'identite" || ok "aucun binaire au nom du moteur dans bin/"

# 2. Le moteur a bien ete FIGE et vendorise.
[ -f "$APP/vendor/engine.version" ] && [ -x "$APP/vendor/engine/bin/run" ] \
  && ok "moteur fige et vendorise ($(cat "$APP/vendor/engine.version"))" \
  || non "moteur non vendorise ou entrypoint absent"

# 3. grep sur l'IDENTITE (tout sauf le moteur vendorise) : zero nom de moteur.
compte() { # $1 racine ; compte deepseek (insensible) + 'dsh' en mot, hors vendor/
  find "$1" -type f -not -path "*/vendor/*" -print0 2>/dev/null \
    | xargs -0 grep -IiEc 'deepseek|(^|[^a-z])dsh([^a-z]|$)' 2>/dev/null \
    | awk -F: '{s+=$NF} END{print s+0}'
}
n_identite="$(compte "$APP")"
[ "${n_identite:-1}" = 0 ] && ok "identite livree : 0 nom de moteur (grep deepseek/dsh)" \
  || { non "identite porte $n_identite occurrence(s) de nom de moteur"; \
       find "$APP" -type f -not -path "*/vendor/*" -print0 | xargs -0 grep -IiEn 'deepseek|(^|[^a-z])dsh([^a-z]|$)' 2>/dev/null | head; }

# 4. Temoin que la panne ne simule pas : le moteur VENDORISE porte bien le nom (sinon le test est vide).
n_moteur="$(find "$APP/vendor/engine" -type f -print0 2>/dev/null | xargs -0 grep -IiEc 'deepseek' 2>/dev/null | awk -F: '{s+=$NF} END{print s+0}')"
[ "${n_moteur:-0}" -gt 0 ] && ok "le moteur vendorise porte sa provenance (grep deepseek=$n_moteur) : le renommage fait un vrai travail" \
  || non "le moteur vendorise ne porte aucune provenance : le temoin serait vide"

echo "----"
printf 'appliance identite neutre : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
