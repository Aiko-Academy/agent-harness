#!/usr/bin/env python3
"""Un tenant ne touche que ses propres donnees. 1 client = 1 tenant.

Dans un deploiement multi-client, chaque client est un TENANT : son propre perimetre de donnees, ses
propres secrets, son propre overlay. Ce hook fait tenir la frontiere a l'ECRITURE : quand un tenant
est actif, une ecriture hors de son perimetre est refusee. Une regle en prose ne refuse rien ; ce
hook si.

Comment il sait quel tenant est actif : la variable `HARNESS_TENANT`. Sans elle, mode mono-tenant,
le hook passe. Avec elle, il lit `$HARNESS_TENANTS_DIR/<tenant>/tenant.json` (defaut
`~/.claude/tenants`), dont le champ `perimetre` liste les chemins autorises.

FAIL CLOSED : tenant actif mais config illisible = perimetre inconnu = ecriture refusee. Un garde qui
s'ouvre quand il ne sait pas ne garde rien.

Ce hook tient la frontiere des ECRITURES de fichier (Write, Edit, NotebookEdit). L'isolation d'une
EXECUTION non fiable se fait par le bac a sable (competence run-in-sandbox), complementaire.
"""

import json
import os
import sys


def rendre(charge):
    sys.stdout.write(json.dumps(charge))
    sys.exit(0)


def refuser(motif):
    rendre({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                   "permissionDecision": "deny",
                                   "permissionDecisionReason": motif}})


def main():
    tenant = os.environ.get("HARNESS_TENANT")
    if not tenant:
        sys.exit(0)  # mono-tenant : rien a isoler

    try:
        recu = json.load(sys.stdin)
    except Exception:
        sys.exit(0)
    if recu.get("tool_name") not in ("Write", "Edit", "NotebookEdit"):
        sys.exit(0)

    base = os.environ.get("HARNESS_TENANTS_DIR", os.path.expanduser("~/.claude/tenants"))
    conf_path = os.path.join(base, tenant, "tenant.json")
    try:
        conf = json.load(open(conf_path))
    except Exception:
        refuser(f"Tenant actif '{tenant}' mais {conf_path} est illisible : perimetre inconnu, "
                "ecriture refusee par surete (fail closed).")

    perimetre = [os.path.realpath(os.path.expanduser(p)) for p in conf.get("perimetre", [])]
    entree = recu.get("tool_input") or {}
    chemin = entree.get("file_path") or entree.get("notebook_path") or ""
    if not chemin:
        sys.exit(0)
    cible = os.path.realpath(os.path.expanduser(chemin))
    if any(cible == p or cible.startswith(p + os.sep) for p in perimetre):
        sys.exit(0)  # dans le perimetre du tenant

    lisible = ", ".join(conf.get("perimetre", [])) or "aucun chemin declare"
    refuser(f"Hors du perimetre du tenant '{tenant}'. {chemin} n'est sous aucun de ses chemins "
            f"autorises ({lisible}). Un tenant ne touche que ses propres donnees ; changer de tenant "
            "se fait en changeant HARNESS_TENANT, jamais en ecrivant chez le voisin.")


if __name__ == "__main__":
    main()
