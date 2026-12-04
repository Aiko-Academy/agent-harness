#!/usr/bin/env bash
# Temoin de l'AIGUILLAGE par tache x FOURNISSEUR (dimension executable, slots par capacite).
#
# Prouve : (a) une table de routage LISIBLE (engine-routing.json rendu par router.py table), et
# (b) un geste CODABLE propose en LOCAL plutot qu'a la frontiere. Les verdicts sont APPARIES a leur
# oppose : un codable DOIT etre local ET un livrable regulateur DOIT etre frontiere-qualite. Une panne
# de resolveur qui rendrait tout pareil echoue sur la paire. N'ouvre aucun reseau, n'appelle aucun modele.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
AIG="${AIG:-$REPO/harness/engine/router.py}"
CONTRAT="${CONTRAT:-$REPO/harness/engine/engine-routing.json}"
[ -r "$AIG" ] || { echo "resolveur introuvable: $AIG" >&2; exit 2; }
[ -r "$CONTRAT" ] || { echo "contrat introuvable: $CONTRAT" >&2; exit 2; }

export HARNESS_WORKSPACES_LOURDS="projet-lourd"   # un workspace lourd route vers le noeud de calcul

PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); printf 'OK    %s\n' "$1"; }
non()  { FAIL=$((FAIL+1)); printf 'ECHEC %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }

resol() { python3 "$AIG" aiguiller --contrat "$CONTRAT" --json --signal "$1" ${2:+--workspace "$2"} \
  | python3 -c 'import sys,json;d=json.load(sys.stdin);print(d["portee"],d["moteur"],d["fournisseur"])'; }

cas() { # $1 libelle ; $2 signal ; $3 portee attendue ; $4 moteur attendu ; [$5 workspace]
  local lab="$1" sig="$2" pa="$3" ma="$4" ws="${5:-}" out p m f
  out="$(resol "$sig" "$ws")"; read -r p m f <<<"$out"
  if [ "$p" = "$pa" ] && [ "$m" = "$ma" ]; then ok "$lab ($sig -> $p/$m)"; else
    non "$lab ($sig)" "obtenu $p/$m/$f, attendu $pa/$ma"; fi
}

echo "== (a) table de routage lisible =="
TABLE="$(python3 "$AIG" table --contrat "$CONTRAT" 2>&1)"
for motif in "Moteurs LOCAUX" "local-poste" "local-calcul" "Slots FRONTIERE" \
             "frontiere-qualite" "frontiere-multimodal" "frontiere-code-masse"; do
  printf '%s' "$TABLE" | grep -q -- "$motif" && ok "table porte <$motif>" || non "table sans <$motif>"
done

echo ""
echo "== (b) verdicts appaires (une panne ne peut pas rendre tout pareil) =="
cas "codable                -> LOCAL/poste       " "refactor du service X"       local     local-poste
cas "codable (lourd)        -> LOCAL/calcul      " "ecrire un test unitaire"     local     local-calcul    projet-lourd
cas "livrable regulateur    -> FRONTIERE/qualite " "livrable regulateur enjeu"   frontiere frontiere-qualite
cas "multimodal/PDF         -> FRONTIERE/multimod" "lecture PDF et Office"       frontiere frontiere-multimodal
cas "code trop gros local   -> FRONTIERE/code-m. " "gros-contexte-codable"       frontiere frontiere-code-masse
cas "renommage de masse     -> LOCAL (pas un slot)" "renommage de masse"         local     local-poste
cas "sensible codable       -> LOCAL meme machine" "refactor sur dossier sensible" local   local-poste

echo "----"
printf 'aiguillage par fournisseur : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
