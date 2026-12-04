// Hote VS Code mince : un WebviewPanel par session = un onglet d'editeur NATIF. Le panneau ne fait que
// RENDRE la coque servie (engine-agnostique). Au clic, l'hote DEMARRE la coque par le seul runner
// configure (argv, sans shell) et capte l'URL jetonnee qu'elle imprime, puis charge le cadre dessus.
// Lancer la coque, c'est demarrer l'hote GARDE, pas executer un outil : l'hote n'execute aucun appel
// d'outil d'agent a cote ; tout appel d'outil d'une session traverse le dispatch de l'hote, ou mordent
// les gardes fail-closed. Aucun chemin d'instance ni nom de moteur : le serveur se regle par config.
'use strict';

const vscode = require('vscode');
const fs = require('fs');
const cp = require('child_process');
const { buildWebviewHtml } = require('./lib/webview-html');

const PRODUIT = (() => { try { return require('./package.json').displayName || 'Agent Harness'; }
                         catch (e) { return 'Agent Harness'; } })();
const NS = 'agent-harness';

let sessionCount = 0;
let managed = null; // coque lancee par l'hote cette session : { child, url, starting }

// L'URL jetonnee que la coque imprime : http://127.0.0.1:<port>/?token=<...>. On exige le jeton.
const URL_JETONNEE = /https?:\/\/127\.0\.0\.1:\d+\/?\?token=[^\s"']+/;

function resolveServerCommand() {
  const configured = vscode.workspace.getConfiguration(NS).get('serverCommand');
  if (configured && String(configured).trim()) return String(configured).trim();
  const env = process.env.HARNESS_SERVE_CMD;
  if (env && String(env).trim()) return String(env).trim();
  return ''; // aucun chemin en dur : le serveur se regle par config (couture)
}

// Rend l'URL jetonnee de la coque. Override par le reglage serverUrl ; sinon DEMARRE la coque une fois
// par le runner configure et reutilise son URL. Spawn en argv (shell:false) : aucune chaine shell.
function ensureServerUrl(context, out) {
  const configured = String(vscode.workspace.getConfiguration(NS).get('serverUrl') || '').trim();
  if (configured) return Promise.resolve(configured);
  if (managed && managed.url && managed.child && managed.child.exitCode === null) return Promise.resolve(managed.url);
  if (managed && managed.starting) return managed.starting;

  const cmd = resolveServerCommand();
  if (!cmd) {
    return Promise.reject(new Error(
      'aucun serveur configure : regler ' + NS + '.serverUrl (URL jetonnee deja servie) ou ' + NS +
      '.serverCommand (le runner qui sert la coque).'));
  }
  if (!fs.existsSync(cmd)) return Promise.reject(new Error('runner introuvable: ' + cmd + ' (regler ' + NS + '.serverCommand)'));

  const starting = new Promise((resolve, reject) => {
    let settled = false;
    const finir = (fn, v) => { if (!settled) { settled = true; clearTimeout(timer); fn(v); } };
    out.appendLine('[serveur] demarrage de la coque : ' + cmd);
    const child = cp.spawn(cmd, [], {
      cwd: require('path').dirname(cmd),
      env: Object.assign({}, process.env, { HARNESS_NO_OPEN: '1' }),
      shell: false
    });
    managed = { child, url: null, starting };
    const onData = (buf) => {
      const text = buf.toString();
      out.append(text);
      const m = text.match(URL_JETONNEE);
      if (m) { managed.url = m[0]; finir(resolve, m[0]); }
    };
    child.stdout.on('data', onData);
    child.stderr.on('data', onData);
    child.on('error', (e) => finir(reject, e));
    child.on('exit', (code) => { out.appendLine('[serveur] arret (code ' + code + ')'); managed = null; finir(reject, new Error('la coque s-est arretee (code ' + code + ')')); });
    const timer = setTimeout(() => finir(reject, new Error('la coque n-a pas annonce son URL en 120 s')), 120000);
  });
  starting.then(() => { if (managed) managed.starting = null; }, () => { managed = null; });
  context.subscriptions.push({ dispose: () => { try { if (managed && managed.child) managed.child.kill(); } catch (e) {} } });
  return starting;
}

async function openSessionPanel(context, onLoaded, urlOverride) {
  const cfg = vscode.workspace.getConfiguration(NS);
  const serverUrl = urlOverride || String(cfg.get('serverUrl') || 'http://127.0.0.1:3091');
  const workspace = String(cfg.get('workspace') || 'defaut');

  const external = await vscode.env.asExternalUri(vscode.Uri.parse(serverUrl));

  sessionCount += 1;
  const n = sessionCount;
  const label = PRODUIT + ' - Session ' + n;

  const panel = vscode.window.createWebviewPanel(
    'agentHarnessSession',
    label,
    { viewColumn: vscode.ViewColumn.Active, preserveFocus: false },
    { enableScripts: true, retainContextWhenHidden: true }
  );
  panel.webview.html = buildWebviewHtml(external.toString(), label);

  panel.webview.onDidReceiveMessage((msg) => {
    if (msg && msg.type === 'iframe-loaded') {
      vscode.commands.executeCommand('setContext', 'agentHarness.lastLoadedOrigin', msg.origin);
      if (typeof onLoaded === 'function') onLoaded(msg, panel);
    }
  }, undefined, context.subscriptions);

  context.subscriptions.push(panel);
  return { panel, label, workspace, serverUrl, external: external.toString() };
}

function activate(context) {
  const out = vscode.window.createOutputChannel(PRODUIT);
  context.subscriptions.push(out);

  context.subscriptions.push(
    vscode.commands.registerCommand(NS + '.newSession', async () => {
      try {
        const url = await vscode.window.withProgress(
          { location: vscode.ProgressLocation.Notification, title: PRODUIT + ' : demarrage de la coque...' },
          () => ensureServerUrl(context, out)
        );
        const s = await openSessionPanel(context, undefined, url);
        out.appendLine('[session] ' + s.label + ' -> ' + s.external);
      } catch (e) {
        vscode.window.showErrorMessage(PRODUIT + ' : ' + String((e && e.message) || e) +
          ' (regler ' + NS + '.serverUrl sur une URL jetonnee deja servie, ou ' + NS + '.serverCommand).');
      }
    })
  );

  context.subscriptions.push(
    vscode.commands.registerCommand(NS + '.startServer', async () => {
      const cmd = resolveServerCommand();
      if (!cmd || !fs.existsSync(cmd)) {
        vscode.window.showErrorMessage(PRODUIT + ' : runner introuvable (' + (cmd || 'non configure') + '). Regler ' + NS + '.serverCommand.');
        return;
      }
      const term = vscode.window.createTerminal({ name: PRODUIT });
      term.show(true);
      term.sendText(JSON.stringify(cmd).slice(1, -1));
    })
  );

  return {
    // Surface de test : le banc verifie le cablage sans reseau.
    buildWebviewHtml,
    openSessionPanel: (onLoaded, url) => openSessionPanel(context, onLoaded, url),
    resolveServerCommand,
    _reset: () => { sessionCount = 0; }
  };
}

function deactivate() {
  try { if (managed && managed.child) managed.child.kill(); } catch (e) {}
  managed = null;
}

module.exports = { activate, deactivate, buildWebviewHtml };
