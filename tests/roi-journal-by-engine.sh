#!/usr/bin/env bash
# Temoin du JOURNAL ROI par tache et par MOTEUR.
#
# Prouve le cycle complet, sans reseau ni inference : une tache headless ECRIT une ligne (journal.py
# record, en lisant le compteur de jetons d'une session de runtime simulee), puis la sonde que lit le
# skill measure-cost-per-task (journal.py cout) la relit et SOMME par moteur, fournisseur-aware. On
# fige une tache LOCALE et une tache FRONTIERE : le temoin verifie qu'elles ne tombent pas dans le meme
# moteur et que le cout frontiere sort des tarifs (le local reste a l'outillage, jamais zero). Une tache
# ECHOUEE est posee aussi : le diviseur des reussites doit la compter.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
JOURNAL_PY="${JOURNAL_PY:-$REPO/harness/engine/journal.py}"
TARIFS="${TARIFS:-$REPO/harness/engine/pricing.json}"
[ -r "$JOURNAL_PY" ] || { echo "journal.py introuvable: $JOURNAL_PY" >&2; exit 2; }
[ -r "$TARIFS" ] || { echo "tarifs introuvables: $TARIFS" >&2; exit 2; }

TMP="$(mktemp -d -t harness-roi.XXXXXX)"; trap 'rm -rf "$TMP"' EXIT
J="$TMP/routage.jsonl"
PC="$TMP/sessions"; mkdir -p "$PC"

NOW_MS="$(python3 -c 'import time;print(int(time.time()*1000))')"
SINCE="$(python3 -c 'import time;print(int(time.time())-600)')"   # 10 min avant : les sessions comptent

poser_session() { # $1 cwd ; $2 in ; $3 cacheRead ; $4 out
  local uuid; uuid="$(python3 -c 'import uuid;print(uuid.uuid4())')"
  python3 - "$PC/session-$uuid.json" "$NOW_MS" "$1" "$2" "$3" "$4" <<'PY'
import json, sys
path, created, cwd, i, cr, o = sys.argv[1:7]
json.dump({"record": {"identity": {"createdAt": int(created), "cwd": cwd},
           "rows": {"tokenUsage": {"val": {"totals": {
               "uncachedInputTokens": int(i), "cacheReadTokens": int(cr),
               "cacheWriteTokens": 0, "outputTokens": int(o)}}}}}}, open(path, "w"))
PY
}
poser_overlay() { # $1 chemin ; $2 provider ; $3 model
  printf -- '- id: agent-default-model\n  provider: %s\n  model: %s\n- id: suivant\n' "$2" "$3" > "$1"
}

# Tache 1 : LOCALE (modele ouvert qwen -> plan local-poste).
CWD_L="$TMP/w-local"; mkdir -p "$CWD_L"; poser_session "$CWD_L" 17809 0 4000
poser_overlay "$TMP/local.cordis.yml" local-runtime "qwen3-coder:30b-a3b"
python3 "$JOURNAL_PY" record --overlay "$TMP/local.cordis.yml" --since "$SINCE" --rc 0 \
  --cwd "$CWD_L" --machine poste --journal "$J" --projcache "$PC" >/dev/null 2>&1

# Tache 2 : FRONTIERE slot qualite (modele frontiere-qualite-v1 -> frontiere-qualite), REUSSIE.
CWD_F="$TMP/w-front"; mkdir -p "$CWD_F"; poser_session "$CWD_F" 20000 5000 3000
poser_overlay "$TMP/front.cordis.yml" frontiere "frontiere-qualite-v1"
python3 "$JOURNAL_PY" record --overlay "$TMP/front.cordis.yml" --since "$SINCE" --rc 0 \
  --cwd "$CWD_F" --machine poste --journal "$J" --projcache "$PC" >/dev/null 2>&1

# Tache 3 : FRONTIERE qualite ECHOUEE (rc != 0) -> compte au diviseur comme echec.
CWD_E="$TMP/w-echec"; mkdir -p "$CWD_E"; poser_session "$CWD_E" 8000 0 500
python3 "$JOURNAL_PY" record --overlay "$TMP/front.cordis.yml" --since "$SINCE" --rc 1 \
  --cwd "$CWD_E" --machine poste --journal "$J" --projcache "$PC" >/dev/null 2>&1

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf 'OK    %s\n' "$1"; }
non() { FAIL=$((FAIL+1)); printf 'ECHEC %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }

# (1) record a bien ECRIT une ligne par tache.
n_lignes="$(grep -c . "$J" 2>/dev/null || echo 0)"
[ "$n_lignes" = 3 ] && ok "record a ecrit 3 lignes (une par tache)" || non "record : $n_lignes lignes au lieu de 3"

# (2) chaque ligne porte une capture 'ok' (compteur lu, pas un zero silencieux).
n_ok="$(grep -c '"capture": "ok"' "$J" 2>/dev/null || echo 0)"
[ "$n_ok" = 3 ] && ok "les 3 lignes ont capture=ok (jetons reellement lus)" || non "capture ok : $n_ok / 3"

# (3) la sonde somme PAR MOTEUR, fournisseur-aware.
python3 "$JOURNAL_PY" cout --journal "$J" --tarifs "$TARIFS" --json > "$TMP/cout.json" 2>/dev/null
verdict="$(python3 - "$TMP/cout.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
pm = d.get("par_moteur", {})
issues = []
if "local-poste" not in pm: issues.append("local-poste absent")
if "frontiere-qualite" not in pm: issues.append("frontiere-qualite absent")
if set(pm) != {"local-poste", "frontiere-qualite"}:
    issues.append("moteurs=" + ",".join(sorted(pm)))
# cout frontiere : 2 taches qualite, 0.1065 (reussie) + 0.0315 (echouee) = 0.138
cf = pm.get("frontiere-qualite", {}).get("cout", 0)
if abs(cf - 0.138) > 1e-6: issues.append(f"cout frontiere={cf} (attendu 0.138 = 0.1065+0.0315)")
# cout local : outillage, jamais zero (0.01)
cl = pm.get("local-poste", {}).get("cout", 0)
if abs(cl - 0.01) > 1e-9: issues.append(f"cout local={cl} (attendu 0.01)")
# diviseur : 3 taches, 2 reussies
if d.get("taches") != 3 or d.get("reussies") != 2:
    issues.append(f"taches={d.get('taches')} reussies={d.get('reussies')} (attendu 3/2)")
fc = pm.get("frontiere-qualite", {})
if fc.get("n") != 2 or fc.get("reussies") != 1 or fc.get("echouees") != 1:
    issues.append(f"frontiere-qualite n/reussies/echouees={fc.get('n')}/{fc.get('reussies')}/{fc.get('echouees')}")
couts = sorted(round(t.get("cout_eur", 0), 4) for t in d.get("par_tache", []))
if couts != [0.01, 0.0315, 0.1065]:
    issues.append(f"couts par tache={couts} (attendu [0.01, 0.0315, 0.1065])")
print("OK" if not issues else "KO: " + " ; ".join(issues))
PY
)"
[ "$verdict" = OK ] && ok "cout : somme par moteur juste (local-poste 0.01, frontiere-qualite 0.138, 2/3 reussies)" \
  || non "cout par moteur" "$verdict"

echo "----"
printf 'journal ROI par moteur : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
