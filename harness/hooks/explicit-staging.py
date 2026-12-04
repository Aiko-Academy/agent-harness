#!/usr/bin/env python3
"""Dans un arbre principal, on indexe par chemin explicite. Jamais `git add -A`, ni `commit -a`.

Deux miroirs ont ete emportes dans un depot partage par deux sessions differentes, chacune en une
commande : un `git add -A` (ou son equivalent) dans l'arbre principal, sans relire le `git status`
que l'autre session venait de remplir. Des fichiers indexes par un voisin, partis sous un titre qui
ne les nommait pas. Un registre par `commit-tree` repare l'attribution ; il ne repare pas
l'historique.

LE CRITERE EST L'ARBRE, PAS LE DEPOT. Un arbre principal est partage par construction : deux sessions
lancees dans le meme dossier y voient le meme index. Un worktree (`git worktree add`) n'a qu'un
occupant, et `add -A` y est le geste normal. Se distingue par `git rev-parse --git-dir` contre
`--git-common-dir` : egaux dans l'arbre principal, differents dans un worktree.

Refuse : `git add -A|--all|-u|--update|.|:/`, `git commit -a|--all|-am…`, dans un arbre principal.
Laisse passer : les memes dans un worktree, et tout `git add <chemins>`.
"""

import json
import os
import re
import subprocess
import sys

CD = re.compile(r"""(?:^|[;&|])\s*cd\s+(['"]?)([^\s'";&|]+)\1""")
# NOMMER N'EST PAS VISER : la commande citee dans un printf, un heredoc ou un message n'indexe rien.
# On ne juge donc que les segments de commande qui COMMENCENT par git (apres ; && || | ( ou un
# debut de ligne, avec d'eventuelles affectations d'environnement devant), hors corps de heredoc.
GIT = re.compile(r"^(?:\s*[A-Za-z_][A-Za-z0-9_]*=\S*\s+)*\s*git\s+(?:-C\s+(?P<dir>\S+)\s+)?(?P<verbe>add|commit)\b(?P<args>.*)$")
HEREDOC = re.compile(r"<<-?\s*['\"]?(?P<fin>[A-Za-z_][A-Za-z0-9_]*)['\"]?")


def fin_parenthese(s, i):
    """Index de la parenthese qui ferme celle ouverte juste avant i, guillemets respectes."""
    prof, q = 1, None
    while i < len(s):
        c = s[i]
        if q:
            if c == "\\" and q == '"':
                i += 1
            elif c == q:
                q = None
        elif c in ("'", '"'):
            q = c
        elif c == "\\":
            i += 1
        elif c == "(":
            prof += 1
        elif c == ")":
            prof -= 1
            if prof == 0:
                return i
        i += 1
    return len(s)


def decouper(ligne):
    """Coupe une ligne aux separateurs de commande (; & | et parenthese), HORS guillemets, et rend
    aussi les segments d'un `$( … )` : `x=$(git add -A)` indexe, `echo "a && git add ."` non."""
    segs, cour, interieurs, q, i = [], [], [], None, 0
    while i < len(ligne):
        c = ligne[i]
        if q:
            if q == '"' and ligne.startswith("$(", i):
                # une substitution vit aussi entre guillemets doubles : `"$(git add -A)"` indexe
                f = fin_parenthese(ligne, i + 2)
                interieurs.extend(decouper(ligne[i + 2:f]))
                cour.append("$(…)"); i = f + 1
                continue
            cour.append(c)
            if c == "\\" and q == '"' and i + 1 < len(ligne):
                cour.append(ligne[i + 1]); i += 1
            elif c == q:
                q = None
        elif c in ("'", '"'):
            q = c; cour.append(c)
        elif c == "\\":
            cour.append(ligne[i:i + 2]); i += 1
        elif ligne.startswith("$(", i):
            f = fin_parenthese(ligne, i + 2)
            interieurs.extend(decouper(ligne[i + 2:f]))
            cour.append("$(…)"); i = f
        elif c in ";&|(":
            segs.append("".join(cour)); cour = []
        else:
            cour.append(c)
        i += 1
    segs.append("".join(cour))
    return segs + interieurs


def segments(commande):
    """Les segments de commande, corps de heredoc exclus."""
    fin = None
    for ligne in (commande or "").split("\n"):
        if fin is not None:
            if ligne.strip() == fin:
                fin = None
            continue
        h = HEREDOC.search(ligne)
        if h:
            fin = h.group("fin")
            ligne = ligne[:h.start()]
        for seg in decouper(ligne):
            yield seg

ADD_MASSIF = re.compile(r"(?:^|\s)(?:-A|--all|-u|--update|--no-ignore-removal|\.|:/)(?=\s|$)")
COMMIT_MASSIF = re.compile(r"(?:^|\s)(?:--all|-a[a-zA-Z]*)(?=\s|$)")


def dernier_cd(commande):
    trouves = CD.findall(commande or "")
    return os.path.expanduser(trouves[-1][1]) if trouves else None


def rendre(charge):
    sys.stdout.write(json.dumps(charge))
    sys.exit(0)


def refuser(motif):
    rendre({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                   "permissionDecision": "deny",
                                   "permissionDecisionReason": motif}})


def git(dossier, *args):
    try:
        s = subprocess.run(["git", "-C", dossier] + list(args), capture_output=True, text=True, timeout=10)
        return s.stdout.strip() if s.returncode == 0 else None
    except Exception:
        return None


def arbre_principal(dossier):
    """Vrai dans un arbre principal, faux dans un worktree ; None si ce n'est pas un depot."""
    d = git(dossier, "rev-parse", "--git-dir")
    c = git(dossier, "rev-parse", "--git-common-dir")
    if d is None or c is None:
        return None
    return os.path.realpath(os.path.join(dossier, d)) == os.path.realpath(os.path.join(dossier, c))


def main():
    try:
        recu = json.load(sys.stdin)
    except Exception:
        sys.exit(0)
    if recu.get("tool_name") != "Bash":
        sys.exit(0)
    commande = (recu.get("tool_input") or {}).get("command") or ""
    for seg in segments(commande):
        t = GIT.match(seg)
        if not t:
            continue
        verbe, args = t.group("verbe"), t.group("args") or ""
        massif = ADD_MASSIF.search(args) if verbe == "add" else COMMIT_MASSIF.search(args)
        if not massif:
            continue
        dossier = os.path.expanduser(t.group("dir") or dernier_cd(commande) or recu.get("cwd") or ".")
        if arbre_principal(dossier) is not True:
            continue
        haut = git(dossier, "rev-parse", "--show-toplevel") or dossier
        refuser(
            f"Indexation massive refusee dans l'arbre principal de {haut} : `git {verbe}{args.rstrip()}`. "
            "Un arbre principal est partage par construction, et un `add -A` y emporte ce qu'une session "
            "voisine a indexe (deux miroirs emportes ainsi le 2026-09-11). Indexer par chemin explicite "
            "(`git add <fichier>…`) apres avoir lu `git status`, ou travailler dans un worktree, ou le "
            "meme geste est permis.")
    sys.exit(0)


if __name__ == "__main__":
    main()
