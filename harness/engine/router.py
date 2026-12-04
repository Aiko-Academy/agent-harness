#!/usr/bin/env python3
# router.py : resolveur de la politique d'aiguillage, dimension FOURNISSEUR (couche harnais).
#
# POURQUOI. La carte de JUGEMENT humain local-contre-frontiere vit dans la doc d'orchestration
# (docs/architecture/workspace-routing-orchestration.md) et le skill d'aiguillage du deploiement. Ce
# module ajoute la dimension EXECUTABLE : quand une tache part a la frontiere, QUEL slot (par capacite :
# qualite, multimodal, code-masse) pour quoi. Pour que ce choix ne se refasse pas de memoire a chaque
# fois, il est pose en CONTRAT lisible (engine-routing.json) et rendu executable ici : un signal de
# tache entre, une portee (local | frontiere | hors-routage) et un fournisseur sortent, avec le pourquoi.
#
# CE QU'ON NE DUPLIQUE PAS. La carte de jugement reste dans la doc et le skill. Ce resolveur lit le MEME
# ordre de regles depuis le JSON (la premiere qui tranche gagne), il ne reecrit pas la prose : une seule
# source par dimension. Le JSON est la source de la dimension fournisseur ; la doc, du jugement.
#
# GENERIQUE. Les fournisseurs frontiere sont des SLOTS par CAPACITE, pas des moteurs nommes : un
# deploiement branche son fournisseur reel (Azure OpenAI, Bedrock, un vLLM de test, autre) dans son
# overlay. Aucun secret : endpoints et types de route seulement, jamais une cle.
#
# Usage :
#   router.py table                 la table de routage lisible (temoin "table lisible")
#   router.py table --json          la meme en JSON
#   router.py aiguiller --signal <texte> [--workspace <nom>] [--json]
#                                       la portee + le fournisseur + le moteur resolus
#
# Chemin (couture) : HARNESS_ROUTAGE defaut <couche moteur>/engine-routing.json, sinon
# ~/.harness/engine-routing.json. Les workspaces "lourds" (noeud de calcul) : HARNESS_WORKSPACES_LOURDS,
# liste separee par des virgules.

import argparse
import json
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
REPO_DEFAUT = os.path.join(ICI, "engine-routing.json")
HOME_DEFAUT = os.path.join(os.path.expanduser("~"), ".harness", "engine-routing.json")


def chemin_contrat(explicite=None):
    for c in (explicite, os.environ.get("HARNESS_ROUTAGE"), REPO_DEFAUT, HOME_DEFAUT):
        if c and os.path.isfile(c):
            return c
    return None


def lire_contrat(explicite=None):
    c = chemin_contrat(explicite)
    if not c:
        sys.stderr.write("aiguillage: contrat engine-routing.json introuvable "
                         f"(ni {REPO_DEFAUT}, ni {HOME_DEFAUT}, ni HARNESS_ROUTAGE)\n")
        sys.exit(2)
    try:
        return json.load(open(c, encoding="utf-8")), c
    except (OSError, ValueError) as e:
        sys.stderr.write(f"aiguillage: contrat illisible ({c}: {e})\n")
        sys.exit(2)


def normaliser(texte):
    """Signal libre -> comparable : minuscules, espaces et underscores en tirets."""
    return (texte or "").strip().lower().replace("_", "-").replace(" ", "-")


def regle_pour(contrat, signal):
    """Premiere regle dont un mot-cle est un SEGMENT du signal (la premiere qui tranche gagne).

    Matching par segment de tiret (le signal et le mot-cle bornes par des tirets) : 'mas' ne matche
    pas 'masse', 'test' ne matche pas 'latest', et 'codable' seul n'est pas avale par la porte dure
    'gros-contexte-codable' (ni l'inverse). L'ordre des regles fait prime : les portes dures (capacite,
    outil, enjeu) sont avant la preference codable. Le joker '*' (derniere regle) attrape tout : le
    defaut n'est jamais 'rien', il est une regle.
    """
    s = f"-{normaliser(signal)}-"
    for r in contrat.get("regles", []):
        for mot in r.get("quand", []):
            if mot == "*":
                return r
            if f"-{mot}-" in s:
                return r
    return None


def workspaces_lourds():
    brut = os.environ.get("HARNESS_WORKSPACES_LOURDS", "")
    return {w.strip().lower() for w in brut.split(",") if w.strip()}


def moteur_local(contrat, machine, workspace):
    """Resout la machine locale (calcul-si-lourd-sinon-poste) en un moteur du bloc local."""
    loc = contrat.get("local", {})
    moteurs = loc.get("moteurs", {})
    if machine == "calcul-si-lourd-sinon-poste":
        nom = "calcul" if (workspace or "").lower() in workspaces_lourds() else "poste"
    elif machine in moteurs:
        nom = machine
    else:  # meme-machine, ou valeur inconnue : le defaut local
        nom = loc.get("defaut", "poste")
    return nom, moteurs.get(nom, {})


def resoudre(contrat, signal, workspace=None):
    r = regle_pour(contrat, signal)
    if r is None:
        return {"portee": "inconnu", "fournisseur": None, "moteur": None,
                "pour": "aucune regle ne tranche (contrat sans joker)", "signal": signal}
    portee = r.get("portee")
    out = {"signal": signal, "portee": portee, "pour": r.get("pour"),
           "fournisseur": None, "moteur": None, "endpoint": None, "modele": None}
    if portee == "local":
        nom, m = moteur_local(contrat, r.get("machine"), workspace)
        out["moteur"] = f"local-{nom}"
        out["endpoint"] = m.get("endpoint")
        out["modele"] = m.get("modele")
    elif portee == "frontiere":
        f = r.get("fournisseur") or contrat.get("frontiere", {}).get("defaut")
        fd = contrat.get("frontiere", {}).get("fournisseurs", {}).get(f, {})
        out["fournisseur"] = f
        out["moteur"] = f"frontiere-{f}" if f else "frontiere"
        out["endpoint"] = fd.get("route")
        out["modele"] = fd.get("tarif_ref")
    # hors-routage (signature, secret) : ni moteur ni fournisseur ; le pourquoi dit le runner remis a l'owner.
    return out


def cmd_table(a):
    contrat, chemin = lire_contrat(a.contrat)
    if a.json:
        print(json.dumps(contrat, ensure_ascii=False, indent=2))
        return 0
    print(f"Contrat d'aiguillage : {chemin}  (version {contrat.get('version')})")
    print("La carte de JUGEMENT local-contre-frontiere vit dans la doc d'orchestration ;")
    print("ce contrat en est l'extension EXECUTABLE, dimension fournisseur (slots par capacite).")
    print("")
    loc = contrat.get("local", {})
    print("Moteurs LOCAUX (reseau prive, zero quota frontiere) :")
    for nom, m in loc.get("moteurs", {}).items():
        d = " [defaut]" if nom == loc.get("defaut") else ""
        print(f"  local-{nom}{d:<10} {m.get('modele','?'):<22} {m.get('pour','')}")
    print("")
    fr = contrat.get("frontiere", {})
    print("Slots FRONTIERE par CAPACITE (facturee au jeton, quota menage) :")
    for nom, f in fr.get("fournisseurs", {}).items():
        d = " [defaut]" if nom == fr.get("defaut") else ""
        print(f"  frontiere-{nom}{d:<6} tarif={f.get('tarif_ref','?'):<18} {f.get('pour','')}")
    print("")
    print(f"{'signal (mot-cle)':<34}{'portee':<12}{'moteur resolu':<22}pour")
    for r in contrat.get("regles", []):
        mot = (r.get("quand") or ["?"])[0]
        res = resoudre(contrat, mot, a.workspace)
        print(f"{mot:<34}{res['portee']:<12}{str(res['moteur'] or '-'):<22}{(r.get('pour') or '')[:46]}")
    return 0


def cmd_aiguiller(a):
    contrat, _ = lire_contrat(a.contrat)
    res = resoudre(contrat, a.signal, a.workspace)
    if a.json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
        return 0
    print(f"signal      : {res['signal']}")
    print(f"portee      : {res['portee']}")
    print(f"moteur      : {res['moteur'] or '-'}")
    print(f"fournisseur : {res['fournisseur'] or '-'}")
    if res.get("endpoint"):
        print(f"endpoint    : {res['endpoint']}")
    if res.get("modele"):
        print(f"modele/ref  : {res['modele']}")
    print(f"pour        : {res['pour']}")
    return 0


def main():
    ap = argparse.ArgumentParser(description="Resolveur d'aiguillage du harnais, dimension fournisseur.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    t = sub.add_parser("table", help="imprimer la table de routage lisible")
    t.add_argument("--contrat", default=None)
    t.add_argument("--workspace", default=None)
    t.add_argument("--json", action="store_true")
    t.set_defaults(fn=cmd_table)

    g = sub.add_parser("aiguiller", help="resoudre un signal de tache en portee + fournisseur")
    g.add_argument("--signal", required=True, help="mot ou phrase decrivant la tache")
    g.add_argument("--workspace", default=None, help="workspace courant (lourd -> noeud de calcul)")
    g.add_argument("--contrat", default=None)
    g.add_argument("--json", action="store_true")
    g.set_defaults(fn=cmd_aiguiller)

    a = ap.parse_args()
    sys.exit(a.fn(a))


if __name__ == "__main__":
    main()
