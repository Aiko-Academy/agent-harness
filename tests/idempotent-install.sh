#!/usr/bin/env bash
# Temoin de la POSE FORWARD-DEPLOY : idempotente, et le contrat ENGINE_* valide sans secret versionne.
#
# Prouve, sans toucher le runtime reel du poste (HARNESS_RUNTIME_DIR temporaire) :
#   - la pose des gardes + competences passe le self-test (chaque garde eprouve par deux cas) ;
#   - une seconde pose ne diverge pas (0 a poser : idempotente) ;
#   - reprendre un poste deja garde par un AUTRE harnais preserve ses gardes et ses cles ;
#   - le preflight valide le contrat ENGINE_* en CHECK-ONLY sur un overlay d'exemple SANS secret ;
#   - aucun secret n'est versionne (seul engine.env.example, avec des placeholders, est dans git).
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
POSER="$REPO/scripts/install-harness.sh"
PREFLIGHT="$REPO/harness/engine/preflight.sh"
[ -r "$POSER" ] || { echo "poser-harnais introuvable: $POSER" >&2; exit 2; }
[ -r "$PREFLIGHT" ] || { echo "preflight introuvable: $PREFLIGHT" >&2; exit 2; }

TR="$(mktemp -d -t harness-runtime.XXXXXX)"
TH="$(mktemp -d -t harness-home.XXXXXX)"
trap 'rm -rf "$TR" "$TH" "$VOISIN"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf 'OK    %s\n' "$1"; }
non() { FAIL=$((FAIL+1)); printf 'ECHEC %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }

# 1. Premiere pose (--execute) dans un runtime temporaire : le self-test doit etre vert.
out1="$(HARNESS_RUNTIME_DIR="$TR" bash "$POSER" --execute 2>&1)"
printf '%s' "$out1" | grep -q "self-test vert" && ok "pose initiale : self-test vert" \
  || non "pose initiale : self-test non vert" "$(printf '%s' "$out1" | tail -3)"

# 2. Reprise d'un poste DEJA garde par un autre harnais : nos gardes se branchent, LES SIENNES
#    survivent, et une cle reglee par l'utilisateur survit. C'est le geste maladresse du 2026-10-10,
#    rendu comme un succes par une pose qui remplacait toute la cle hooks.
VOISIN="$(mktemp -d -t harnais-voisin.XXXXXX)"
mkdir -p "$VOISIN/hooks"
printf '#!/bin/sh\nexit 0\n' > "$VOISIN/hooks/garde-du-voisin.py"
chmod +x "$VOISIN/hooks/garde-du-voisin.py"
GARDE="$VOISIN/hooks/garde-du-voisin.py"
python3 "$ICI/workstation-already-guarded.py" "$TR/settings.json" "$VOISIN/hooks" >/dev/null
outv="$(HARNESS_RUNTIME_DIR="$TR" bash "$POSER" --execute 2>&1)"
if python3 -c "
import json,sys
c=json.load(open(sys.argv[1],encoding='utf-8'))
cmdes={h.get('command','') for g in c.get('hooks',{}).get('PreToolUse',[]) for h in g.get('hooks',[])}
sys.exit(0 if any(sys.argv[2] in x for x in cmdes) else 1)" "$TR/settings.json" "$GARDE"; then
  ok "la garde du voisin reste branchee apres notre passe"
else
  non "la garde du voisin a ete debranchee par notre passe" "$(printf '%s' "$outv" | grep settings | tail -3)"
fi
if python3 -c "
import json,sys
c=json.load(open(sys.argv[1],encoding='utf-8'))
sys.exit(0 if c.get('theme')=='choisi-par-l-utilisateur' else 1)" "$TR/settings.json"; then
  ok "une cle reglee par l'utilisateur survit a la pose"
else
  non "une cle de settings.json a ecrase le reglage de l'utilisateur"
fi

# 2bis. Seconde pose : idempotente (0 a poser).
out2="$(HARNESS_RUNTIME_DIR="$TR" bash "$POSER" --execute 2>&1)"
res="$(printf '%s' "$out2" | grep -o 'resultat : [0-9]* a poser' | grep -o '[0-9]*' | head -1)"
[ "${res:-x}" = 0 ] && ok "seconde pose : idempotente (0 a poser)" \
  || non "seconde pose : $res a poser (attendu 0)" "$(printf '%s' "$out2" | grep resultat)"

# 3. Contrat ENGINE_* valide en CHECK-ONLY, overlay d'exemple SANS secret.
mkdir -p "$TH/workspaces"
printf 'HARNESS_HOST_ROLE=exemple\n' > "$TH/moteur.env"
printf 'ENGINE_SCOPE=local-only\nENGINE_BASE_URL=http://127.0.0.1:11434/v1\nENGINE_API_KEY=local\n' \
  > "$TH/workspaces/exemple.env"
printf '# overlay client d exemple\n' > "$TH/workspaces/exemple.cordis.yml"
out3="$(HARNESS_HOME="$TH" HARNESS_HOOKS_DIR="$REPO/harness/hooks" HARNESS_PREFLIGHT_CHECK_ONLY=1 \
        bash "$PREFLIGHT" "$TH/workspaces/exemple.cordis.yml" 2>&1)"; rc=$?
if [ "$rc" = 0 ] && printf '%s' "$out3" | grep -q "preflight OK" && printf '%s' "$out3" | grep -q "CHECK-ONLY"; then
  ok "contrat ENGINE_* valide en CHECK-ONLY (sans secret)"
else
  non "contrat ENGINE_* : CHECK-ONLY non vert (rc=$rc)" "$out3"
fi

# 4. Aucun secret versionne : git ne suit que engine.env.example (placeholders), jamais moteur.env.
suivis="$(git -C "$REPO" ls-files 'harness/engine/*.env*' 2>/dev/null)"
if printf '%s\n' "$suivis" | grep -q 'engine.env.example$' && ! printf '%s\n' "$suivis" | grep -qx 'harness/engine/moteur.env'; then
  ok "aucun secret versionne (seul engine.env.example, placeholders)"
else
  non "fichier d env versionne inattendu" "$suivis"
fi
# La cle d'exemple est la sentinelle, pas une vraie cle.
if grep -q '^ENGINE_API_KEY=local$' "$REPO/harness/engine/engine.env.example"; then
  ok "engine.env.example : cle sentinelle (pas de vraie cle)"
else
  non "engine.env.example : cle non sentinelle"
fi

echo "----"
printf 'pose forward-deploy idempotente : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
