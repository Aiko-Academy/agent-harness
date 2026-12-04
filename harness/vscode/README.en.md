# VS Code extension: native session tabs

*Francais : [README.md](README.md) | English (this page)*

Brings the "several sessions as tabs" experience INTO VS Code: an icon in the editor title bar, and one
NATIVE editor tab per session (a `WebviewPanel` that renders the served shell). Engine-agnostic: the panel
only renders the shell; it names no engine. Chosen by measurement in the upstream instance: webview, not an
automation-only protocol (no interactive UI).

## Safety: guardrails are not bypassable from a panel

The host only launches the configured runner to START the shell (argv, no shell string) and runs no agent
tool on the side. Every tool call from a session goes through the shell host's dispatch point, where the
fail-closed guardrails bite. A panel cannot bypass them. The panel's CSP confines the iframe to the served
ORIGIN (checked by the test harness).

## Build the .vsix

```bash
cd harness/vscode
npm install            # installs @vscode/vsce (the only devDependency)
npm run package        # produces agent-harness-vscode-<version>.vsix (gitignored)
code --install-extension agent-harness-vscode-*.vsix   # then "Developer: Reload Window"
```

In dev, without installing: open `harness/vscode/` in VS Code and press F5.

## Configure

| setting | role |
|---|---|
| `agent-harness.serverUrl` | tokenized URL of an already-served shell (with `?token=...`) |
| `agent-harness.serverCommand` | the runner that serves the shell (seam); otherwise set `serverUrl` |
| `agent-harness.workspace` | the default guarded workspace to serve |

On clicking the icon: if `serverUrl` is set, the extension opens a tab on it; otherwise it STARTS the shell
via `serverCommand` (or `HARNESS_SERVE_CMD`), captures the tokenized URL it prints, and opens the tab.
Later clicks reuse the shell and open more tabs (concurrent sessions).

## Brand (white-label slot)

The name, command titles and icon are the extension's identity (its `package.json` and
`resources/icon.svg`). The default is neutral ("Agent Harness"). A deployment rebrands by mirroring the
brand slot `harness/brand/brand.json`: edit `displayName`, the titles, `resources/icon.svg`, then re-run
`npm run package`. No engine name appears in the identity.

## Tests

- Headless test bench (no VS Code download, no network): `npm test` or `node test/webview-html.test.js`
  exercises the pure `buildWebviewHtml` function (CSP confined to the origin, escaping, no engine name).
- Reproducibility: `npm run package` produces the `.vsix`.
- Electron integration bench (`@vscode/test-electron`, downloads VS Code): OPTIONAL, outside the default
  reproducible path.
