#!/usr/bin/env python3
# provenance-guard.py : refuse qu'un nom de moteur ou un paquet d'amont moteur entre dans l'OFFRE
# NOMINALE du produit.
#
# Decision de provenance : en forward-deploy, l'offre nominale pointe le moteur que le client autorise
# par son endpoint OpenAI-compatible (contrat ENGINE_*) ; aucun paquet de l'amont du moteur n'est livre,
# et l'IDENTITE du produit ne nomme aucun moteur. Une revue de securite d'une institution reglementee
# lit la provenance : un paquet d'amont ou un nom de moteur dans l'identite la trahit. Ce garde est un CONTROLE
# DE SURETE PRODUIT, pas du menage ; il tourne en CI et avant tout push, en PLUS de leak-guard.py
# (qui, lui, vise la confidentialite du parc).
#
# Ce que c'est qu'une FUITE DE PROVENANCE :
#   - un paquet de l'amont du moteur embarque ou invoque (scope npm connu), p.ex. "@deepseek-ai/..." ;
#   - un pull non epingle d'un paquet amont au lancement ("npx -y @...") : l'offre nominale n'embarque
#     pas de moteur, et un appliance fige la version (jamais un pull a chaud) ;
#   - le NOM d'un moteur ou de son binaire dans l'identite ("deepseek", binaire "dsh").
#
# Exclusions : ce garde, leak-guard.py et le SBOM NOMMENT les termes interdits pour les controler ;
# ils s'excluent, comme un antivirus ne se met pas en quarantaine. Les dossiers de build/caches aussi.
#
# Sortie : chaque occurrence en fichier:ligne, puis un verdict. Code 1 si une trace reste, 0 si propre.
# Usage : python3 scripts/ci/provenance-guard.py [racine]   (racine par defaut : la racine du depot)

import os
import re
import sys

RACINE = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else
                         os.path.join(os.path.dirname(__file__), "..", ".."))

IGNORER_DIRS = {".git", "node_modules", "__pycache__", "dist", ".vscode-test", ".github_cache"}
# Les fichiers qui NOMMENT la provenance interdite pour la controler ou la documenter (comme un
# antivirus ne se met pas en quarantaine) : les gardes, le SBOM, et les temoins qui FABRIQUENT un nom
# de moteur pour prouver qu'il ne passe pas (noms neutres, renommage de l'appliance).
IGNORER_FICHIERS = {"provenance-guard.py", "leak-guard.py",
                    "SBOM-provenance.md", "SBOM-provenance.en.md",
                    "preflight-neutral-names.sh", "appliance-neutral-identity.sh",
                    "vscode-webview.sh", "webview-html.test.js"}
IGNORER_SUFFIXES = (".pyc", ".png", ".jpg", ".jpeg", ".gif", ".pdf", ".zip", ".pptx",
                    ".docx", ".xlsx", ".mp4", ".ico", ".woff", ".woff2", ".ttf", ".vsix")

# Scopes npm d'amonts de moteur connus : leur presence = un paquet d'amont embarque ou invoque (y
# compris un pull non epingle "npx -y @deepseek-ai/...", que ce motif couvre deja). Un `npx` d'un
# OUTIL generique (un CLI de diagramme, par exemple) n'est pas une provenance de moteur : on ne le vise
# pas, pour qu'un temoin qui se trompe de cible ne couvre pas la panne qui existe.
RE_PAQUET_AMONT = re.compile(r"@deepseek-ai\b", re.IGNORECASE)
# Nom d'un moteur ou de son binaire dans le livrable (sensible a la casse pour le binaire court 'dsh').
RE_NOM_MOTEUR = re.compile(r"deepseek", re.IGNORECASE)
RE_BINAIRE = re.compile(r"\bdsh\b")

MOTIFS = [
    (RE_PAQUET_AMONT, "paquet d'amont moteur (scope npm)"),
    (RE_NOM_MOTEUR, "nom de moteur dans le livrable"),
    (RE_BINAIRE, "binaire d'un moteur (dsh) dans le livrable"),
]


def fichiers_texte(racine):
    for d, sous, fics in os.walk(racine):
        sous[:] = [s for s in sous if s not in IGNORER_DIRS]
        for f in fics:
            if f in IGNORER_FICHIERS or f.lower().endswith(IGNORER_SUFFIXES):
                continue
            yield os.path.join(d, f)


def scanner(chemin):
    hits = []
    try:
        with open(chemin, "r", encoding="utf-8", errors="strict") as fh:
            lignes = fh.readlines()
    except (UnicodeDecodeError, OSError):
        return hits
    for n, ligne in enumerate(lignes, 1):
        for regex, etiquette in MOTIFS:
            for m in regex.finditer(ligne):
                frag = ligne.strip()
                if len(frag) > 100:
                    frag = frag[:97] + "..."
                hits.append((n, m.group(0), etiquette, frag))
    return hits


def main():
    total = 0
    touches = 0
    for chemin in sorted(fichiers_texte(RACINE)):
        hits = scanner(chemin)
        if not hits:
            continue
        touches += 1
        rel = os.path.relpath(chemin, RACINE)
        for n, trouve, etiquette, frag in hits:
            total += 1
            print(f"{rel}:{n}: [{etiquette}] {trouve!r}  |  {frag}")
    print()
    if total:
        print(f"GARDE PROVENANCE : ROUGE. {total} occurrence(s) dans {touches} fichier(s). "
              f"L'offre nominale ne doit embarquer aucun paquet d'amont ni nommer un moteur : neutraliser.")
        return 1
    print("GARDE PROVENANCE : VERT. Aucun paquet d'amont ni nom de moteur dans l'offre nominale.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
