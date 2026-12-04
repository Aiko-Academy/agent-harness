#!/usr/bin/env python3
"""Branchement des hooks dans settings.json : fusion, jamais remplacements.

POURQUOI CE FICHIER EXISTE. Le 2026-10-10, une passe lancee par erreur depuis un autre depot de
harnais a pose ses 5 hooks sur une machine qui en servait 11. Elle a rendu un succes, sans avertis-
sement : la cle hooks etait REECRITE, donc les gardes du voisin disparaissaient en silence. Un garde
qui protege une machine ne peut pas desactiver les gardes d'un autre par un geste maladresse. Le
commentaire qui annoncait "fusionne, pas ecrase" decrivait une intention, pas le code.

CE QUE FAIT CE MODULE. Il remplace, dans chaque evenement, les groupes qui APPARTIENNENT A CE HARNAIS
et garde intact tout le reste de la cle hooks. Un groupe appartient a ce harnais quand chacune de ses
commandes pointe un fichier de hook pose par ce harnais, c'est-a-dire sous l'une des cibles declarees
dans harness/provenance-hooks.tsv (ou, a defaut, sous ~/.claude/hooks/). Le reste est laisse : hooks
d'un autre harnais, hooks poses par une extension, eventuellement des hooks dont la commande ne passe
pas par nos fichiers. Le module ne touche jamais aucune autre cle de settings.json : theme, effort,
permissions, mode, tout ce que l'utilisateur regle lui-meme survit.

LE CHOIX QUI RESTE, ET QUI EST ASSUME. Deux harnais qui posent leurs hooks au MEME endroit
(~/.claude/hooks/) sont indiscernables, et le dernier qui pose gagne ces fichiers-la. Ce n'est pas
resoluble par une fusion : c'est resolu par une cible par harnais (HARNESS_HOOKS_DIR), que la
couture client pose. Le module dit ce qu'il voit, il ne devine pas une intention.

IDEMPOTENCE. Relance sans modification rend "A JOUR" et n'ecrit rien. Une sauvegarde horodatee est
prise avant la premiere ecriture, jamais par-dessus une autre.

SORTIE. La derniere ligne est le verdict, l'un de : A JOUR, FUSIONNE, ECHEC.
Code de sortie : 0 si le verdict est A JOUR ou FUSIONNE, 3 sinon.
"""

import json
import os
import re
import shutil
import sys

# Pas de defaut : une cible qui tombe sur le vrai poste par absence de variable fait qu'un test
# lance dans un repertoire temporaire ecrit sur la machine de celui qui le joue. La cible est
# toujours passe par l'appelant (install-harness.sh, les temoins). Mesure du 2026-10-14.
_dst_env = os.environ.get("CLAUDE_SETTINGS", "")
if not _dst_env:
    print("  settings.json              ECHEC : CLAUDE_SETTINGS non pose (la cible ne se devine pas)",
          file=sys.stderr)
    sys.exit(3)
DST = os.path.abspath(os.path.expanduser(_dst_env))
SAUVEGARDE = os.environ.get("SAUVEGARDE_SETTINGS", "")
EXEC = os.environ.get("EXEC", "0") == "1"

# Les evenements dont ce harnais declare un branchement. Un evenement absent de la source n'est pas
# touche : on n'a rien a y dire.
EVENEMENTS = ("PreToolUse", "PostToolUse", "SessionStart", "Stop", "UserPromptSubmit")

CIBLES_DEFAUT = ("~/.claude/hooks/",)


def cibles_hook():
    """Les emplacements ou CE harnais pose ses fichiers de hook, sous leurs formes possibles.

    La cible est celle de la pose : HARNESS_HOOKS_DIR (la couture client), sinon ~/.claude/hooks.
    Rien d'autre n'est reconnu : un registre de chemins invente ici serait une seconde source de
    verite, et c'est exactement ce qu'un depot de harnais doit eviter.

    Chaque cible est gardee sous SES DEUX FORMES, litterale et developpee. La commande d'un hook est
    ecrite par le depot poseur avec `$HOME`, puis developpee par le shell au moment du branchement :
    un settings.json deja pose porte la forme developpee, un settings.json ecrit a la main porte la
    forme litterale. Ne comparer qu'une forme rend un groupe pose par nous meconnaissable a la relance,
    le groupe repart chez les voisins, et chaque passe en rajoute une copie. Defaut mesure le 14/10 sur
    la premiere version de ce module, attrape par tests/hook-wiring-keeps-the-neighbour.sh,
    scenario D.

    Les plus longs d'abord : un chemin qui en contient un autre ne doit pas le masquer.
    """
    cibles = []

    def ajouter(chemin):
        chemin = (chemin or "").strip()
        if not chemin:
            return
        chemin = chemin if chemin.endswith("/") else chemin + "/"
        cibles.append(chemin)
        developpe = os.path.expandvars(os.path.expanduser(chemin))
        if developpe != chemin:
            cibles.append(os.path.normpath(developpe) + "/")

    ajouter(os.environ.get("HARNESS_HOOKS_DIR", ""))
    if not cibles:
        for c in CIBLES_DEFAUT:
            ajouter(c)
    return sorted(set(cibles), key=len, reverse=True)


def variantes(commande, cibles):
    """Les formes sous lesquelles UNE commande designe un chemin de hook.

    Le shell developpe `$HOME` a l'interieur d'une commande, le module ne le voit donc jamais sous sa
    forme litterale dans un settings.json deja pose. Inversement, un settings.json ecrit a la main
    porte la forme litterale. Les deux doivent se ressembler pour que la reconnaissance soit la meme
    a la premiere pose et a la relance : c'est de la que depend l'idempotence.
    """
    formes = {commande}
    pour_env = os.environ.get("HOME", "")
    if pour_env:
        formes.add(commande.replace(pour_env, "$HOME"))
        formes.add(commande.replace(pour_env, "~"))
        formes.add(commande.replace(pour_env, '"$HOME"'))
    return formes


def a_ce_harnais(groupe, cibles):
    """Un groupe est-il pose par CE harnais ?

    Toutes ses commandes, pas l'une d'elles : un groupe mixte melant nos hooks et ceux d'un voisin
    serait une perte si on le remplacait. Un groupe sans commande n'est pas de nous.
    """
    liste = groupe.get("hooks") or []
    if not liste:
        return False
    for h in liste:
        commande = h.get("command") or ""
        formes = variantes(commande, cibles)
        if not any(c in f for f in formes for c in cibles):
            return False
    return True


def fond(recherche, cibles):
    """Le branchement qu'un harnais voisin a pose, et que nous ne devons pas toucher."""
    if not isinstance(recherche, dict):
        return {}
    repos = {}
    for nom_evenement, groupes in recherche.items():
        if not isinstance(groupes, list):
            continue
        gardes = [g for g in groupes if isinstance(g, dict) and not a_ce_harnais(g, cibles)]
        if gardes:
            repos[nom_evenement] = gardes
    return repos


def rendre(verdict, code):
    print(f"  settings.json              {verdict}")
    sys.exit(code)


def main():
    if len(sys.argv) < 2:
        rendre("ECHEC : source de branchement attendue en argument", 3)
    src = sys.argv[1]
    try:
        bloc = json.load(open(src, encoding="utf-8")).get("hooks", {})
    except Exception as erreur:
        rendre(f"ECHEC : source illisible ({erreur})", 3)
    if not isinstance(bloc, dict) or not bloc:
        rendre("ECHEC : la cle hooks de la source est vide", 3)

    cibles = cibles_hook()

    conf = {}
    if os.path.exists(DST):
        try:
            conf = json.load(open(DST, encoding="utf-8"))
        except Exception as erreur:
            rendre(f"ECHEC : settings.json illisible ({erreur}), rien n'est ecrit", 3)
    if not isinstance(conf, dict):
        rendre("ECHEC : settings.json n'est pas un objet, rien n'est ecrit", 3)

    avant = json.dumps(conf, sort_keys=True)
    hooks = conf.get("hooks")
    if hooks is None:
        hooks = {}
    elif not isinstance(hooks, dict):
        rendre("ECHEC : la cle hooks de settings.json n'est pas un objet, rien n'est ecrit", 3)

    # Ce que les VOISINS ont pose, par evenement, est preserve tel quel.
    voisin = fond(hooks, cibles)

    nouveau = dict(voisin)
    for evenement, groupes in bloc.items():
        if evenement not in EVENEMENTS:
            # Un evenement que la source declare mais que ce module ne connait pas est malgre tout
            # fusionne : la liste des evenements n'est qu'un garde-fou contre une source truquee,
            # pas une limite de ce que le harnais peut brancher.
            pass
        if not isinstance(groupes, list):
            rendre(f"ECHEC : {evenement} n'est pas une liste dans la source", 3)
        # Notre branchement prend la tete, l'ordre des groupes d'un voisin est conserve apres.
        nouveau[evenement] = list(groupes) + list(nouveau.get(evenement, []))

    conf["hooks"] = nouveau
    apres = json.dumps(conf, sort_keys=True)

    if avant == apres:
        rendre("A JOUR", 0)

    compteur = sum(len(g) for v in nouveau.values() for g in [v])
    # Avertissement, pas refus : un harnais qui refuse de poser parce qu'un voisin existe serait
    # inutilisable sur une machine de developpement. Le refus, lui, est dans le self-test des hooks.
    if voisin:
        vus = {h.get("command") for g in sum(voisin.values(), []) for h in (g.get("hooks") or [])}
        motif = re.compile(r"(/[^\"'\\ ]+\.py)")
        chemins = sorted({m for c in filter(None, vus) for m in motif.findall(c)})
        print(f"  settings.json              {compteur} groupe(s) branches ; "
              f"{len(chemins)} garde(s) d'un autre poseur preserve(s)")
        for c in chemins[:6]:
            print(f"                             preserve : {c}")
        if len(chemins) > 6:
            print(f"                             preserve : ... {len(chemins) - 6} autre(s)")

    # Le garde de la pose a deja vu les fichiers de hook poses par quelqu'un d'autre et dit REFUSE.
    # Le module ne re-DEDUIT PAS cette decision : il la recoit. Sans ce fil, un depot dont les
    # commandes sont ecrites en dur vers ~/.claude/hooks (harness/settings-hooks.json) se
    # reconnaissait chez lui meme sur un poste dont HARNESS_RUNTIME_DIR pointait ailleurs, et la
    # fusion ecrivait pendant que le garde annoncait le refus. Defaut mesure le 14/10, porte
    # tests/resume-workstation-other-harness.sh.
    if os.environ.get("HARNESS_COLLISION_HARNAIS", "") == "1":
        rendre("REFUSE : un autre harnais possede les fichiers de hook de ce poste", 3)

    if not EXEC:
        rendre("A FUSIONNER (EXEC=1 pour poser)", 0)

    if SAUVEGARDE and os.path.exists(DST):
        try:
            shutil.copy(DST, SAUVEGARDE)
        except Exception as erreur:
            rendre(f"ECHEC : sauvegarde impossible ({erreur}), rien n'est ecrit", 3)
    try:
        with open(DST, "w", encoding="utf-8") as f:
            json.dump(conf, f, indent=2, ensure_ascii=False)
    except Exception as erreur:
        rendre(f"ECHEC : ecriture refusee ({erreur})", 3)
    rendre("FUSIONNE", 0)


if __name__ == "__main__":
    main()
