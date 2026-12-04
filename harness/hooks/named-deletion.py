#!/usr/bin/env python3
"""Une suppression de controle sans raison nommee est une dette anonyme.

Quand le cliquet de typage atteint zero, plus aucune erreur `tsc` ne passe, mais la dette se deplace
au lieu de se resorber : elle migre vers des `any` et des suppressions, qui ne cassent pas la
compilation mais la rendent muette a l'endroit precis ou le code touche de l'argent. Les defauts
typiques y vivent : une enveloppe {data,error} prise pour un resultat, une echelle absente, un champ
optionnel traite comme toujours present.

CE QUE CE HOOK REFUSE : l'AJOUT d'un `@ts-ignore`, `@ts-expect-error` ou `eslint-disable` sans texte
qui dise ce qui manque. Il ne compte pas, il ne refuse pas les suppressions existantes, et il ne
juge que les lignes que l'ecriture apporte.

La forme qui passe :
    // @ts-expect-error types generes perimes, tombe avec la regeneration des types
    // eslint-disable-next-line no-console -- sortie du runner, lue par la supervision

Le `--` est la syntaxe d'eslint pour une description, pas une invention de la maison.

Un depot en lecture seule n'est pas dispense ici : le hook qui protege ces depots refuse deja toute
ecriture chez eux, et nommer leur chemin dans ce fichier ferait refuser la commande qui l'edite.
"""

import json
import os
import re
import sys

EXTENSIONS = (".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs")
# Ce qui n'est pas ecrit a la main ne porte pas de dette : types generes et sorties de construction.
# COUTURE CLIENT : ajoute ici le chemin de tes types generes (ex. "generated/types.ts").
DISPENSES = ("/node_modules/", "/dist/", "/out/", "/build/", "/.next/",
             "/generated/types.ts")

TS = re.compile(r"@ts-(?:ignore|expect-error|nocheck)\b(?P<suite>.*)$")
ESLINT = re.compile(r"eslint-disable(?:-next-line|-line)?\b(?P<suite>.*)$")
# Un nom de regle n'est pas une raison : on exige ce qu'eslint appelle une description.
DESCRIPTION = re.compile(r"--\s*(?P<texte>\S.*)$")
MINIMUM = 10


def refuser(motif):
    sys.stdout.write(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse", "permissionDecision": "deny",
        "permissionDecisionReason": motif}}))
    sys.exit(0)


def nue(ligne):
    """Rend le nom de la directive si elle est posee sans raison, sinon None."""
    t = TS.search(ligne)
    if t:
        suite = t.group("suite").strip().lstrip("-").strip().rstrip("*/").strip()
        return t.group(0).split()[0].rstrip(":") if len(suite) < MINIMUM else None
    e = ESLINT.search(ligne)
    if e:
        d = DESCRIPTION.search(e.group("suite"))
        if not d or len(d.group("texte").rstrip("*/").strip()) < MINIMUM:
            return "eslint-disable"
    return None


def main():
    try:
        recu = json.load(sys.stdin)
    except Exception:
        sys.exit(0)
    if recu.get("tool_name") not in ("Write", "Edit", "NotebookEdit"):
        sys.exit(0)
    entree = recu.get("tool_input") or {}
    chemin = entree.get("file_path") or entree.get("notebook_path") or ""
    if not chemin.endswith(EXTENSIONS) or any(m in chemin for m in DISPENSES):
        sys.exit(0)
    neuf = entree.get("content") or entree.get("new_string") or entree.get("new_source") or ""
    ancien = entree.get("old_string") or ""
    for ligne in neuf.split("\n"):
        if not nue(ligne) or ligne in ancien:
            continue
        refuser(
            f"Suppression de controle sans raison nommee dans {os.path.basename(chemin)} : "
            f"`{ligne.strip()[:80]}`. Une suppression nue est une dette anonyme : personne ne saura "
            "plus ce qui la fera tomber. Nommer ce qui manque sur la meme ligne.\n"
            "  // @ts-expect-error types generes perimes, tombe avec la regeneration des types\n"
            "  // eslint-disable-next-line no-console -- sortie du runner, lue par la supervision\n"
            "Si le type peut etre ecrit, l'ecrire : elargir un type pour faire taire le "
            "compilateur est le mauvais echange.")
    sys.exit(0)


if __name__ == "__main__":
    main()
