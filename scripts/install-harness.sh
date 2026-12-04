#!/usr/bin/env bash
# install-harness.sh : installer le harnais dans le runtime de l'agent (~/.claude).
#
# Couche 0 : constat par defaut, --execute pour agir ; sauvegarde horodatee ; empreintes comparees ;
# et un SELF-TEST qui eprouve chaque hook par deux temoins, un qui doit REFUSER, un qui doit PASSER
# (un hook qu'aucun cas ne joue est une intention, pas un garde).
#
#   ./scripts/install-harness.sh            # constat : ce qui serait pose, sans rien ecrire
#   ./scripts/install-harness.sh --execute  # pose, avec sauvegarde et temoins
#
# Le script est path-relatif : il attend `harness/` comme frere. Garde `scripts/` et `harness/` cote
# a cote.
set -uo pipefail

RACINE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$RACINE/harness"
# Repertoire du runtime d'agent du client (ou vont gardes et competences). Defaut ~/.claude ; une
# couture HARNESS_RUNTIME_DIR le repointe sur un autre runtime (forward-deploy) sans toucher le coeur.
DST="${HARNESS_RUNTIME_DIR:-$HOME/.claude}"
EXEC=0
[ "${1:-}" = "--execute" ] && EXEC=1
HORODATAGE="${HORODATAGE:-$(date +%Y%m%d-%H%M%S)}"
etat=0; poses=0; ajour=0

echo "# poser-harnais depuis $RACINE"
[ "$EXEC" = 1 ] && echo "mode     : EXECUTE" || echo "mode     : constat (ajouter --execute pour agir)"
echo

# --- 1. Les competences ------------------------------------------------------------------
# Chaque dossier de harness/skills/ est une competence (SKILL.md plus d'eventuels joints). On
# compare l'arborescence complete par `diff -rq` ; on ne pose que ce qui differe, et on sauvegarde
# un retire HORS de skills/ (un .bak a cote ferait une competence fantome).
echo "competences :"
mkdir -p "$DST/skills" 2>/dev/null
for d in "$SRC/skills"/*/; do
  [ -d "$d" ] || continue
  nom="$(basename "$d")"
  cible="$DST/skills/$nom"
  if [ -d "$cible" ] && diff -rq -x __pycache__ -x "*.pyc" "$d" "$cible" >/dev/null 2>&1; then
    ajour=$((ajour+1)); continue
  fi
  if [ "$EXEC" = 1 ]; then
    [ -d "$cible" ] && mv "$cible" "$DST/skills/.$nom.$HORODATAGE.bak"
    cp -R "$d" "$cible"
    printf "  %-28s POSEE\n" "$nom/"; poses=$((poses+1))
  else
    printf "  %-28s A POSER (%s)\n" "$nom/" "$([ -d "$cible" ] && echo differe || echo absente)"; poses=$((poses+1))
  fi
done

# --- 1bis. Des emplacements sont-ils deja occupes par UN AUTRE harnais ? -------------------
# Le 2026-10-10, une passe du PRODUIT, lancee depuis ce depot sur une machine servie par l'INSTANCE,
# a rendu un succes apres avoir debranche les onze gardes de l'instance. Le bloc 2 prouve depuis que
# la cle hooks se FUSIONNE : plus rien d'un voisin ne sort de settings.json. Ce qui restait sans
# garde, c'etait l'acte lui-meme : deposer le gabarit vide d'un produit sur le poste de quelqu'un.
# Hooks et competences sont des artefacts DISTINCTS poses au meme chemin ; deux harnais qui posent
# au meme ~/.claude/hooks s'ecrasent l'un l'autre, et aucun ne le lit dans settings.json. Le temoin
# se pose donc sur ce que la pose ECRTIT, avant d'ecrire : un fichier present avec un autre contenu
# designe un autre possesseur. La passe ne branche alors pas les hooks, nomme, et rend 3.
#
# UNE LIMITE DITE, PAS CACHEE : les competences sont posees AVANT ce test, donc un refus laisse les
# competences de ce depot en place. Le corriger demanderait de deplacer toute la pose des competences
# apres la detection, ce qui touche au bloc 1 entierement ; la version qui s'arretait la sans backup
# de settings.json a laisse le poste sans filet le 14/10, d'ou ce commentaire. Voir le temoin
# tests/resume-workstation-other-harness.sh, qui prouve le refus et le retour a la normale.
if [ "$EXEC" = 1 ] && [ "${POSE_OUTRE_HARNAIS:-0}" != 1 ]; then
  collisions=()
  for h in "$SRC"/hooks/*.py; do
    [ -f "$h" ] || continue
    cible="$DST/hooks/$(basename "$h")"
    [ -e "$cible" ] || continue
    if [ ! -f "$cible" ] || ! cmp -s "$h" "$cible"; then collisions+=("$cible"); fi
  done
  if [ "${#collisions[@]}" = 0 ] && [ -d "$DST/skills" ]; then
    for d in "$SRC"/skills/*/; do
      [ -d "$d" ] || continue
      cible="$DST/skills/$(basename "$d")"
      # Un lien est une pose d'un tiers (competence amont) : identique au contenu attendu, pas une collision.
      if [ -e "$cible" ] && [ ! -L "$cible" ] && ! diff -rq -- "$d" "$cible" >/dev/null 2>&1; then
        collisions+=("$cible")
      fi
    done
  fi
  if [ "${#collisions[@]}" -gt 0 ]; then
    echo "  $(basename "$RACINE") : ${#collisions[@]} emplacement(s) deja poses avec UN AUTRE CONTENU :"
    lim=${#collisions[@]}; [ "$lim" -gt 6 ] && lim=6
    for ((i=0;i<lim;i++)); do echo "    ${collisions[$i]}"; done
    [ "${#collisions[@]}" -gt 6 ] && echo "    ... $((${#collisions[@]}-6)) autre(s)"
    echo "  Un autre harnais possede ces emplacements : le branchement des hooks est REFUSE."
    echo "  Deux solutions, par ordre de gout :"
    echo "    - poser HARNESS_RUNTIME_DIR (et HARNESS_HOOKS_DIR) par harnais : deux poses cote a cote ;"
    echo "    - si ce poste doit basculer sur CE harnais, le declarer : POSE_OUTRE_HARNAIS=1."
    echo
    echo "resultat : hooks NON branches, competences deja posees au bloc 1 (limite dite ci-dessus)"
    # Pas d'`exit` ici. La pose doit atteindre le bloc 2 pour que SA sauvegarde horodatee de
    # settings.json existe : une passe qui meurt avant laisse le poste sans filet. C'est exactement
    # ce qui est arrive a la premiere version de ce garde, le 14/10.
    etat=3
    COLLISION_HARNAIS=1
  fi
fi

# --- 2. Les hooks ------------------------------------------------------------------------
# Les fichiers de hook vont dans ~/.claude/hooks/ (ou dans HARNESS_HOOKS_DIR, la couture client),
# et leur branchement dans settings.json vient de harness/settings-hooks.json. Le branchement se
# FUSIONNE : la cle hooks porte aussi les gardes d'un autre harnais, et les remplacer eteindrait ces
# gardes sans un mot. C'est arrive le 2026-10-10. Voir scripts/merge-settings-hooks.py.
echo "hooks :"
mkdir -p "$DST/hooks" 2>/dev/null
for h in "$SRC/hooks"/*.py; do
  [ -f "$h" ] || continue
  nom="$(basename "$h")"
  cible="$DST/hooks/$nom"
  if [ -f "$cible" ] && diff -q "$h" "$cible" >/dev/null 2>&1; then ajour=$((ajour+1)); continue; fi
  if [ "$EXEC" = 1 ]; then cp "$h" "$cible"; printf "  %-28s POSE\n" "$nom"; poses=$((poses+1))
  else printf "  %-28s A POSER\n" "$nom"; poses=$((poses+1)); fi
done

if [ -f "$SRC/settings-hooks.json" ]; then
  FUSE="$RACINE/scripts/merge-settings-hooks.py"
  if [ ! -f "$FUSE" ]; then
    printf "  %-28s ECHEC : %s absent, le branchement des hooks n'est pas pose\n" "settings.json" "$FUSE"
    etat=3
  else
    # CLAUDE_SETTINGS est passe EXPLICITEMENT. Le module a une valeur par defaut (le vrai poste) :
    # ne pas la passer fait qu'un test lance avec HARNESS_RUNTIME_DIR temporaire ecrit quand meme sur
    # le settings.json reel de la machine. Defaut mesure le 14/10 : la porte de reprise a empile 125
    # commandes de hook sur le poste de developpement, parce que seule sa sauvegarde etait derivee de
    # la cible temporaire, pas la cible.
    if ! EXEC="$EXEC" CLAUDE_SETTINGS="$DST/settings.json" \
         HARNESS_COLLISION_HARNAIS="${COLLISION_HARNAIS:-0}" \
         SAUVEGARDE_SETTINGS="$DST/settings.json.$HORODATAGE.bak" \
         python3 "$FUSE" "$SRC/settings-hooks.json"; then
      echo "  settings.json              ECHEC : rien n'est ecrit, la pose s'arrete ici"
      etat=3
    fi
  fi
fi
echo

# --- 3. Self-test : chaque hook eprouve par deux temoins ---------------------------------
# sonder <nom> <REFUS|PASSE> <hook> <charge-json> : joue la charge contre le hook et verifie le
# verdict. Un REFUS attendu qui passe, ou l'inverse, casse le self-test.
echo "self-test des hooks :"
sonder() {
  local nom="$1" attendu="$2" hook="$SRC/hooks/$3" charge="$4" sortie decision
  sortie="$(printf '%s' "$charge" | python3 "$hook" 2>/dev/null)"
  if printf '%s' "$sortie" | grep -q '"permissionDecision"[[:space:]]*:[[:space:]]*"deny"'; then
    decision=REFUS; else decision=PASSE; fi
  if [ "$decision" = "$attendu" ]; then printf "  %-42s ok (%s)\n" "$nom" "$decision"
  else printf "  %-42s ECHEC (attendu %s, obtenu %s)\n" "$nom" "$attendu" "$decision"; etat=3; fi
}

sonder "commit -m refuse"               REFUS commit-format.py \
  '{"tool_name":"Bash","tool_input":{"command":"git commit -m \"titre\""}}'
sonder "commit -F - heredoc passe"      PASSE commit-format.py \
  '{"tool_name":"Bash","tool_input":{"command":"git commit -q -F - <<'"'"'MSG'"'"'\nun titre propre\nMSG"}}'
sonder "cadratin dans un ecrit refuse"  REFUS commit-format.py \
  '{"tool_name":"Write","tool_input":{"file_path":"/tmp/x/note.md","content":"a \u2014 b"}}'
sonder "suppression nue refusee"        REFUS named-deletion.py \
  '{"tool_name":"Write","tool_input":{"file_path":"/tmp/x/a.ts","new_string":"// @ts-ignore\nconst x: any = 1"}}'
sonder "suppression nommee passe"       PASSE named-deletion.py \
  '{"tool_name":"Write","tool_input":{"file_path":"/tmp/x/a.ts","new_string":"// @ts-expect-error type genere perime, tombe a la regeneration\nconst x = 1"}}'

# Isolation multi-tenant : tenant A actif, une ecriture chez B doit etre refusee, chez A permise.
TD="$(mktemp -d)"; mkdir -p "$TD/A" "$TD/dataA" "$TD/dataB"
printf '{"nom":"A","perimetre":["%s/dataA"]}' "$TD" > "$TD/A/tenant.json"
sonder_tenant() { # $1 label  $2 attendu  $3 chemin cible
  local sortie decision
  sortie="$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s","content":"x"}}' "$3" \
    | HARNESS_TENANT=A HARNESS_TENANTS_DIR="$TD" python3 "$SRC/hooks/tenant-scope.py" 2>/dev/null)"
  if printf '%s' "$sortie" | grep -q '"permissionDecision"[[:space:]]*:[[:space:]]*"deny"'; then decision=REFUS; else decision=PASSE; fi
  if [ "$decision" = "$2" ]; then printf "  %-42s ok (%s)\n" "$1" "$decision"
  else printf "  %-42s ECHEC (attendu %s, obtenu %s)\n" "$1" "$2" "$decision"; etat=3; fi
}
sonder_tenant "tenant: ecriture hors perimetre refusee" REFUS "$TD/dataB/x"
sonder_tenant "tenant: ecriture dans perimetre passe"   PASSE "$TD/dataA/x"
rm -rf "$TD"
echo

# --- Bilan -------------------------------------------------------------------------------
echo "resultat : $poses a poser/pose(s), $ajour deja a jour."
if [ "$etat" -ne 0 ]; then echo "SELF-TEST ROUGE : un hook ne garde pas ce qu'il doit."; exit "$etat"; fi
[ "$EXEC" = 1 ] || echo "Rejouer avec --execute pour poser."
echo "self-test vert."
