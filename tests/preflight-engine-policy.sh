#!/usr/bin/env bash
# Temoin de la POLITIQUE DE MOTEUR du preflight (local-only -> politique opt-in).
#
# Prouve, en CHECK-ONLY (aucun lancement de runtime, aucun reseau), les verdicts demandes et leurs
# gardes-fous : un workspace frontiere OPTE PASSE, un workspace SENSIBLE reste REFUSE meme s'il tente une
# frontiere, le defaut sans opt-in reste local, une frontiere sans TLS est refusee, un endpoint local
# passe, un prefixe de reseau prive configure passe.
#
# Chaque cas assert le CODE DE RETOUR et une SOUS-CHAINE : un pass et un refus sont apparies pour qu'une
# panne ne puisse pas se faire passer pour un vert.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
PREFLIGHT="${PREFLIGHT:-$REPO/harness/engine/preflight.sh}"
[ -x "$PREFLIGHT" ] || { echo "preflight introuvable ou non executable: $PREFLIGHT" >&2; exit 2; }

# HARNESS_HOME isole (hors ~/.harness du poste) ; gardes resolus depuis les hooks du depot.
TH="$(mktemp -d -t harness-politique.XXXXXX)"
trap 'rm -rf "$TH"' EXIT
mkdir -p "$TH/workspaces"
printf 'HARNESS_HOST_ROLE=test\n' > "$TH/moteur.env"
export HARNESS_HOME="$TH"
export HARNESS_HOOKS_DIR="$REPO/harness/hooks"
export HARNESS_QUOTA_JOURNAL="$TH/quota-vide.jsonl"; : > "$HARNESS_QUOTA_JOURNAL"

FRONTIERE_URL="https://api.exemple.test/v1"
LOCAL_URL="http://127.0.0.1:11434/v1"
PRIVE_URL="http://10.20.0.5:8000/v1"

poser_ws() { # $1 nom ; $2.. lignes du .env
  local nom="$1"; shift
  printf '# overlay de test (sans effet en check-only)\n' > "$TH/workspaces/$nom.cordis.yml"
  : > "$TH/workspaces/$nom.env"
  local l; for l in "$@"; do printf '%s\n' "$l" >> "$TH/workspaces/$nom.env"; done
}

PASS=0; FAIL=0
cas() { # $1 libelle ; $2 nom ws ; $3 rc attendu ; $4 motif ; reste: env KEY=VAL
  local libelle="$1" ws="$2" rc_att="$3" motif="$4"; shift 4
  local out rc
  out="$(env "$@" HARNESS_PREFLIGHT_CHECK_ONLY=1 "$PREFLIGHT" "$TH/workspaces/$ws.cordis.yml" 2>&1)"; rc=$?
  local ok_rc=x ok_m=x
  [ "$rc" = "$rc_att" ] || ok_rc=
  printf '%s' "$out" | grep -q -- "$motif" || ok_m=
  if [ -n "$ok_rc" ] && [ -n "$ok_m" ]; then
    PASS=$((PASS+1)); printf 'OK    %-46s rc=%s motif=<%s>\n' "$libelle" "$rc" "$motif"
  else
    FAIL=$((FAIL+1)); printf 'ECHEC %-45s rc=%s (attendu %s) motif<%s>\n      %s\n' "$libelle" "$rc" "$rc_att" "$motif" "$out"
  fi
}

# Cas 1 (verdict decisif POSITIF) : frontiere OPTEE, https, cle presente -> PASSE.
poser_ws frontiere "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=$FRONTIERE_URL" "ENGINE_API_KEY=cle-test-frontiere"
cas "frontiere optee (https + cle)         -> PASSE" frontiere 0 "scope=frontier"

# Cas 2 (verdict decisif NEGATIF) : workspace SENSIBLE qui tente une frontiere -> REFUSE (force local-only).
poser_ws sensible-dossier "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=$FRONTIERE_URL" "ENGINE_API_KEY=cle-test"
cas "sensible tente frontiere              -> REFUSE" sensible-dossier 1 "local-only: endpoint non local"

# Cas 3 (defaut sur) : pas d'opt-in + URL frontiere -> REFUSE (le defaut est local).
poser_ws defaut "ENGINE_BASE_URL=$FRONTIERE_URL"
cas "defaut sans opt-in (frontiere)        -> REFUSE" defaut 1 "local-only: endpoint non local"

# Cas 4 : frontiere sans TLS -> REFUSE.
poser_ws notls "ENGINE_SCOPE=frontier" "ENGINE_BASE_URL=http://gw.exemple.test/v1" "ENGINE_API_KEY=cle"
cas "frontiere sans TLS                    -> REFUSE" notls 1 "sans TLS"

# Cas 5 : endpoint loopback en local-only -> PASSE.
poser_ws local "ENGINE_SCOPE=local-only" "ENGINE_BASE_URL=$LOCAL_URL"
cas "endpoint loopback                     -> PASSE" local 0 "preflight OK"

# Cas 6 : endpoint d'un prefixe de reseau prive configure (couture) en local-only -> PASSE.
poser_ws prive "ENGINE_SCOPE=local-only" "ENGINE_BASE_URL=$PRIVE_URL" "HARNESS_RESEAU_PRIVE=10.20."
cas "endpoint reseau prive (couture)       -> PASSE" prive 0 "preflight OK"

echo "----"
printf 'politique de moteur : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
