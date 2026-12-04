#!/usr/bin/env bash
# Temoin de l'extension VS Code (onglets natifs, engine-agnostique).
#
# Reproductible sans reseau pour l'essentiel :
#   - le banc HEADLESS de la fonction pure buildWebviewHtml passe (CSP confinee a l'origine,
#     echappement, aucun nom de moteur) : aucun telechargement de VS Code ;
#   - l'IDENTITE de l'extension (ce qui entre dans le .vsix) ne nomme aucun moteur ;
#   - si vsce est installe (npm install), le .vsix se construit et n'embarque ni node_modules ni tests.
# Le banc d'integration electron (@vscode/test-electron, reseau) reste en option, hors de ce temoin.
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
EXT="$REPO/harness/vscode"
[ -d "$EXT" ] || { echo "extension introuvable: $EXT" >&2; exit 2; }
command -v node >/dev/null || { echo "node requis" >&2; exit 2; }

PASS=0; FAIL=0; SKIP=0
ok()   { PASS=$((PASS+1)); printf 'OK    %s\n' "$1"; }
non()  { FAIL=$((FAIL+1)); printf 'ECHEC %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }
saut() { SKIP=$((SKIP+1)); printf 'SAUT  %s\n' "$1"; }

# 1. Banc headless de la fonction pure.
if node "$EXT/test/webview-html.test.js" >/dev/null 2>&1; then
  ok "banc headless buildWebviewHtml (CSP, echappement, sans moteur)"
else
  non "banc headless buildWebviewHtml rouge" "$(node "$EXT/test/webview-html.test.js" 2>&1 | tail -3)"
fi

# 2. Identite de l'extension (ce qui entre dans le .vsix) : aucun nom de moteur. On exclut node_modules
#    (dev), test/ (il NOMME les tokens pour verifier qu'ils ne sont pas dans le HTML) et le .vsix lui-meme.
n="$(find "$EXT" -type f \
       -not -path '*/node_modules/*' -not -path '*/test/*' -not -name '*.vsix' -print0 2>/dev/null \
     | xargs -0 grep -IiEc 'deepseek|(^|[^a-z])dsh([^a-z]|$)' 2>/dev/null \
     | awk -F: '{s+=$NF} END{print s+0}')"
[ "${n:-1}" = 0 ] && ok "identite de l'extension : 0 nom de moteur" \
  || { non "identite de l'extension porte $n occurrence(s)"; \
       find "$EXT" -type f -not -path '*/node_modules/*' -not -path '*/test/*' -not -name '*.vsix' -print0 \
         | xargs -0 grep -IiEn 'deepseek|(^|[^a-z])dsh([^a-z]|$)' 2>/dev/null | head; }

# 3. .vsix reproductible, s'il peut se construire (vsce installe). Sinon, saute en le disant.
VSCE="$EXT/node_modules/.bin/vsce"
if [ -x "$VSCE" ]; then
  rm -f "$EXT"/*.vsix
  if ( cd "$EXT" && npm run package >/dev/null 2>&1 ); then
    VSIX="$(ls -t "$EXT"/*.vsix 2>/dev/null | head -1)"
    if [ -n "$VSIX" ]; then
      ok "le .vsix se construit ($(basename "$VSIX"))"
      if command -v unzip >/dev/null; then
        contenu="$(unzip -l "$VSIX" 2>/dev/null)"
        if printf '%s' "$contenu" | grep -qE 'node_modules/|extension/test/'; then
          non ".vsix embarque node_modules ou tests" "$(printf '%s' "$contenu" | grep -E 'node_modules/|extension/test/' | head)"
        else
          ok ".vsix n'embarque ni node_modules ni tests"
        fi
      else saut "unzip absent : contenu du .vsix non inspecte"; fi
    else non ".vsix non produit apres npm run package"; fi
  else non "npm run package a echoue"; fi
else
  saut ".vsix non construit (vsce absent : lancer 'npm install' dans harness/vscode)"
fi

echo "----"
printf 'extension VS Code : %s OK, %s ECHEC, %s SAUT\n' "$PASS" "$FAIL" "$SKIP"
[ "$FAIL" = 0 ]
