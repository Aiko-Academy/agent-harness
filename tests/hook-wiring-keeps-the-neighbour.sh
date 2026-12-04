#!/usr/bin/env bash
# Le branchement des hooks ne doit JAMAIS eteindre les gardes d'un voisin.
#
# POURQUOI CETTE PORTE. Le 2026-10-10, une passe lancee depuis le depot generique sur une machine
# servie par l'instance a pose ses 5 hooks la ou il y en avait 11, et a rendu un succes. Le code
# faisait `conf["hooks"] = hooks`, c'est-a-dire une REECRITURE de la cle, pendant que son commentaire
# affirmait le contraire. Un garde qui protege une machine ne doit pas pouvoir desactiver les gardes
# d'une autre par un geste maladresse ; et un garde muet sur ce geste est un garde qui ne sert a rien.
#
# CE QUE LA PORTE JOUE, sur un settings.json de FABRIQUE dans un dossier temoin, jamais sur le vrai :
#   A. les gardes d'un voisin survivent, nommes ;
#   B. les notres sont branches ;
#   C. les autres cles de settings.json (theme, permissions, mode) survivent ;
#   D. relance rend A JOUR et ne change pas l'empreinte (idempotence) ;
#   E. un settings.json absent ou illisible ne produit pas un branchement partiel silencieux.
set -uo pipefail

RACINE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FUSE="$RACINE/scripts/merge-settings-hooks.py"
SOURCE="$RACINE/harness/settings-hooks.json"
ok=0; non=0
ok()   { printf '  ok    %s\n' "$1"; ok=$((ok+1)); }
non()  { printf '  PAS OK %s : %s\n' "$1" "$2"; non=$((non+1)); }

[ -f "$FUSE" ] || { echo "manque $FUSE"; exit 1; }
[ -f "$SOURCE" ] || { echo "manque $SOURCE"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
REGLO() { # $1 = settings.json cible, $2 = settings-hooks a poser
  HARNESS_HOOKS_DIR="$TMP/hooks/" CLAUDE_SETTINGS="$1" EXEC="${EXEC:-1}" SAUVEGARDE_SETTINGS="$1.bak" python3 "$FUSE" "$2"
}
# Les commandes que CE harnais pose, telles qu'elles apparaitront dans settings-hooks.json.
# On les reecrit vers le dossier temoin pour que la notion d'appartenance soit mesuree, pas supposee.
SRC_T="$TMP/settings-hooks.json"
python3 - "$SOURCE" "$SRC_T" "$TMP/hooks" <<'PY'
import json,sys,os
src,dst,base=sys.argv[1],sys.argv[2],sys.argv[3]
d=json.load(open(src,encoding='utf-8'))
for g in d.get('hooks',{}).get('PreToolUse',[]):
    for h in g.get('hooks',[]):
        c=h.get('command','')
        nom=os.path.basename(c.strip('"').strip())
        h['command']=os.path.join(base,nom)
json.dump(d,open(dst,'w',encoding='utf-8'),indent=2,ensure_ascii=False)
PY
mkdir -p "$TMP/hooks"
for h in "$RACINE"/harness/hooks/*.py; do cp "$h" "$TMP/hooks/"; done

# Le voisin : un harnais installe, avec ses fichiers ailleurs, et un hook pose par une extension.
VOISIN1="$TMP/hooks-voisin/explicit-staging.py"
VOISIN2="$TMP/hooks-voisin/encore-un-garde.py"
EXT="$TMP/extension/hooks/gele.sh"
mkdir -p "$TMP/extension/hooks" && : > "$EXT"
mkdir -p "$TMP/hooks-voisin" && : > "$VOISIN1" && : > "$VOISIN2"

fabriquer() {
  S="$1" T="${T:-$TMP}" python3 - <<'PY'
import json,os
dst=os.environ["S"]
T=os.environ["T"]
conf={
  "theme":"sombre","effortLevel":"high",
  "permissions":{"deny":["Bash(rm -rf /*)"]},
  "model":"un-modele-du-voisin",
  "hooks":{
    "PreToolUse":[
      {"matcher":"Bash","hooks":[{"type":"command","command":"python3 "+T+"/hooks-voisin/explicit-staging.py"}]},
      {"matcher":"Write","hooks":[{"type":"command","command":"python3 "+T+"/hooks-voisin/encore-un-garde.py"}]},
      {"matcher":"Edit","hooks":[{"type":"command","command":"bash "+T+"/extension/hooks/gele.sh"}]},
    ]
  }
}
json.dump(conf,open(dst,'w',encoding='utf-8'),indent=2,ensure_ascii=False)
PY
}

echo "A. les gardes d'un voisin survivent"
fabriquer "$TMP/a.json"
REGLO "$TMP/a.json" "$SRC_T" >/dev/null 2>&1
python3 - "$TMP/a.json" "$TMP/hooks-voisin/explicit-staging.py" "$TMP/hooks-voisin/encore-un-garde.py" "$EXT" <<'PY'
import json,sys
conf=json.load(open(sys.argv[1],encoding='utf-8'))
cmds={h.get('command','') for g in conf['hooks'].get('PreToolUse',[]) for h in g.get('hooks',[])}
manque=[c for c in sys.argv[2:] if not any(c in x for x in cmds)]
sys.exit(1 if manque else 0)
PY
[ $? = 0 ] && ok "les 3 commandes du voisin sont toujours branchees" || non "survie du voisin" "des commandes ont disparu"

echo "B. les notres sont branches"
n=$(python3 -c "
import json
c=json.load(open('$TMP/a.json'))
print(sum(1 for g in c['hooks']['PreToolUse'] for h in g.get('hooks',[]) if '$TMP/hooks/' in (h.get('command') or '')))")
attendu=$(python3 -c "import json;print(sum(len(g.get('hooks',[])) for g in json.load(open('$SRC_T'))['hooks']['PreToolUse']))")
[ "$n" = "$attendu" ] && ok "$n groupes branches par ce depot" || non "branchement" "$n au lieu de $attendu"

echo "C. les autres cles survivent"
python3 - "$TMP/a.json" <<'PY'
import json,sys
c=json.load(open(sys.argv[1],encoding='utf-8'))
fautes=[k for k,v in {"theme":"sombre","effortLevel":"high","model":"un-modele-du-voisin"}.items() if c.get(k)!=v]
fautes += [] if c.get("permissions",{}).get("deny")==["Bash(rm -rf /*)"] else ["permissions"]
sys.exit(1 if fautes else 0)
PY
[ $? = 0 ] && ok "theme, effort, model, permissions intacts" || non "cles preservees" "une cle a ete perdue"

echo "D. relance = A JOUR, empreinte inchangee"
cp "$TMP/a.json" "$TMP/d.json"
AV=$(shasum -a256 "$TMP/d.json" | cut -d' ' -f1)
V=$(REGLO "$TMP/d.json" "$SRC_T" | grep "settings.json" | tail -1)
AP=$(shasum -a256 "$TMP/d.json" | cut -d' ' -f1)
case "$V" in *"A JOUR"*) [ "$AV" = "$AP" ] && ok "relance sans ecriture" || non "idempotence" "le fichier a change";;
                 *) non "idempotence" "verdict: $V";; esac
echo "E. settings.json absent, puis illisible"

rm -f "$TMP/absent.json"
OUT=$(CLAUDE_SETTINGS="$TMP/absent.json" EXEC=1 python3 "$FUSE" "$SRC_T" 2>&1); R=$?
python3 - "$TMP/absent.json" <<'PY' || R=9
import json,sys
c=json.load(open(sys.argv[1],encoding='utf-8'))
sys.exit(0 if c.get('hooks') else 1)
PY
[ $R = 0 ] && ok "absent : nos hooks branches, rien d'invente" || non "cas absent" "$OUT"
printf '{"hooks":"pas une liste"}' > "$TMP/casse.json"
AV=$(shasum -a256 "$TMP/casse.json" | cut -d' ' -f1)
OUT=$(CLAUDE_SETTINGS="$TMP/casse.json" EXEC=1 python3 "$FUSE" "$SRC_T" 2>&1); R=$?
AP=$(shasum -a256 "$TMP/casse.json" | cut -d' ' -f1)
if [ $R -ne 0 ] && [ "$AV" = "$AP" ]; then ok "casse : refuse (code $R) et fichier intact"
elif [ $R -ne 0 ]; then non "cas casse" "refuse mais le fichier a ete modifie"
else non "cas casse" "a rendu 0 sur un settings.json incoherent"; fi

echo
printf 'resultat : %d ok, %d pas ok\n' "$ok" "$non"
[ "$non" = 0 ] || exit 1
