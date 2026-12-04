#!/usr/bin/env python3
"""La forme d'un message de commit, et l'absence de tiret cadratin.

Deux regles apprises a leurs depens, qui se reconnaissent a la FORME du texte, donc qu'un hook
tient la ou une relecture echoue :

1. `git commit -m "..."` : bash EXECUTE les accents graves d'une chaine a guillemets doubles.
   Un message citant une reference entre accents graves part ampute de cette reference, sans
   erreur. Une regle qu'on relit ne remplace pas une forme qu'on tape.
2. Le tiret cadratin est une signature d'outil, et il se publie. Un commit fusionne ne se
   corrige pas sans reecrire une branche protegee : le seul moment ou ca coute zero est ici.
"""

import json
import re
import sys

# DELIBERE : ce caractere EST le motif recherche. Un nettoyage global des
# cadratins qui le remplacerait desarmerait silencieusement ce controle.
CADRATIN = "\u2014"

# CE QUE NOUS RECOPIONS N'EST PAS CE QUE NOUS ECRIVONS. Un miroir doit rester identique a son amont,
# octet pour octet, et un document d'entree appartient a celui qui l'a envoye : refuser leur cadratin
# ferait echouer une copie fidele, et c'est la quatrieme fois dans ce fichier que la regle utile est
# « distinguer la charge utile de son contexte ». Ces chemins sont donc hors du controle d'ecriture.
RECOPIE = (
    "/docs/reference/",            # documents d'entree, ecrits par des tiers
    "/harness/hooks/",             # ce fichier-ci PORTE le caractere : c'est son motif, pas une faute
    "/scripts/install-harness.sh",   # et les temoins qui l'eprouvent le portent comme charge d'essai
    # COUTURE CLIENT : ajoute ici les chemins des amonts recopies octet pour octet (un depot amont
    # jamais modifie, une copie gardee fidele a sa source) ; refuser leur cadratin casserait la copie.
)

# Entre `git` et `commit`, git accepte des options globales : `-C <chemin>`, `-c <cle>=<valeur>`,
# `--no-pager`, `--git-dir=<x>`, `-p`... Le motif n'admettait que `-C` jusqu'au 2026-09-15, et
# `git -c user.name=x commit -m "..."` passait sans etre vu (mesure sur un depot jetable).
COMMIT = re.compile(r"\bgit\s+(?:(?:-[Cc]\s+\S+|-{1,2}[A-Za-z][\w-]*(?:=\S+)?)\s+)*commit\b")
PR = re.compile(r"\bgh\s+pr\s+(create|edit)\b")
# `-m` seul, `--message`, ou un groupe d'options courtes qui porte m (`-am`, `-qm`, `-sm`) : dans
# `git commit`, un m court est toujours le message. Cherche dans le SEGMENT du commit seulement
# (voir segment_du_commit), pas dans toute la commande, ou un `grep -m 1` voisin serait pris.
MESSAGE_EN_LIGNE = re.compile(r"(?<!\S)(?:-[A-Za-z]*m|--message\b)")
HEREDOC = re.compile(r"<<-?\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1")


def sans_corps_de_heredoc(commande):
    """La commande MOINS les corps de heredoc : ce que le shell execute, sans ce qu'il publie. Un
    message de commit qui PARLE de `git commit -m` n'est pas un commit -m (nommer n'est pas viser,
    cinquieme fois dans ce fichier)."""
    reste = commande
    for h in reversed(list(HEREDOC_CORPS.finditer(commande))):
        reste = reste[:h.start(3)] + reste[h.end(3):]
    return reste


def segments_de_commit(commande_hors_corps):
    """Le texte de chaque `git ... commit` jusqu'a la fin de son segment de shell : le prochain
    heredoc, `&&`, `||`, `;`, `|` ou saut de ligne. Les options du commit sont la, le corps du
    message et les commandes voisines n'y sont pas."""
    for trouve in COMMIT.finditer(commande_hors_corps):
        yield re.split(r"<<|&&|\|\||;|\||\n", commande_hors_corps[trouve.end():], 1)[0]


def rendre(charge):
    sys.stdout.write(json.dumps(charge))
    sys.exit(0)


def refuser(motif):
    rendre({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                   "permissionDecision": "deny",
                                   "permissionDecisionReason": motif}})


HEREDOC_CORPS = re.compile(
    r"<<-?\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1[^\n]*\n(.*?)^\2\s*$", re.S | re.M)


def textes_publies(commande):
    """Les textes qui seront REELLEMENT publies : le corps du heredoc rattache a chaque commit ou
    `gh pr`, c'est-a-dire celui dont l'ouverture est sur la MEME LIGNE que le verbe.

    La version precedente prenait le PREMIER heredoc de la commande. Le 2026-09-12, une commande
    portait un `python3 - <<'PY'` (dont le corps nommait un cadratin comme motif a remplacer) puis
    un commit `-F - <<'MSG'` parfaitement propre : le controle a lu le corps python et refuse le
    commit. Quatrieme faute de la famille « nommer n'est pas viser » : le texte a juger est celui
    qui part, pas le premier qui passe.

    Sans heredoc rattache, on juge la commande entiere, MOINS les corps des heredocs qui ne sont pas
    les siens : c'est le repli prudent pour un `-F fichier`, sans confondre un programme et un
    message.
    """
    heredocs = list(HEREDOC_CORPS.finditer(commande))
    publies = []
    for verbe in list(COMMIT.finditer(commande)) + list(PR.finditer(commande)):
        fin_de_ligne = commande.find("\n", verbe.start())
        if fin_de_ligne < 0:
            fin_de_ligne = len(commande)
        rattache = next((h for h in heredocs if verbe.start() < h.start() < fin_de_ligne), None)
        if rattache:
            publies.append(rattache.group(3))
    if publies:
        return publies
    reste = commande
    for h in reversed(heredocs):
        reste = reste[:h.start(3)] + reste[h.end(3):]
    return [reste]


def main():
    try:
        recu = json.load(sys.stdin)
    except Exception as erreur:
        rendre({"systemMessage": "hook commit-format : entree illisible (%s)" % erreur})

    outil = recu.get("tool_name")
    entree = recu.get("tool_input") or {}

    # L'ECRITURE D'UN FICHIER, depuis le 2026-09-16. Ce hook ne voyait que les commandes Bash, donc
    # un cadratin pose par l'outil Write, ou ecrit par un script au moment ou il tourne, passait sans
    # etre vu. C'est par la que cinq sont entres dans un traceur de deploiement le 16 septembre, dont
    # un dans une chaine de caracteres que le runner RECOPIE dans chaque traceur qu'il produit.
    # On n'inspecte que la charge NEUVE : le contenu d'un Write, le new_string d'un Edit. Jamais
    # old_string, sinon retirer un cadratin deviendrait impossible, et c'est le geste voulu.
    if outil in ("Write", "Edit", "NotebookEdit"):
        chemin = entree.get("file_path") or entree.get("notebook_path") or ""
        if any(marque in chemin for marque in RECOPIE):
            return
        neuf = entree.get("content") or entree.get("new_string") or entree.get("new_source") or ""
        if CADRATIN in neuf:
            refuser(
                "Tiret cadratin dans ce qui va etre ecrit dans %s. Le caractere est une signature "
                "d'outil, et un fichier se publie : un traceur, un document, un commentaire de "
                "runner sont lus par des tiers et des regulateurs. Le remplacer par la ponctuation "
                "que la phrase demande vraiment : virgule, deux-points, point-virgule, point ou "
                "parentheses. Les copies d'amont et les documents d'entree en sont dispenses." % (chemin or "ce fichier"))
        return

    if outil != "Bash":
        return
    commande = entree.get("command") or ""

    # Les verbes se cherchent dans ce que le shell EXECUTE ; les corps de heredoc sont ce qu'il
    # publie, et textes_publies() les juge a part.
    hors_corps = sans_corps_de_heredoc(commande)
    est_commit = bool(COMMIT.search(hors_corps))
    est_pr = bool(PR.search(hors_corps))
    if not (est_commit or est_pr):
        return

    # On cherche le cadratin dans le CORPS DU MESSAGE, pas dans la ligne de commande. Verifier la
    # ligne entiere confond nommer et ecrire : un `grep -c "<cadratin>" fichier` place dans la
    # meme commande qu'un commit ferait refuser un message parfaitement propre. Faute commise le
    # 2026-09-09, et c'est la TROISIEME de cette famille dans la meme journee, apres le hook des
    # depots proteges et celui de l'ordre de poussee. Le motif est toujours le meme : un controle
    # qui ne distingue pas la charge utile de son contexte.
    if any(CADRATIN in texte for texte in textes_publies(commande)):
        refuser(
            "Tiret cadratin dans un texte publie. Un message de commit ou un corps de PR est lu "
            "par des tiers et des regulateurs, et le cadratin est une signature d'outil. Le "
            "remplacer par la ponctuation que la phrase demande vraiment : virgule, deux-points, "
            "point-virgule, point ou parentheses.")

    if not est_commit:
        return

    if any(MESSAGE_EN_LIGNE.search(segment) for segment in segments_de_commit(hors_corps)):
        refuser(
            "git commit -m est refuse. Dans une chaine a guillemets doubles, bash EXECUTE les "
            "accents graves : un message citant une reference entre accents graves part ampute de "
            "cette reference, sans la moindre erreur. Forme imposee :\n"
            "  git commit -q -F - <<'MSG'\n  <titre>\n\n  <corps>\n  MSG\n"
            "Le delimiteur entre apostrophes n'interprete ni accent grave, ni $, ni !.")

    for guillemet, nom in HEREDOC.findall(hors_corps):
        if not guillemet:
            refuser(
                "Heredoc a delimiteur nu (<<%s). Sans apostrophes, bash interprete quand meme "
                "les accents graves et les $ du corps, donc le message peut partir ampute. "
                "Ecrire <<'%s' ... %s." % (nom, nom, nom))


if __name__ == "__main__":
    main()
