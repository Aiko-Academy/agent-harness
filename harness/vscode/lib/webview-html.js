'use strict';
// Fonction PURE (sans dependance a l'API vscode) : construit le HTML du panneau de session. Extraite
// pour etre eprouvee par un banc headless, sans telecharger VS Code. Un cadre plein charge la coque
// servie, sous une CSP qui n'autorise QUE son origine. `frameSrc` est l'URL servie (avec jeton
// eventuel) ; la CSP ne porte que l'ORIGINE (schema://hote:port), le cadre porte l'URL complete.

function buildWebviewHtml(frameSrc, label) {
  let origin;
  try { origin = new URL(frameSrc).origin; } catch (e) { origin = String(frameSrc).replace(/\/$/, ''); }
  const iframeSrc = String(frameSrc);
  const esc = (s) => String(s)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  return [
    '<!doctype html>',
    '<html lang="fr">',
    '<head>',
    '<meta charset="utf-8">',
    '<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; ' +
      'frame-src ' + esc(origin) + '; img-src ' + esc(origin) + ' data:; ' +
      'style-src \'unsafe-inline\'; script-src \'unsafe-inline\';">',
    '<meta name="viewport" content="width=device-width, initial-scale=1">',
    '<title>' + esc(label) + '</title>',
    '<style>html,body{margin:0;padding:0;height:100%;background:#fff}iframe{border:0;width:100%;height:100vh;display:block}</style>',
    '</head>',
    '<body>',
    '<iframe id="coque" src="' + esc(iframeSrc) + '" allow="clipboard-read; clipboard-write" title="' + esc(label) + '"></iframe>',
    '<script>',
    '(function(){',
    '  var vs = typeof acquireVsCodeApi === "function" ? acquireVsCodeApi() : null;',
    '  var f = document.getElementById("coque");',
    '  f.addEventListener("load", function(){ if (vs) vs.postMessage({ type: "iframe-loaded", origin: ' + JSON.stringify(origin) + ' }); });',
    '})();',
    '</script>',
    '</body>',
    '</html>'
  ].join('\n');
}

module.exports = { buildWebviewHtml };
