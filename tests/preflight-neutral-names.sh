#!/usr/bin/env bash
# Temoin du contrat de configuration NEUTRE (provenance) : le preflight enforce la politique de moteur
# sous les seuls ENGINE_* (aucun nom de moteur dans le contrat), et la couche moteur ne porte AUCUN nom
# de moteur dans son identite (ni DEEPSEEK_*, ni un binaire d'un moteur, ni un paquet de fournisseur).
#
# Deux volets : (a) ENGINE_* pilote le preflight (scope + endpoint), un pass et un refus apparies ;
# (b) grep de provenance sur la couche moteur -> zero occurrence d'un nom de moteur.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
PREFLIGHT="${PREFLIGHT:-$REPO/harness/engine/preflight.sh}"
[ -x "$PREFLIGHT" ] || { echo "preflight introuvable: $PREFLIGHT" >&2; exit 2; }

TH="$(mktemp -d -t harness-neutre.XXXXXX)"; trap 'rm -rf "$TH"' EXIT
mkdir -p "$TH/workspaces"
printf 'HARNESS_HOST_ROLE=test\n' > "$TH/moteur.env"
export HARNESS_HOME="$TH"
export HARNESS_HOOKS_DIR="$REPO/harness/hooks"
export HARNESS_QUOTA_JOURNAL="$TH/quota-vide.jsonl"; : > "$HARNESS_QUOTA_JOURNAL"

FRONTIERE_URL="https://api.exemple.test/v1"
LOCAL_URL="http://127.0.0.1:11434/v1"

poser() { local nom="$1"; shift
  printf '# overlay de test\n' > "$TH/workspaces/$nom.cordis.yml"
  : > "$TH/workspaces/$nom.env"; local l; for l in "$@"; do printf '%s\n' "$l" >> "$TH/workspaces/$nom.env"; done
}
PASS=0; FAIL=0
cas() { # $1 libelle ; $2 nom ; $3 rc ; $4 motif
  local out rc
  out="$(HARNESS_PREFLIGHT_CHECK_ONLY=1 "$PREFLIGHT" "$TH/workspaces/$2.cordis.yml" 2>&1)"; rc=$?
  local ok_rc=x ok_m=x
  [ "$rc" = "$3" ] || ok_rc=
  printf '%s' "$out" | grep -q -- "$4" || ok_m=
  if [ -n "$ok_rc" ] && [ -n "$ok_m" ]; then PASS=$((PASS+1)); printf 'OK    %-46s rc=%s\n' "$1" "$rc"
  else FAIL=$((FAIL+1)); printf 'ECHEC %-45s rc=%s (attendu %s) motif<%s>\n      %s\n' "$1" "$rc" "$3" "$4" "$out"; fi
}

echo "== (a) le contrat NEUTRE ENGINE_* pilote le preflight =="
poser n-frontier "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=$FRONTIERE_URL" "ENGINE_API_KEY=cle-test"
cas "ENGINE_* frontiere optee            -> PASSE" n-frontier 0 "scope=frontier"
poser n-noopt "ENGINE_BASE_URL=$FRONTIERE_URL"
cas "ENGINE_* sans opt-in (frontiere)    -> REFUSE" n-noopt 1 "local-only: endpoint non local"
poser n-local "ENGINE_SCOPE=local-only" "ENGINE_BASE_URL=$LOCAL_URL"
cas "ENGINE_* endpoint local             -> PASSE" n-local 0 "preflight OK"
poser n-notls "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=http://gw.exemple.test/v1" "ENGINE_API_KEY=cle"
cas "ENGINE_* frontiere sans TLS         -> REFUSE" n-notls 1 "sans TLS"

echo ""
echo "== (b) provenance : aucun nom de moteur dans l'identite de la couche moteur =="
# Termes qui nommeraient un moteur ou un amont precis dans l'identite du produit. On compte (grep -c
# echoue ouvert avec pipefail) ; zero attendu. Les tarifs et endpoints sont des placeholders/capacite.
MOTS='DEEPSEEK_|@deepseek-ai|npx -y @|dsh-preflight|dsh-hook-normalize|DSH_ENGINE_SCOPE'
n="$(grep -rIE -- "$MOTS" "$REPO/harness/engine" 2>/dev/null | grep -cv '^[[:space:]]*#' || true)"
case "$n" in ''|*[!0-9]*) n=0 ;; esac
if [ "$n" = 0 ]; then PASS=$((PASS+1)); printf 'OK    aucun nom de moteur dans harness/engine (%s occurrence)\n' "$n"
else FAIL=$((FAIL+1)); printf 'ECHEC %s occurrence(s) d un nom de moteur dans harness/engine\n' "$n"
  grep -rInE -- "$MOTS" "$REPO/harness/engine" | grep -v '^[^:]*:[0-9]*:[[:space:]]*#' || true
fi

echo "----"
printf 'noms neutres (contrat + provenance) : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
