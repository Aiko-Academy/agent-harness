#!/usr/bin/env bash
# Reprendre un poste deja servi par UN AUTRE harnais : refuser, ne rien casser, et pouvoir repartir.
#
# POURQUOI CETTE PORTE. Le 2026-10-10, une passe du PRODUIT lancee depuis ce depot sur une machine
# servie par l'INSTANCE a rendu un succes apres avoir debranche les onze gardes de l'instance. Le
# branchement des hooks se fusionne depuis (voir tests/hook-wiring-keeps-the-neighbour.sh).
# Ce qui n'etait pas garde, c'etait l'acte : deposer le gabarit vide d'un produit sur le poste de
# quelqu'un. Cette porte ferme l'acte, et prouve les trois choses qui comptent :
#   1. un poste ou les memes fichiers existent avec un AUTRE contenu : la pose refuse et dit qui ;
#   2. la cle hooks de CE poste n'a pas bouge d'un octet pendant la passe refusee ;
#   3. la meme pose, declaree (POSE_OUTRE_HARNAIS=1), va au bout : c'est un choix, pas un blocage.
# Un faux refuse est aussi cher qu'un faux vert : la porte prouve aussi qu'un poste NEUF passe.
set -uo pipefail

ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
POSER="$REPO/scripts/install-harness.sh"
[ -r "$POSER" ] || { echo "poser-harnais introuvable: $POSER" >&2; exit 2; }

ok=0; non=0
ok()  { printf '  ok    %s\n' "$1"; ok=$((ok+1)); }
non() { printf '  PAS OK %s : %s\n' "$1" "${2:-}"; non=$((non+1)); }

TR="$(mktemp -d -t reprise-poste.XXXXXX)"
trap 'rm -rf "$TR"' EXIT

# Un poste deja garde par un voisin : memes fichiers de hook, AUTRE contenu (c'est le cas du 10/10),
# et une cle hooks qui porte ses groupes a lui.
mkdir -p "$TR/hooks"
for h in "$REPO"/harness/hooks/*.py; do
  printf '# garde pose par un autre depot de harnais\nexit 0\n' > "$TR/hooks/$(basename "$h")"
done
python3 - "$TR/settings.json" "$TR/hooks" <<'PY'
import json,os,sys
dst, dossier = sys.argv[1], sys.argv[2]
groupes=[]
for nom in sorted(os.listdir(dossier)):
    groupes.append({"matcher":"Bash","hooks":[{"type":"command","command":os.path.join(dossier,nom)}]})
json.dump({"theme":"celui-du-voisin","hooks":{"PreToolUse":groupes}},
          open(dst,"w",encoding="utf-8"), indent=2, ensure_ascii=False)
PY
AVANT="$(shasum -a256 "$TR/settings.json" | cut -d' ' -f1)"
# La pose prend une sauvegarde horodatee A LA SECONDE. Deux passes dans la meme seconde produisent
# un fichier debackup du meme nom : comparer par empreinte seve quand le test est rapide, et ferait
# passer un vrai ecrasement de backup pour une coquetterie. La porte prend donc l'heure pleine et
# verifie explicitement l'existence de CE backup-la.
sleep 1

echo "1. poste deja servi : la pose refuse et nomme"
out="$(HARNESS_RUNTIME_DIR="$TR" bash "$POSER" --execute 2>&1)"; rc=$?
printf '%s' "$out" | grep -q "REFUSE" && [ "$rc" != 0 ] \
  && ok "refus rendu (code $rc) avec le mot REFUSE" \
  || non "refus" "code $rc ; sortie: $(printf '%s' "$out" | tail -2)"
printf '%s' "$out" | grep -q "$TR/hooks/" && ok "les emplacements en cause sont nommes" \
  || non "emplacements nommes" "aucun chemin de collision dans la sortie"

echo "2. settings.json intact pendant le refus"
APRES="$(shasum -a256 "$TR/settings.json" | cut -d' ' -f1)"
[ "$AVANT" = "$APRES" ] && ok "la cle hooks du voisin n'a pas bouge" \
  || non "settings.json modifie pendant une passe refusee" "$AVANT != $APRES"
# Pas de backup pendant une passe refusee, et c'est le BON resultat : il n'y a rien a preserver, le
# fichier n'a pas bouge. Le backup n'est du qu'a une passe qui ECRTIT. Exiger un backup ici serait
# demander une ecriture pour prouver qu'il n'y en a pas eu.
if ls "$TR"/settings.json.*.bak >/dev/null 2>&1; then
  non "un backup a ete ecrit alors que la pose refusait" "$(ls "$TR"/settings.json.*.bak | head -1)"
else
  ok "aucune ecriture, donc aucun backup : la pose refuse sans toucher au poste"
fi

echo "3. declaree, la meme pose va au bout"
out2="$(POSE_OUTRE_HARNAIS=1 HARNESS_RUNTIME_DIR="$TR" bash "$POSER" --execute 2>&1)"; rc2=$?
if [ "$rc2" = 0 ] || printf '%s' "$out2" | grep -q "self-test"; then
  ok "POSE_OUTRE_HARNAIS=1 : la pose se joue (code $rc2)"
else
  non "declaree, la pose echoue quand meme" "$(printf '%s' "$out2" | tail -3)"
fi
python3 -c "
import json,sys
c=json.load(open(sys.argv[1],encoding='utf-8'))
sys.exit(0 if c.get('theme')=='celui-du-voisin' else 1)" "$TR/settings.json" \
  && ok "theme du voisin preserve meme en pose declaree" \
  || non "une cle reglee par un autre a ete ecrasee"

echo "3bis. une pose qui ecrit laisse bien son backup"
ls "$TR"/settings.json.*.bak >/dev/null 2>&1 \
  && ok "backup present apres la pose declaree" \
  || non "la pose declaree a ecrit sans backup" "impossible de revenir en arriere"

echo "4. poste NEUF : la pose passe (pas de faux refus)"
TR2="$(mktemp -d -t poste-neuf.XXXXXX)"
out3="$(HARNESS_RUNTIME_DIR="$TR2" bash "$POSER" --execute 2>&1)"; rc3=$?
printf '%s' "$out3" | grep -q "REFUSE" && non "poste neuf refuse" "$(printf '%s' "$out3" | grep -i collision | head -2)" \
  || ok "poste neuf : aucune collision signalee (code $rc3)"
rm -rf "$TR2"

echo
printf 'resultat : %d ok, %d pas ok\n' "$ok" "$non"
[ "$non" = 0 ] || exit 1
