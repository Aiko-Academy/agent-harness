#!/usr/bin/env python3
"""Normaliseur de tool_name au POINT DE DISPATCH d'outil (couche harnais, engine-agnostique).

POURQUOI. Un runtime d'agent qui parle a un moteur par la route OpenAI-compatible emet ses appels
d'outil avec des noms EN MINUSCULE (`bash`, `write`, `edit`, `create`), alors que les gardes
fail-closed de ce harnais filtrent sur les noms CAPITALISES (`if tool_name != "Bash": return`) et
s'auto-sautent sinon. Le reste de la charge est deja au bon format (`command` ; `file_path`/`content` ;
`file_path`/`old_string`/`new_string`), donc SEUL le tool_name est a corriger.

CE QUE FAIT CE SHIM. Il lit la charge JSON {tool_name, tool_input, cwd} sur stdin, reecrit `tool_name`
vers la forme capitalisee attendue par les gardes, puis passe la main au VRAI garde (argv[1:]) avec la
charge corrigee sur son stdin, et renvoie fidelement sa sortie standard et son code de sortie. Zero
modification des gardes ; le shim est le POINT UNIQUE ou le dispatch d'un moteur quelconque rencontre
les gardes. Le modele est invisible pour le garde : il ne lit que la charge, donc l'agnosticisme au
moteur est structurel.

USAGE (dans le reglage du runtime, un garde par appel) :
    harness/engine/dispatch-normalize.py harness/hooks/explicit-staging.py

FAIL-CLOSED. Si le vrai garde ne peut pas etre lance, le shim REND un refus (un garde qui ne peut pas
tourner doit bloquer). Une charge illisible est transmise telle quelle au garde.
"""

import json
import subprocess
import sys

MAP = {
    "bash": "Bash",
    "write": "Write",
    "create": "Write",
    "edit": "Edit",
    "multiedit": "MultiEdit",
    "notebookedit": "NotebookEdit",
}

DENY = {
    "hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": "dispatch-normalize : le garde n'a pas pu tourner, action refusee (fail-closed).",
    }
}


def main():
    if len(sys.argv) < 2:
        sys.stdout.write(json.dumps(DENY))
        sys.exit(0)

    raw = sys.stdin.read()
    try:
        payload = json.loads(raw)
        tn = payload.get("tool_name")
        if isinstance(tn, str) and tn in MAP:
            payload["tool_name"] = MAP[tn]
        corrige = json.dumps(payload)
    except Exception:
        corrige = raw

    try:
        r = subprocess.run(sys.argv[1:], input=corrige, text=True,
                           capture_output=True, timeout=30)
    except Exception as e:
        sys.stderr.write("dispatch-normalize : garde injoignable (%s)\n" % e)
        sys.stdout.write(json.dumps(DENY))
        sys.exit(0)

    if r.stdout:
        sys.stdout.write(r.stdout)
    if r.stderr:
        sys.stderr.write(r.stderr)
    sys.exit(r.returncode)


if __name__ == "__main__":
    main()
