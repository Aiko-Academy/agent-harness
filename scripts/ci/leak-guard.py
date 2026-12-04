#!/usr/bin/env python3
# leak-guard.py : refuse qu'une trace du parc confidentiel entre dans le produit academy.
#
# Le produit est expedie a des tiers. Une fuite (nom de partenaire, identifiant de chaine, adresse de
# contrat, compte de test, nom du proprietaire, machine du parc) tue la credibilite souveraine. Ce
# garde est un CONTROLE DE SURETE PRODUIT, pas du menage : il tourne en CI et avant tout push.
#
# Methode (couche 0) : mesurer, ne pas croire une etiquette. On distingue les termes DISTINCTIFS
# (cherches tels quels, insensibles a la casse) des termes AMBIGUS qui entrent en collision avec des
# mots francais ou anglais courants (un sigle qui est aussi un mot) : ceux-la se cherchent en SENSIBLE
# a la casse et en limite de mot, sinon le garde sonne faux et on apprend a l'ignorer (un temoin qui se
# trompe de cible couvre la panne qui existe).
#
# Les termes du PARC ne vivent pas dans l'amont : publier leur liste serait la fuite que ce garde
# refuse. Ils vivent dans un fichier HORS du depot (couture), nomme par HARNESS_LEAK_TERMS (defaut :
# ~/.harness/leak-terms.txt ; en CI, ecrit depuis un secret du depot), une entree par ligne :
#   terme          terme DISTINCTIF, cherche tel quel, insensible a la casse
#   cs:<regex>     terme AMBIGU, regex sensible a la casse (poser soi-meme les limites \b)
#   re:<regex>     motif structurel du parc (identifiant, plage d'adresses), sensible a la casse
#   # ...          commentaire ; une ligne vide est ignoree
# Sans ce fichier, seuls les motifs structurels GENERIQUES ci-dessous tournent, et le verdict le dit.
# HARNESS_LEAK_TERMS_REQUIRED=1 rend le fichier obligatoire (code 2 s'il manque).
#
# Sortie : chaque occurrence en fichier:ligne, puis un verdict. Code 1 si une fuite reste, 0 si propre,
# 2 si la configuration est invalide (fichier requis absent, regex illisible).
# Usage : python3 scripts/ci/leak-guard.py [racine]   (racine par defaut : la racine du depot)

import os
import re
import sys

RACINE = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else
                         os.path.join(os.path.dirname(__file__), "..", ".."))
FICHIER_TERMES = os.path.expanduser(os.environ.get("HARNESS_LEAK_TERMS", "~/.harness/leak-terms.txt"))
TERMES_REQUIS = os.environ.get("HARNESS_LEAK_TERMS_REQUIRED", "") == "1"

# Dossiers et fichiers que le garde ne lit pas (bruit, binaires, lui-meme).
IGNORER_DIRS = {".git", "node_modules", "__pycache__", ".github_cache"}
IGNORER_FICHIERS = {"leak-guard.py",          # le garde cite les motifs : il s'exclut
                    ".git"}                         # dans un worktree, .git est un FICHIER (gitdir local)
IGNORER_SUFFIXES = (".pyc", ".png", ".jpg", ".jpeg", ".gif", ".pdf", ".zip", ".pptx",
                    ".docx", ".xlsx", ".mp4", ".ico", ".woff", ".woff2", ".ttf")

# Motifs structurels GENERIQUES : identifiants qui ne sont jamais generiques, quel que soit le parc.
STRUCTURELS = [
    (re.compile(r"0x[0-9a-fA-F]{40}\b"), "adresse de contrat/EOA"),
    (re.compile(r"\bsk-[A-Za-z0-9_-]{8,}"), "cle d'API (sk-)"),
    (re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"), "cle privee PEM"),
    (re.compile(r"\bBearer [A-Za-z0-9._-]{16,}"), "jeton bearer"),
    (re.compile(r"\bghp_[A-Za-z0-9]{20,}"), "token GitHub"),
    (re.compile(r"\b100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}\b"), "IP tailnet CGNAT"),
    (re.compile(r"\.ts\.net\b"), "hote tailnet"),
    (re.compile(r"PRIVATE_KEY\s*="), "affectation de cle privee"),
]


def charger_termes(chemin):
    """Motifs du parc lus hors du depot : liste de (regex, etiquette), ou None si le fichier manque."""
    if not os.path.isfile(chemin):
        return None
    distinctifs, motifs = [], []
    with open(chemin, encoding="utf-8") as fh:
        for n, brut in enumerate(fh, 1):
            ligne = brut.strip()
            if not ligne or ligne.startswith("#"):
                continue
            try:
                if ligne.startswith("cs:"):
                    motifs.append((re.compile(ligne[3:]), "terme parc (casse)"))
                elif ligne.startswith("re:"):
                    motifs.append((re.compile(ligne[3:]), "motif du parc"))
                else:
                    distinctifs.append(ligne)
            except re.error as e:
                print(f"GARDE ANTI-FUITE : configuration invalide, {chemin}:{n} : regex illisible ({e}).")
                sys.exit(2)
    if distinctifs:
        motifs.insert(0, (re.compile("|".join(re.escape(t) for t in distinctifs), re.IGNORECASE), "terme parc"))
    return motifs


def fichiers_texte(racine, exclus):
    for d, sous, fics in os.walk(racine):
        sous[:] = [s for s in sous if s not in IGNORER_DIRS]
        for f in fics:
            if f in IGNORER_FICHIERS or f.lower().endswith(IGNORER_SUFFIXES):
                continue
            chemin = os.path.join(d, f)
            if os.path.realpath(chemin) in exclus:   # le fichier des termes, s'il est sous la racine
                continue
            yield chemin


def scanner(chemin, motifs):
    hits = []
    try:
        with open(chemin, "r", encoding="utf-8", errors="strict") as fh:
            lignes = fh.readlines()
    except (UnicodeDecodeError, OSError):
        return hits  # binaire ou illisible : rien a lire
    for n, ligne in enumerate(lignes, 1):
        for regex, etiquette in motifs:
            for m in regex.finditer(ligne):
                frag = ligne.strip()
                if len(frag) > 100:
                    frag = frag[:97] + "..."
                hits.append((n, m.group(0), etiquette, frag))
    return hits


def main():
    termes = charger_termes(FICHIER_TERMES)
    if termes is None and TERMES_REQUIS:
        print(f"GARDE ANTI-FUITE : configuration invalide, fichier des termes du parc absent ({FICHIER_TERMES}).")
        return 2
    motifs = (termes or []) + STRUCTURELS
    if termes is None:
        perimetre = (f"motifs generiques seulement (aucun fichier des termes du parc : {FICHIER_TERMES}, "
                     f"voir HARNESS_LEAK_TERMS)")
    else:
        perimetre = f"motifs generiques et {len(termes)} motif(s) du parc"
    total = 0
    touches = 0
    for chemin in sorted(fichiers_texte(RACINE, {os.path.realpath(FICHIER_TERMES)})):
        hits = scanner(chemin, motifs)
        if not hits:
            continue
        touches += 1
        rel = os.path.relpath(chemin, RACINE)
        for n, trouve, etiquette, frag in hits:
            total += 1
            print(f"{rel}:{n}: [{etiquette}] {trouve!r}  |  {frag}")
    print()
    print(f"Perimetre : {perimetre}.")
    if total:
        print(f"GARDE ANTI-FUITE : ROUGE. {total} occurrence(s) dans {touches} fichier(s). "
              f"Le produit ne doit porter aucune trace du parc : neutraliser avant tout push.")
        return 1
    print("GARDE ANTI-FUITE : VERT. Aucune trace du parc dans le produit.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
