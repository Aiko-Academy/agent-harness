#!/usr/bin/env python3
"""Une competence enfle en silence, et la description enfle le contexte de CHAQUE tour.

La description d'une competence a invocation modele siege dans la fenetre de l'agent en
permanence, declenchee ou non : c'est une charge de contexte payee a chaque tour. Le corps, lui,
ne se charge qu'au declenchement. Rien n'arrete une description qui grossit d'edition en edition ;
`scripts/measure-skills.sh --verifier` la voit, mais un depot de harnais n'a pas toujours de CI
pour le lancer, et une porte qu'aucune commande ne joue est une intention, pas une porte.

CE QUE CE HOOK REFUSE, ET SEULEMENT CELA : un `git commit`, dans le depot ou vivent les competences
(reconnu a `scripts/measure-skills.sh` et `harness/skills-measure-baseline.tsv`), dont l'index
porte un changement de `harness/skills/*/SKILL.md`, quand `--verifier` tombe en REMONTEE contre la
baseline (une description qui grossit, le total des descriptions, ou le nombre de corps trop longs).

Il laisse passer : un commit hors de ce depot ; un commit qui ne touche aucune competence ; un
commit ou le cliquet est vert. Sortir d'un refus : resserrer la competence pour repasser sous la
baseline, ou, si la hausse est voulue (competence neuve, cas nouveau), l'accepter en rejouant
`scripts/measure-skills.sh --poser` et en committant la baseline dans le MEME commit.

Le hook ne bloque jamais sur son propre defaut : script illisible, git muet, mesure impossible, il
se retire (fail-open). Il ne refuse que sur un verdict rouge franc du cliquet.
"""

import json
import os
import re
import subprocess
import sys

GIT = re.compile(r"^(?:\s*[A-Za-z_][A-Za-z0-9_]*=\S*\s+)*\s*git\s+(?:-C\s+(?P<dir>\S+)\s+)?commit\b")
CD = re.compile(r"""(?:^|[;&|])\s*cd\s+(['"]?)([^\s'";&|]+)\1""")
HEREDOC = re.compile(r"<<-?\s*['\"]?(?P<fin>[A-Za-z_][A-Za-z0-9_]*)['\"]?")
SKILL = re.compile(r"^harness/skills/[^/]+/SKILL\.md$")


def segments(commande):
    """Les segments de commande, corps de heredoc exclus : un message qui NOMME git commit
    n'est pas un commit."""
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
        for seg in re.split(r"[;&|()]", ligne):
            yield seg


def git_texte(dossier, *args):
    try:
        s = subprocess.run(["git", "-C", dossier] + list(args), capture_output=True, timeout=10)
        return s.stdout if s.returncode == 0 else None
    except Exception:
        return None


def refuser(motif):
    sys.stdout.write(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse", "permissionDecision": "deny",
        "permissionDecisionReason": motif}}))
    sys.exit(0)


def main():
    try:
        recu = json.load(sys.stdin)
    except Exception:
        sys.exit(0)
    if recu.get("tool_name") != "Bash":
        sys.exit(0)
    commande = (recu.get("tool_input") or {}).get("command") or ""
    dossier = None
    for seg in segments(commande):
        t = GIT.match(seg)
        if t:
            cds = CD.findall(commande)
            dossier = t.group("dir") or (cds[-1][1] if cds else None) or recu.get("cwd") or "."
            break
    if dossier is None:
        sys.exit(0)
    dossier = os.path.expanduser(dossier)
    haut = git_texte(dossier, "rev-parse", "--show-toplevel")
    if not haut:
        sys.exit(0)
    racine = haut.decode().strip()

    script = os.path.join(racine, "scripts", "measure-skills.sh")
    baseline = os.path.join(racine, "harness", "skills-measure-baseline.tsv")
    if not (os.path.isfile(script) and os.path.isfile(baseline)):
        sys.exit(0)  # pas le depot des competences : rien a mesurer

    indexes = git_texte(racine, "diff", "--cached", "--name-only")
    if not indexes:
        sys.exit(0)
    touche = any(SKILL.match(l.strip())
                 for l in indexes.decode("utf-8", "replace").split("\n") if l.strip())
    if not touche:
        sys.exit(0)  # ce commit ne change aucune competence

    try:
        s = subprocess.run(["bash", script, "--verifier"], cwd=racine,
                           capture_output=True, timeout=15)
    except Exception:
        sys.exit(0)  # mesure impossible : ne pas bloquer sur un defaut d'outil
    if s.returncode == 0:
        sys.exit(0)
    rapport = (s.stdout or b"").decode("utf-8", "replace").strip()
    refuser(
        "Charge des competences en hausse. `scripts/measure-skills.sh --verifier` refuse ce "
        "commit :\n" + rapport + "\n\n"
        "Une description siege dans le contexte de l'agent a CHAQUE tour (charge permanente). "
        "Resserrer la competence pour repasser sous la baseline (methode : competence "
        "`writing-for-agents`), ou, si la hausse est voulue (competence neuve, cas nouveau), "
        "l'accepter en rejouant `scripts/measure-skills.sh --poser` et en committant la "
        "baseline `harness/skills-measure-baseline.tsv` dans le MEME commit.")


if __name__ == "__main__":
    main()
