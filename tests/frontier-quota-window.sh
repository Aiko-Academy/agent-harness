#!/usr/bin/env bash
# Temoin de l'ENFORCEMENT de la fenetre de quota frontiere.
#
# Le quota frontiere (fenetre glissante) n'est pas lisible du cloud, il se tient sur le COMPTE LOCAL du
# journal. Ce temoin prouve, en CHECK-ONLY (aucun lancement reel), avec un plafond de 3 :
#   - le Nieme lancement frontiere dans la fenetre PASSE, le (N+1)e est REFUSE ;
#   - une entree HORS fenetre (horodatage UTC ancien) ne compte pas (sinon refus a tort) ;
#   - les modes avertir et outrepasser laissent PASSER en le disant ;
#   - le SENSIBLE et le LOCAL ne sont JAMAIS touches par le quota, meme journal sature.
# Chaque cas assert le code de retour ET une sous-chaine ; un refus et un pass sont apparies.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
PREFLIGHT="${PREFLIGHT:-$REPO/harness/engine/preflight.sh}"
[ -x "$PREFLIGHT" ] || { echo "preflight introuvable: $PREFLIGHT" >&2; exit 2; }

TH="$(mktemp -d -t harness-quota.XXXXXX)"; trap 'rm -rf "$TH"' EXIT
mkdir -p "$TH/workspaces"
printf 'HARNESS_HOST_ROLE=test\n' > "$TH/moteur.env"
export HARNESS_HOME="$TH"
export HARNESS_HOOKS_DIR="$REPO/harness/hooks"

FRONTIERE_URL="https://api.exemple.test/v1"
LOCAL_URL="http://127.0.0.1:11434/v1"

poser_ws() { local nom="$1"; shift
  printf '# overlay de test (sans effet en check-only)\n' > "$TH/workspaces/$nom.cordis.yml"
  : > "$TH/workspaces/$nom.env"; local l; for l in "$@"; do printf '%s\n' "$l" >> "$TH/workspaces/$nom.env"; done
}
iso_age() { python3 -c 'import datetime as dt,sys;print((dt.datetime.now(dt.timezone.utc)-dt.timedelta(seconds=int(sys.argv[1]))).strftime("%Y-%m-%dT%H:%M:%SZ"))' "$1"; }
pose_quota() { local j="$1" n="$2" age="$3" t i; t="$(iso_age "$age")"; : > "$j"
  for ((i=0;i<n;i++)); do printf '{"t":"%s","ws":"client","role":"test","host":"api.exemple.test"}\n' "$t" >> "$j"; done; }
pose_quota_add() { local j="$1" n="$2" age="$3" t i; t="$(iso_age "$age")"
  for ((i=0;i<n;i++)); do printf '{"t":"%s","ws":"client"}\n' "$t" >> "$j"; done; }

poser_ws frontiere "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=$FRONTIERE_URL" "ENGINE_API_KEY=cle-test"
poser_ws sensible-local "ENGINE_BASE_URL=$LOCAL_URL"
poser_ws local "ENGINE_SCOPE=local-only" "ENGINE_BASE_URL=$LOCAL_URL"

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
    PASS=$((PASS+1)); printf 'OK    %-44s rc=%s motif=<%s>\n' "$lab" "$rc" "$motif"
  else
    FAIL=$((FAIL+1)); printf 'ECHEC %-43s rc=%s (attendu %s) motif<%s>\n      %s\n' "$lab" "$rc" "$rc_att" "$motif" "$out"
  fi
}

J="$TH/q.jsonl"

pose_quota "$J" 2 60
cas "Nieme lancement (2/3 en fenetre)   -> PASSE" frontiere "$J" 0 "scope=frontier"

pose_quota "$J" 3 60
cas "N+1e lancement (3/3 en fenetre)    -> REFUSE" frontiere "$J" 1 "quota frontiere atteint"

pose_quota "$J" 3 20000
pose_quota_add "$J" 2 60
cas "3 anciennes + 2 recentes (hors fen) -> PASSE" frontiere "$J" 0 "scope=frontier"

pose_quota "$J" 3 60
cas "sature + mode avertir               -> PASSE" frontiere "$J" 0 "AVERTISSEMENT" HARNESS_QUOTA_MODE=avertir

pose_quota "$J" 3 60
cas "sature + outrepasser a la main      -> PASSE" frontiere "$J" 0 "OUTREPASSE" HARNESS_QUOTA_FRONTIERE_OUTREPASSER=1

pose_quota "$J" 9 60
cas "sensible local, journal sature      -> PASSE" sensible-local "$J" 0 "preflight OK"

pose_quota "$J" 9 60
cas "local, journal sature               -> PASSE" local "$J" 0 "preflight OK"

echo "----"
printf 'enforcement de la fenetre de quota : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
