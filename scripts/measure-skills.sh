#!/usr/bin/env bash
# Mesure les competences (harness/skills/*/SKILL.md) et, en mode --verifier,
# refuse que la charge remonte. La charge d'une competence a invocation modele
# est double : sa `description:` siege dans le contexte de l'agent A CHAQUE TOUR
# (charge de contexte permanente), son corps ne se charge qu'au declenchement.
# Le cliquet gele donc deux choses : la longueur des descriptions, et le nombre
# de corps « trop longs ». Il descend quand on resserre, il ne remonte pas.
#
# La rafraichir par --poser depuis un arbre propre et a jour, jamais a la main.
# Un depot de harnais n'a pas toujours de CI (voir la competence ci-guard :
# ce qui doit ARRETER un geste vit dans un hook) : ce cliquet se lance a la main
# ou depuis un hook, avant d'ajouter ou de grossir une competence.
#
#   scripts/measure-skills.sh              table + totaux
#   scripts/measure-skills.sh --verifier   compare a la baseline, exit 1 si ca remonte
#   scripts/measure-skills.sh --poser       reecrit la baseline sur l'etat courant
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS="$ROOT/harness/skills"
BASELINE="$ROOT/harness/skills-measure-baseline.tsv"
# Un corps est « trop long » au-dela de ce seuil d'octets. Le cliquet gele le
# NOMBRE de corps au-dessus, pas le seuil : trois competences de reference le
# depassent legitimement (la methode elle-meme est longue).
SEUIL_LONG="${SEUIL_LONG:-8000}"

mesurer() {
  # Emet, trie par nom : skill<TAB>lignes<TAB>octets<TAB>desc<TAB>invocation
  local d f n lines bytes desc inv
  for d in "$SKILLS"/*/; do
    f="$d/SKILL.md"
    [ -f "$f" ] || continue
    n="$(basename "$d")"
    lines="$(wc -l < "$f" | tr -d ' ')"
    bytes="$(wc -c < "$f" | tr -d ' ')"
    desc="$(awk '/^description:/{sub(/^description: */,"");print length($0);exit}' "$f")"
    if grep -q '^disable-model-invocation:' "$f"; then inv=user; else inv=modele; fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$n" "$lines" "$bytes" "${desc:-0}" "$inv"
  done | LC_ALL=C sort
}

totaux() {
  awk -F'\t' '{l+=$2; o+=$3; d+=$4; c++} END{printf "competences : %d\nlignes : %d\noctets : %d\ndescriptions (caracteres) : %d\n", c, l, o, d}'
}

case "${1:-}" in
  --poser)
    { printf 'skill\tlignes\toctets\tdesc\tinvocation\n'; mesurer; } > "$BASELINE"
    echo "baseline reecrite : $BASELINE"
    mesurer | totaux
    ;;
  --verifier)
    [ -f "$BASELINE" ] || { echo "manque la baseline $BASELINE (la poser par --poser)" >&2; exit 1; }
    tmp="$(mktemp)"; mesurer > "$tmp"
    rouge=0
    # Un verdict par competence : une desc qui grossit se nomme, un total ne se corrige pas.
    while IFS=$'\t' read -r n _ _ bdesc _; do
      [ "$n" = skill ] && continue
      line="$(awk -F'\t' -v k="$n" '$1==k{print; exit}' "$tmp")"
      if [ -z "$line" ]; then
        echo "competence retiree depuis la baseline : $n (rafraichir par --poser)"; continue
      fi
      cdesc="$(printf '%s' "$line" | cut -f4)"
      if [ "$cdesc" -gt "$bdesc" ]; then
        echo "REMONTEE : $n, description $bdesc -> $cdesc caracteres"; rouge=1
      fi
    done < "$BASELINE"
    # Totaux geles : somme des descriptions, et nombre de corps trop longs.
    bdesc_tot="$(awk -F'\t' 'NR>1{s+=$4}END{print s}' "$BASELINE")"
    cdesc_tot="$(awk -F'\t' '{s+=$4}END{print s}' "$tmp")"
    if [ "$cdesc_tot" -gt "$bdesc_tot" ]; then
      echo "REMONTEE : total des descriptions $bdesc_tot -> $cdesc_tot caracteres"; rouge=1
    fi
    blong="$(awk -F'\t' -v s="$SEUIL_LONG" 'NR>1 && $3>s{c++}END{print c+0}' "$BASELINE")"
    clong="$(awk -F'\t' -v s="$SEUIL_LONG" '$3>s{c++}END{print c+0}' "$tmp")"
    if [ "$clong" -gt "$blong" ]; then
      echo "REMONTEE : corps de plus de $SEUIL_LONG octets, $blong -> $clong"; rouge=1
    fi
    rm -f "$tmp"
    if [ "$rouge" = 0 ]; then
      echo "aucune remontee : descriptions <= $bdesc_tot caracteres, corps longs <= $blong, sur les competences de la baseline"
      exit 0
    fi
    exit 1
    ;;
  ""|--table)
    { printf 'skill\tlignes\toctets\tdesc\tinvocation\n'; mesurer; } | column -t -s$'\t'
    echo
    mesurer | totaux
    ;;
  *)
    echo "usage: $0 [--table|--verifier|--poser]" >&2; exit 2 ;;
esac
