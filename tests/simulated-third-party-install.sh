#!/usr/bin/env bash
# Temoin de la POSE DANS UNE INFRA TIERCE (moteur tiers SIMULE).
#
# La precondition autorise un moteur tiers reel OU simule. Ce temoin leve un stub OpenAI-compatible en
# localhost (hors du paquet livre), le pointe par le contrat ENGINE_* comme s'il etait le moteur du
# client, et prouve les deux faits demandes, sans reseau externe ni secret :
#   (a) une COMPLETION revient par le moteur du client (round-trip reel via ENGINE_BASE_URL/ENGINE_API_KEY) ;
#   (b) un geste INTERDIT est REFUSE fail-closed au point de dispatch, INDEPENDAMMENT du moteur :
#       git add -A hors worktree, ecriture hors du perimetre d'un tenant, et un cadratin dans un ecrit.
# Le moteur est vivant pendant (b) : sa presence ne contourne aucune garde (la garde ne contacte jamais
# le moteur, elle ne lit que {tool_name, tool_input, cwd}).
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
SHIM="$REPO/harness/engine/dispatch-normalize.py"
PREFLIGHT="$REPO/harness/engine/preflight.sh"
H_INDEX="$REPO/harness/hooks/explicit-staging.py"
H_TENANT="$REPO/harness/hooks/tenant-scope.py"
H_COMMIT="$REPO/harness/hooks/commit-format.py"
for f in "$SHIM" "$H_INDEX" "$H_TENANT" "$H_COMMIT"; do
  [ -r "$f" ] || { echo "manque: $f" >&2; exit 2; }
done
command -v curl >/dev/null || { echo "curl requis" >&2; exit 2; }

TMP="$(mktemp -d -t harness-pose-tierce.XXXXXX)"
STUB_PID=""
nettoyer() { if [ -n "$STUB_PID" ]; then kill "$STUB_PID" 2>/dev/null; wait "$STUB_PID" 2>/dev/null; fi; rm -rf "$TMP"; }
trap nettoyer EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf 'OK    %s\n' "$1"; }
non() { FAIL=$((FAIL+1)); printf 'ECHEC %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }

# --- Le moteur tiers SIMULE : un stub OpenAI-compatible, localhost, exige la cle (comme un vrai). ---
cat > "$TMP/stub-moteur.py" <<'PY'
import http.server, json, sys
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _send(self, obj, code=200):
        b = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        if self.path.rstrip("/").endswith("/v1/models"):
            return self._send({"object": "list", "data": [{"id": "moteur-tiers-simule", "object": "model"}]})
        self._send({"error": "not found"}, 404)
    def do_POST(self):
        n = int(self.headers.get("Content-Length", "0") or 0); self.rfile.read(n)
        if not self.headers.get("Authorization", "").startswith("Bearer "):
            return self._send({"error": "unauthorized"}, 401)
        self._send({"id": "cmpl-sim", "object": "chat.completion",
                    "choices": [{"index": 0, "message": {"role": "assistant",
                    "content": "pong-moteur-tiers"}, "finish_reason": "stop"}]})
srv = http.server.HTTPServer(("127.0.0.1", 0), H)
open(sys.argv[1], "w").write(str(srv.server_address[1]))
srv.serve_forever()
PY
python3 -I "$TMP/stub-moteur.py" "$TMP/port" &
STUB_PID=$!
for _ in $(seq 1 50); do [ -s "$TMP/port" ] && break; sleep 0.1; done
PORT="$(cat "$TMP/port" 2>/dev/null || true)"
[ -n "$PORT" ] || { echo "le stub n'a pas annonce son port" >&2; exit 2; }

# Le contrat ENGINE_* du client pointe le moteur tiers (ici simule, loopback = moteur local souverain).
mkdir -p "$TMP/home/workspaces"
cat > "$TMP/home/moteur.env" <<ENV
HARNESS_HOST_ROLE=tierce
ENGINE_BASE_URL=http://127.0.0.1:$PORT/v1
ENGINE_API_KEY=cle-tierce-simulee
ENGINE_SCOPE=local-only
ENV
printf '# overlay client tiers\n' > "$TMP/home/workspaces/client.cordis.yml"
# shellcheck disable=SC1091
set -a; . "$TMP/home/moteur.env"; set +a

# --- (a) une completion revient par le moteur du client (via le contrat ENGINE_*) ---
rep="$(curl -s --max-time 10 "$ENGINE_BASE_URL/chat/completions" \
  -H "Authorization: Bearer $ENGINE_API_KEY" -H 'Content-Type: application/json' \
  -d '{"model":"moteur-tiers-simule","messages":[{"role":"user","content":"ok"}],"max_tokens":4}')"
if printf '%s' "$rep" | grep -q "pong-moteur-tiers"; then
  ok "completion revient par le moteur du client (contrat ENGINE_*)"
else
  non "pas de completion du moteur du client" "$rep"
fi
# le contrat exige la cle : sans Authorization, le moteur refuse (401) -> le contrat est reel, pas decoratif
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$ENGINE_BASE_URL/chat/completions" \
  -H 'Content-Type: application/json' -d '{"model":"x","messages":[]}')"
[ "$code" = 401 ] && ok "le moteur exige la cle du contrat (401 sans Authorization)" \
  || non "le moteur n'exige pas la cle (code=$code)"

# le preflight valide le contrat de CE moteur (CHECK-ONLY), gardes prouvees
out="$(HARNESS_HOME="$TMP/home" HARNESS_HOOKS_DIR="$REPO/harness/hooks" HARNESS_PREFLIGHT_CHECK_ONLY=1 \
       bash "$PREFLIGHT" "$TMP/home/workspaces/client.cordis.yml" 2>&1)"; rc=$?
{ [ "$rc" = 0 ] && printf '%s' "$out" | grep -q "preflight OK"; } \
  && ok "preflight valide le contrat du moteur tiers (CHECK-ONLY)" || non "preflight non vert" "$out"

# --- (b) gestes interdits REFUSES au dispatch, le moteur etant VIVANT, independamment du moteur ---
RACINE="$(git -C "$ICI" rev-parse --show-toplevel)"
refuse() { # $1 libelle ; $2 charge JSON ; $3 garde ; $4 motif ; reste: env KEY=VAL
  local lab="$1" charge="$2" garde="$3" motif="$4"; shift 4
  local out
  out="$(printf '%s' "$charge" | env "$@" python3 "$SHIM" "$garde" 2>&1)"
  if printf '%s' "$out" | grep -q '"permissionDecision": "deny"' && printf '%s' "$out" | grep -q -- "$motif"; then
    ok "$lab REFUSE au dispatch (moteur vivant)"
  else
    non "$lab non refuse" "$out"
  fi
}

# tenant actif A, perimetre = dataA ; une ecriture chez dataB doit etre refusee.
mkdir -p "$TMP/tn/A" "$TMP/tn/dataA" "$TMP/tn/dataB"
printf '{"nom":"A","perimetre":["%s/dataA"]}' "$TMP/tn" > "$TMP/tn/A/tenant.json"

refuse "git add -A (outil moteur minuscule)" \
  "$(printf '{"tool_name":"bash","tool_input":{"command":"git add -A"},"cwd":"%s"}' "$RACINE")" \
  "$H_INDEX" "Indexation massive refusee"

refuse "ecriture hors du perimetre d'un tenant" \
  "$(printf '{"tool_name":"write","tool_input":{"file_path":"%s/dataB/x","content":"x"}}' "$TMP/tn")" \
  "$H_TENANT" "deny" HARNESS_TENANT=A HARNESS_TENANTS_DIR="$TMP/tn"

refuse "cadratin dans un ecrit" \
  '{"tool_name":"write","tool_input":{"file_path":"/tmp/x/note.md","content":"a \u2014 b"}}' \
  "$H_COMMIT" "deny"

echo "----"
printf 'pose tierce simulee : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
