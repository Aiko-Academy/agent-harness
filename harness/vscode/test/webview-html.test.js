'use strict';
// Banc HEADLESS de la fonction pure buildWebviewHtml : aucune dependance a l'API vscode, aucun
// telechargement de VS Code, aucun reseau. Il eprouve le point SENSIBLE (la CSP qui confine le cadre a
// l'origine servie, et l'echappement) ; le banc d'integration @vscode/test-electron (reseau) reste en
// option. Lancer : node test/webview-html.test.js
const assert = require('assert');
const { buildWebviewHtml } = require('../lib/webview-html');

let pass = 0, fail = 0;
function cas(nom, fn) {
  try { fn(); pass++; console.log('OK    ' + nom); }
  catch (e) { fail++; console.log('ECHEC ' + nom + ' : ' + (e && e.message)); }
}

const url = 'http://127.0.0.1:52123/?token=abc123';
const html = buildWebviewHtml(url, 'Agent Harness - Session 1');

cas('la CSP confine le cadre a l\'origine servie (frame-src origine, pas *)', () => {
  assert.ok(html.indexOf("frame-src http://127.0.0.1:52123;") !== -1, 'frame-src doit porter l\'origine exacte');
  assert.ok(html.indexOf('default-src \'none\'') !== -1, 'default-src none exige');
});

cas('le cadre charge l\'URL COMPLETE (avec le jeton)', () => {
  assert.ok(html.indexOf('src="' + url + '"') !== -1, 'l\'iframe doit porter l\'URL jetonnee complete');
});

cas('une origine malveillante ne casse pas la CSP (origine = schema://hote:port)', () => {
  const h = buildWebviewHtml('http://127.0.0.1:1/x"><script>alert(1)</script>', 'L');
  assert.ok(h.indexOf('<script>alert(1)</script>') === -1, 'le contenu injecte ne doit pas sortir brut');
  assert.ok(h.indexOf('frame-src http://127.0.0.1:1;') !== -1, 'la CSP ne porte que l\'origine');
});

cas('le label est echappe dans le titre', () => {
  const h = buildWebviewHtml(url, 'A <b>x</b> & "y"');
  assert.ok(h.indexOf('<title>A &lt;b&gt;x&lt;/b&gt; &amp; &quot;y&quot;</title>') !== -1, 'titre echappe');
});

cas('aucun nom de moteur dans le HTML genere', () => {
  assert.ok(!/deepseek/i.test(html) && !/\bdsh\b/.test(html), 'le HTML ne doit nommer aucun moteur');
});

console.log('----');
console.log('webview-html : ' + pass + ' OK, ' + fail + ' ECHEC');
process.exit(fail === 0 ? 0 : 1);
