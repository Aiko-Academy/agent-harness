# Extension VS Code : onglets de session natifs

*Francais (cette page) | English : [README.en.md](README.en.md)*

Retrouve l'experience "plusieurs sessions en onglets" DANS VS Code : une icone dans le bandeau
(`editor/title`), et un onglet d'editeur NATIF par session (un `WebviewPanel` qui rend la coque servie).
Engine-agnostique : le panneau ne fait que rendre la coque ; il ne nomme aucun moteur. Voie tranchee par
mesure dans l'instance amont : webview, pas un protocole d'automatisation (automation-only, sans UI
interactive).

## Surete : les gardes ne se contournent pas depuis un panneau

L'hote ne lance QUE le runner configure pour DEMARRER la coque (argv, sans shell) et n'execute aucun
outil d'agent a cote. Tout appel d'outil d'une session traverse le dispatch de l'hote de la coque, ou
mordent les gardes fail-closed. Un panneau ne peut pas les contourner. La CSP du panneau confine le
cadre a l'ORIGINE servie (eprouvee par le banc).

## Construire le .vsix

```bash
cd harness/vscode
npm install            # installe @vscode/vsce (seule devDependency)
npm run package        # produit agent-harness-vscode-<version>.vsix (gitignore)
code --install-extension agent-harness-vscode-*.vsix   # puis "Developer: Reload Window"
```

En dev, sans installer : ouvrir `harness/vscode/` dans VS Code et F5.

## Configurer

| reglage | role |
|---|---|
| `agent-harness.serverUrl` | URL jetonnee d'une coque deja servie (avec `?token=...`) |
| `agent-harness.serverCommand` | le runner qui sert la coque (couture) ; sinon regler `serverUrl` |
| `agent-harness.workspace` | le workspace garde servi par defaut |

Au clic sur l'icone : si `serverUrl` est pose, l'extension ouvre un onglet dessus ; sinon elle DEMARRE
la coque par `serverCommand` (ou `HARNESS_SERVE_CMD`), capte l'URL jetonnee qu'elle imprime, et ouvre
l'onglet. Les clics suivants reutilisent la coque et ouvrent d'autres onglets (sessions concurrentes).

## Marque (slot white-label)

Le nom, les titres de commande et l'icone sont l'identite de l'extension (son `package.json` et
`resources/icon.svg`). Le defaut est neutre ("Agent Harness"). Un deploiement rebrande en miroir du slot de marque
`harness/brand/brand.json` : editer `displayName`, les titres, `resources/icon.svg`, puis
re-`npm run package`. Aucun nom de moteur ne figure dans l'identite.

## Temoins

- Banc headless (sans telecharger VS Code, sans reseau) : `npm test` ou `node test/webview-html.test.js`
  eprouve la fonction pure `buildWebviewHtml` (CSP confinee a l'origine, echappement, aucun nom de
  moteur).
- Reproductibilite : `npm run package` produit le `.vsix`.
- Banc d'integration electron (`@vscode/test-electron`, telecharge VS Code) : en OPTION, hors du chemin
  reproductible par defaut.
