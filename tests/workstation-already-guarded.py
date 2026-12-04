#!/usr/bin/env python3
"""Pose sur un poste qui sert DEJA les gardes d'un autre harnais.

Le 2026-10-10, une passe du PRODUIT lancee sur une machine servie par l'INSTANCE a reecrit la cle
hooks de settings.json et debranche onze gardes, en rendant un succes. Ce script installe le geste :
il pose une garde voisine et une cle reglee par l'utilisateur dans le settings.json temporaire, puis
la porte verifie que notre passe les laisse en place et ne reecrit rien.

Il ne remplace pas la pose : il la complete. Lance par tests/idempotent-install.sh.
"""

import json
import os
import sys

if len(sys.argv) != 3:
    print("usage: workstation-already-guarded.py <settings.json> <hooks-voisin>", file=sys.stderr)
    sys.exit(2)

dst, dossier_voisin = sys.argv[1], sys.argv[2]
garde = os.path.join(dossier_voisin, "garde-du-voisin.py")

conf = {}
if os.path.exists(dst):
    try:
        conf = json.load(open(dst, encoding="utf-8"))
    except Exception:
        conf = {}
if not isinstance(conf, dict):
    conf = {}

hooks = conf.setdefault("hooks", {})
liste = hooks.setdefault("PreToolUse", [])
# La garde du voisin : meme outil que les notres, autre chemin de pose. C'est le cas qui ressemblait
# a une doublure et qui etait un autre harnais.
liste.insert(0, {"matcher": "Bash", "hooks": [{"type": "command", "command": "python3 " + garde}]})
# Une cle que l'utilisateur regle lui-meme : notre passe ne doit jamais y toucher.
conf["theme"] = "choisi-par-l-utilisateur"

json.dump(conf, open(dst, "w", encoding="utf-8"), indent=2, ensure_ascii=False)
print(garde)
