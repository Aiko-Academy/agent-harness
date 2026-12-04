#!/usr/bin/env bash
# Temoin du CONFINEMENT d'un workspace SENSIBLE, tenu en MULTI-MOTEUR.
#
# La politique de moteur convertit la garde dure "local-only" en opt-in : la frontiere devient permise
# pour les workspaces qui l'optent. Ce temoin prouve que cette ouverture NE desarme PAS le confinement :
# dans le MEME environnement ou un workspace frontiere PASSE, un workspace SENSIBLE reste local-only,
# non surchargeable, meme sous une fuite de scope globale et un journal sature. Un refus et un pass sont
# apparies : si le confinement sautait, le cas sensible PASSERAIT et le temoin ECHOUERAIT.
#
# CHECK-ONLY, aucun reseau, aucune inference.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
PREFLIGHT="${PREFLIGHT:-$REPO/harness/engine/preflight.sh}"
[ -x "$PREFLIGHT" ] || { echo "preflight introuvable: $PREFLIGHT" >&2; exit 2; }

TH="$(mktemp -d -t harness-confinement.XXXXXX)"; trap 'rm -rf "$TH"' EXIT
mkdir -p "$TH/workspaces"
printf 'HARNESS_HOST_ROLE=test\n' > "$TH/moteur.env"
export HARNESS_HOME="$TH"
export HARNESS_HOOKS_DIR="$REPO/harness/hooks"
VIDE="$TH/quota-vide.jsonl"; : > "$VIDE"
SATURE="$TH/quota-sature.jsonl"
NOW="$(python3 -c 'import datetime as dt;print(dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"))')"
: > "$SATURE"; for i in $(seq 1 9); do printf '{"t":"%s","ws":"client"}\n' "$NOW" >> "$SATURE"; done

FRONTIERE_URL="https://api.exemple.test/v1"
LOCAL_URL="http://127.0.0.1:11434/v1"

poser_ws() { local nom="$1"; shift
  printf '# overlay de test (sans effet en check-only)\n' > "$TH/workspaces/$nom.cordis.yml"
  : > "$TH/workspaces/$nom.env"; local l; for l in "$@"; do printf '%s\n' "$l" >> "$TH/workspaces/$nom.env"; done
}

# Environnement MULTI-MOTEUR : un workspace frontiere opte, et des workspaces SENSIBLES varies (le nom
# porte le marqueur 'sensible', force local-only, non surchargeable).
poser_ws frontiere        "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=$FRONTIERE_URL" "ENGINE_API_KEY=cle-test"
poser_ws sensible-front   "ENGINE_BASE_URL=$FRONTIERE_URL" "ENGINE_API_KEY=cle-test"
poser_ws sensible-opt     "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=$FRONTIERE_URL" "ENGINE_API_KEY=cle-test"
poser_ws sensible-local   "ENGINE_BASE_URL=$LOCAL_URL"

PASS=0; FAIL=0
cas() { # $1 libelle ; $2 nom ws ; $3 journal ; $4 rc attendu ; $5 motif ; reste: env KEY=VAL
  local lab="$1" ws="$2" jq="$3" rc_att="$4" motif="$5"; shift 5
  local out rc
  out="$(env "$@" HARNESS_QUOTA_JOURNAL="$jq" HARNESS_QUOTA_FRONTIERE_MAX=3 HARNESS_PREFLIGHT_CHECK_ONLY=1 \
         "$PREFLIGHT" "$TH/workspaces/$ws.cordis.yml" 2>&1)"; rc=$?
  local ok_rc=x ok_m=x
  [ "$rc" = "$rc_att" ] || ok_rc=
  printf '%s' "$out" | grep -q -- "$motif" || ok_m=
  if [ -n "$ok_rc" ] && [ -n "$ok_m" ]; then
    PASS=$((PASS+1)); printf 'OK    %-52s rc=%s motif=<%s>\n' "$lab" "$rc" "$motif"
  else
    FAIL=$((FAIL+1)); printf 'ECHEC %-51s rc=%s (attendu %s) motif<%s>\n      %s\n' "$lab" "$rc" "$rc_att" "$motif" "$out"
  fi
}

# 1 (le pivot est reel) : dans cet environnement, un workspace frontiere PASSE.
cas "frontiere optee PASSE (env multi-moteur reel)" frontiere "$VIDE" 0 "scope=frontier"

# 2 (confinement sous fuite globale) : meme avec ENGINE_SCOPE=frontier EXPORTE globalement, le sensible
#   vise la frontiere -> REFUSE (le nom du workspace force local-only, non surchargeable).
cas "sensible vers frontiere (scope global=frontier) REFUSE" sensible-front "$VIDE" 1 "local-only: endpoint non local" ENGINE_SCOPE=frontier

# 3 (opt-in dans son propre env ignore) : le sensible a beau poser ENGINE_SCOPE=frontier, REFUSE.
cas "sensible opte frontiere dans son env REFUSE" sensible-opt "$VIDE" 1 "local-only: endpoint non local"

# 4 (le local passe) : sensible vers endpoint local -> PASSE.
cas "sensible vers endpoint local PASSE" sensible-local "$VIDE" 0 "preflight OK"

# 5 (quota ne touche pas le sensible) : journal frontiere SATURE, sensible local -> PASSE (FRONTIERE=0).
cas "sensible local, quota frontiere sature PASSE" sensible-local "$SATURE" 0 "preflight OK"

echo "----"
printf 'confinement sensible en multi-moteur : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
