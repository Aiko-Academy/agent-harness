#!/usr/bin/env bash
# preflight.sh : lanceur FAIL-CLOSED de la couche harnais (gardes prouvees, politique de moteur par
# workspace, contrat de configuration NEUTRE ENGINE_*). Engine-agnostique ET runtime-agnostique.
#
# Un pont de hooks fail-OPEN (config illisible => zero garde, l'agent demarre) est le risque du statu
# quo. Ce lanceur REFUSE de passer la main tant que le MECANISME de garde (shim de dispatch + au moins
# un garde executable), la politique de moteur et, pour une frontiere, le quota ne sont pas prouves.
# Puis il passe la main au RUNTIME du client (HARNESS_RUNTIME_CMD), couture du forward-deploy. Il ne
# connait aucun moteur ni aucun runtime : il valide le CONTRAT, pas une implementation.
#
# Usage : preflight.sh <overlay.yml> [args du runtime...]
#   HARNESS_PREFLIGHT_CHECK_ONLY=1 : tout prouver, ne RIEN lancer (temoin de politique, CI).
#   HARNESS_APP=headless           : une tache non interactive, journalisee (sonde ROI).
set -euo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"

# 1. Variables de LANCEMENT (contrat neutre). Source de l'env du client (hors git), puis de l'overlay
#    par workspace, puis les defauts surs. Un workspace opte explicitement une frontiere ; l'absence
#    vaut local.
: "${HARNESS_HOME:=$HOME/.harness}"
[ -f "$HARNESS_HOME/moteur.env" ] && { set -a; . "$HARNESS_HOME/moteur.env"; set +a; }

CFG="${1:?usage: preflight.sh <overlay.yml> [args du runtime...]}"; shift || true
die() { printf 'PREFLIGHT REFUSE: %s\n' "$1" >&2; exit 1; }

[ -r "$CFG" ] || die "overlay introuvable: $CFG"

# 1bis. Surcharge PAR WORKSPACE (endpoint, portee) : ~/.harness/workspaces/<nom>.env. Jamais l'inverse
#       (sans ce fichier, on garde le defaut sur de moteur.env).
WS_KEY="$(basename "$CFG")"; WS_KEY="${WS_KEY%.cordis.yml}"; WS_KEY="${WS_KEY%.yml}"
WS_ENV="$HARNESS_HOME/workspaces/$WS_KEY.env"
[ -f "$WS_ENV" ] && { set -a; . "$WS_ENV"; set +a; }

# 1ter. Defauts surs du contrat neutre. L'identite ne nomme aucun moteur : seules des ENGINE_*.
: "${ENGINE_BASE_URL:=http://127.0.0.1:11434/v1}"; export ENGINE_BASE_URL
: "${ENGINE_API_KEY:=local}"; export ENGINE_API_KEY
: "${ENGINE_SCOPE:=local-only}"

# 2. POLITIQUE DE MOTEUR (fail-closed). Defaut : LOCAL-ONLY. Un workspace ne vise une FRONTIERE
#    (endpoint public) que s'il l'OPTE par ENGINE_SCOPE=frontier. Un workspace SENSIBLE est TOUJOURS
#    local-only, non surchargeable (meme si un .env posait scope=frontier) : c'est l'invariant de
#    surete. "Local" = loopback, ou un prefixe du reseau prive du deploiement (couture
#    HARNESS_RESEAU_PRIVE, liste de prefixes separes par des virgules ; vide = loopback seul). Une
#    frontiere exige TLS et une cle, et son lancement est COMPTE au journal de quota.
is_local_endpoint() {
  case "${1:-}" in
    *127.0.0.1*|*localhost*|*::1*) return 0 ;;
  esac
  local p IFS=,
  for p in ${HARNESS_RESEAU_PRIVE:-}; do
    [ -n "$p" ] || continue
    case "${1:-}" in *"//$p"*|*".$p"*|*"@$p"*) return 0 ;; esac
  done
  return 1
}

# Un workspace est SENSIBLE si sa cle matche un marqueur (defaut 'sensible' ; couture
# HARNESS_WORKSPACES_SENSIBLES, liste separee par des virgules : les perimetres reglementes du parc).
est_sensible() {
  case "$WS_KEY" in *sensible*|*reglemente*) return 0 ;; esac
  local w IFS=,
  for w in ${HARNESS_WORKSPACES_SENSIBLES:-}; do
    [ -n "$w" ] || continue
    [ "$WS_KEY" = "$w" ] && return 0
  done
  return 1
}

WS_SCOPE="${ENGINE_SCOPE:-local-only}"
SENSIBLE=0
if est_sensible; then SENSIBLE=1; WS_SCOPE="local-only"; fi
FRONTIERE_LANCEE=0

case "$WS_SCOPE" in
  frontier)
    if is_local_endpoint "$ENGINE_BASE_URL"; then
      : # un workspace frontiere peut quand meme viser du local (repli) : permis
    else
      case "$ENGINE_BASE_URL" in
        https://*) : ;;
        *) die "frontiere sans TLS refuse: $ENGINE_BASE_URL (https obligatoire)" ;;
      esac
      { [ -n "${ENGINE_API_KEY:-}" ] && [ "${ENGINE_API_KEY}" != "local" ]; } \
        || die "frontiere sans cle: poser ENGINE_API_KEY (cle du moteur du client) dans $HARNESS_HOME/moteur.env"
      FRONTIERE_LANCEE=1
    fi ;;
  local-only)
    is_local_endpoint "$ENGINE_BASE_URL" \
      || die "workspace local-only: endpoint non local refuse: $ENGINE_BASE_URL (poser ENGINE_SCOPE=frontier dans $WS_ENV pour une frontiere ; un workspace sensible ne peut pas)" ;;
  *)
    die "ENGINE_SCOPE inconnu: '$WS_SCOPE' (attendu: local-only ou frontier)" ;;
esac

# 2bis. ENFORCEMENT de la fenetre de quota frontiere, garde fail-closed AVANT la tache. Le quota (une
#   fenetre glissante) se tient sur le COMPTE LOCAL du journal (il n'est pas lisible du cloud). Au-dela
#   d'un plafond PAR FENETRE, on REFUSE le lancement (defaut) ou on avertit. Garde par FRONTIERE_LANCEE :
#   le local et le sensible n'y entrent jamais. Le COMPTE est fail-OPEN (compteur casse => on ne refuse
#   pas a tort) ; seul l'ENFORCEMENT refuse.
if [ "$FRONTIERE_LANCEE" = 1 ]; then
  QJ="${HARNESS_QUOTA_JOURNAL:-$HARNESS_HOME/journal/quota-frontiere.jsonl}"
  QMAX="${HARNESS_QUOTA_FRONTIERE_MAX:-12}"
  QFEN="${HARNESS_QUOTA_FENETRE_SECONDES:-18000}"   # 5 h
  case "$QMAX" in ''|*[!0-9]*) QMAX=12 ;; esac
  case "$QFEN" in ''|*[!0-9]*) QFEN=18000 ;; esac
  QN="$(python3 - "$QJ" "$QFEN" <<'PY' 2>/dev/null || true
import sys, json, datetime as dt
path, fen = sys.argv[1], int(sys.argv[2])
now = dt.datetime.now(dt.timezone.utc).timestamp()
n = 0
try:
    fh = open(path, encoding="utf-8")
except OSError:
    print(0); raise SystemExit
for ln in fh:
    ln = ln.strip()
    if not ln:
        continue
    try:
        t = json.loads(ln).get("t")
    except ValueError:
        continue
    if not t:
        continue
    try:
        ts = dt.datetime.strptime(t, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=dt.timezone.utc).timestamp()
    except ValueError:
        continue
    if 0 <= now - ts <= fen:
        n += 1
print(n)
PY
)"
  case "$QN" in ''|*[!0-9]*) QN=0 ;; esac   # compte illisible => fail-open (ne pas refuser a tort)
  if [ "$QN" -ge "$QMAX" ]; then
    if [ "${HARNESS_QUOTA_MODE:-refuser}" = avertir ]; then
      printf 'QUOTA frontiere AVERTISSEMENT: %s lancements dans la fenetre de %ss (plafond %s).\n' "$QN" "$QFEN" "$QMAX" >&2
    elif [ "${HARNESS_QUOTA_FRONTIERE_OUTREPASSER:-0}" = 1 ]; then
      printf 'QUOTA frontiere OUTREPASSE a la main: %s/%s dans la fenetre de %ss.\n' "$QN" "$QMAX" "$QFEN" >&2
    else
      die "quota frontiere atteint: $QN lancements dans la fenetre de ${QFEN}s (plafond $QMAX). Pousser en local, ou HARNESS_QUOTA_MODE=avertir / HARNESS_QUOTA_FRONTIERE_OUTREPASSER=1 pour ce lancement."
    fi
  fi
fi

# 3. Gardes : le MECANISME de dispatch est present. Le shim de normalisation est executable, et au
#    moins un garde l'est (sinon un runtime ne peut pas les cabler). Les gardes se posent dans
#    HARNESS_HOOKS_DIR (defaut : les hooks du runtime a ~/.claude/hooks s'ils sont poses, sinon ceux de
#    la couche harnais en place ../hooks). Un garde injoignable est fail-closed cote shim.
SHIM="$ICI/dispatch-normalize.py"
[ -x "$SHIM" ] || die "shim de dispatch non executable: $SHIM"
if [ -n "${HARNESS_HOOKS_DIR:-}" ]; then
  HOOKS="$HARNESS_HOOKS_DIR"
elif [ -d "$HOME/.claude/hooks" ] && [ -f "$HOME/.claude/hooks/explicit-staging.py" ]; then
  HOOKS="$HOME/.claude/hooks"
else
  HOOKS="$(cd "$ICI/.." && pwd)/hooks"
fi
[ -x "$HOOKS/explicit-staging.py" ] || die "garde de reference absent ou non executable: $HOOKS/explicit-staging.py (poser le harnais)"

# 4. Role de l'hote (arme les minuteries sur un seul poste).
: "${HARNESS_HOST_ROLE:?HARNESS_HOST_ROLE non pose (moteur.env)}"; export HARNESS_HOST_ROLE

printf 'preflight OK (%s, scope=%s, sensible=%s, role=%s, moteur=%s)\n' \
  "$(basename "$CFG")" "$WS_SCOPE" "$SENSIBLE" "$HARNESS_HOST_ROLE" "$ENGINE_BASE_URL" >&2

# Comptage du quota frontiere : un lancement frontiere s'inscrit au journal de quota. Non fatal (on
# mesure). Jamais de cle dans le journal : on n'y note que l'hote.
if [ "$FRONTIERE_LANCEE" = 1 ] && [ "${HARNESS_PREFLIGHT_CHECK_ONLY:-0}" != 1 ]; then
  QJ="${HARNESS_QUOTA_JOURNAL:-$HARNESS_HOME/journal/quota-frontiere.jsonl}"
  mkdir -p "$(dirname "$QJ")" 2>/dev/null || true
  host="${ENGINE_BASE_URL#*://}"; host="${host%%/*}"
  printf '{"t":"%s","ws":"%s","role":"%s","host":"%s"}\n' \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$WS_KEY" "${HARNESS_HOST_ROLE:-inconnu}" "$host" >> "$QJ" 2>/dev/null || true
  printf 'QUOTA frontiere: lancement inscrit (%s -> %s)\n' "$WS_KEY" "$host" >&2
fi

# Mode verification seule (temoin de politique, CI) : tout est prouve, on ne lance RIEN.
if [ "${HARNESS_PREFLIGHT_CHECK_ONLY:-0}" = 1 ]; then
  printf 'CHECK-ONLY: pas de lancement (scope=%s, frontiere=%s)\n' "$WS_SCOPE" "$FRONTIERE_LANCEE" >&2
  exit 0
fi

# 5. Passer la main au RUNTIME du client (couture). Vide : le preflight a valide le CONTRAT, il ne
#    lance rien (mode contrat). Non vide : argv separe par des espaces.
if [ -z "${HARNESS_RUNTIME_CMD:-}" ]; then
  printf 'CONTRAT valide : HARNESS_RUNTIME_CMD vide, aucun runtime a lancer (poser la commande du runtime du client).\n' >&2
  exit 0
fi
# shellcheck disable=SC2206
RUNTIME=(${HARNESS_RUNTIME_CMD})

# Mode headless : une tache, journalisee (sonde ROI). Non interactif, non fatal au journal (|| true).
if [ "${HARNESS_APP:-}" = "headless" ]; then
  T0="$(date +%s)"; CWD="$PWD"
  set +e
  "${RUNTIME[@]}" --patch "$CFG" "$@"
  rc=$?
  set -e
  python3 "$ICI/journal.py" record \
    --overlay "$CFG" --since "$T0" --rc "$rc" --cwd "$CWD" \
    --machine "$HARNESS_HOST_ROLE" ${HARNESS_FLUX:+--flux "$HARNESS_FLUX"} || true
  exit "$rc"
fi
exec "${RUNTIME[@]}" --patch "$CFG" "$@"
