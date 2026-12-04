#!/usr/bin/env bash
# render_html.sh : rendre une composition HTML en PNG au pixel pres, par Chrome sans fenetre.
#
#   render_html.sh <composition.html> <sortie.png> <largeur> <hauteur> [echelle]
#
# Fond transparent si la page ne peint pas de fond (html et body sans background) : utile pour un
# pictogramme ou une planche detouree. Les polices viennent de fichiers LOCAUX (@font-face url(...)) :
# une police distante ou systeme change le rendu d'une machine a l'autre. La taille obtenue est
# relue (sips) et comparee a la demande : un rendu tronque echoue au lieu de passer pour bon.
set -euo pipefail

[ $# -ge 4 ] || { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
IN="$1"; OUT="$2"; W="$3"; H="$4"; ECHELLE="${5:-1}"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
[ -x "$CHROME" ] || { echo "render_html.sh : Chrome introuvable ($CHROME) ; poser CHROME=<binaire>" >&2; exit 3; }
[ -f "$IN" ] || { echo "render_html.sh : composition absente : $IN" >&2; exit 2; }
IN_ABS="$(cd "$(dirname "$IN")" && pwd -P)/$(basename "$IN")"
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd -P)/$(basename "$OUT")"
rm -f "$OUT_ABS"

"$CHROME" --headless=new --disable-gpu --hide-scrollbars --no-first-run \
  --force-device-scale-factor="$ECHELLE" --window-size="$W,$H" \
  --default-background-color=00000000 --screenshot="$OUT_ABS" "file://$IN_ABS" >/dev/null 2>&1 </dev/null

[ -f "$OUT_ABS" ] || { echo "render_html.sh : aucun PNG ecrit" >&2; exit 1; }
attendu_w=$(awk "BEGIN{printf \"%d\", $W*$ECHELLE}"); attendu_h=$(awk "BEGIN{printf \"%d\", $H*$ECHELLE}")
lu_w=$(sips -g pixelWidth "$OUT_ABS" | awk '/pixelWidth/{print $2}'); lu_h=$(sips -g pixelHeight "$OUT_ABS" | awk '/pixelHeight/{print $2}')
if [ "$lu_w" != "$attendu_w" ] || [ "$lu_h" != "$attendu_h" ]; then
  echo "render_html.sh : taille ${lu_w}x${lu_h}, attendu ${attendu_w}x${attendu_h}" >&2; exit 1
fi
echo "$OUT_ABS ${lu_w}x${lu_h}"
