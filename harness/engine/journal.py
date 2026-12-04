#!/usr/bin/env python3
# journal.py : journal de routage et sonde ROI (couche harnais, sonde measure-cost-per-task).
#
# POURQUOI. Le harnais sert des taches par plusieurs PLANS : local (un modele souverain sur un poste ou
# un noeud de calcul du reseau prive) quasi nul en argent, et frontiere (un moteur cloud) facture au
# jeton. Pour VOIR la baisse de l'abonnement frontiere et vendre un cout par tache REUSSIE mesure (et
# non estime), il faut un journal : une ligne par tache servie, quel plan l'a servie, combien de jetons,
# reussie ou non. C'est la competence qui separe un ingenieur deploye d'un consultant (skill
# measure-cost-per-task).
#
# CE QU'ON NE FAIT PAS. Le runtime d'agent est une commodite derriere le contrat d'adaptateur : on ne
# l'edite pas. Le point de capture est le LANCEUR qui est a nous (preflight.sh), jamais les internes du
# runtime. Les jetons ne sont pas devines : un runtime tient un compteur par session (couture
# HARNESS_PROJCACHE : un JSON par session avec les totaux de jetons). On LIT ce compteur apres la tache.
#
# AUCUN SECRET, AUCUN CONTENU. Le journal ne porte que des COMPTES et des libelles (workspace, plan,
# modele) plus l'identifiant de session (un UUID). Jamais le prompt, jamais le titre de session (un
# runtime le derive du prompt : sur un workspace sensible il porterait de la donnee reglementee).
#
# ZERO SILENCIEUX. Un compteur a zero et une capture ratee se ressemblent. Chaque entree porte un champ
# `capture` : "ok", "usage-nul" (session trouvee, compteur a 0) ou "aucune-session" (rien trouve apres
# la tache). Une tache ECHOUEE s'inscrit aussi (issue="echouee") : sinon le diviseur des reussites ment
# et le cout par tache parait plus bas qu'il n'est.
#
# Usage :
#   journal.py record --overlay <o.yml> --since <epoch_s> --rc <n> --cwd <dir>
#                     [--machine <label>] [--flux <nom>] [--journal <path>]
#   journal.py cout   [--journal <path>] [--tarifs <path>] [--since-iso <AAAA-MM-JJ>]
#                     [--flux <nom>] [--taux-horaire <eur>] [--minutes-par-tache <n>] [--json]
#
# Chemins (coutures, surchargeables par l'environnement) :
#   HARNESS_JOURNAL   defaut ~/.harness/journal/routage.jsonl   (par machine, hors git, AUCUN secret)
#   HARNESS_TARIFS    defaut ~/.harness/pricing.json             (sinon les tarifs embarques ci-dessous)
#   HARNESS_PROJCACHE defaut ~/.harness/sessions                (store de session du runtime, couture)

import argparse
import datetime as dt
import glob
import json
import os
import re
import sys

HOME = os.path.expanduser("~")
DEF_JOURNAL = os.environ.get("HARNESS_JOURNAL", os.path.join(HOME, ".harness", "journal", "routage.jsonl"))
DEF_TARIFS = os.environ.get("HARNESS_TARIFS", os.path.join(HOME, ".harness", "pricing.json"))
DEF_PROJCACHE = os.environ.get("HARNESS_PROJCACHE", os.path.join(HOME, ".harness", "sessions"))

# Familles de modeles SERVIS EN LOCAL (modeles ouverts). Le plan se lit du MODELE de l'overlay, jamais
# de ENGINE_BASE_URL qui est global : un modele hors de cette liste est une tache de frontiere. Couture :
# un nouveau modele local s'ajoute ici (c'est le seul endroit).
LOCAL_FAMILLES = re.compile(
    r"^(qwen|qwq|llama|codellama|mistral|mixtral|gemma|phi|"
    r"starcoder|granite|nomic|smollm|tinyllama|llava|minicpm|yi|command-r|dolphin|codegemma)",
    re.I,
)

# Tarifs embarques : repli si HARNESS_TARIFS est absent. GENERIQUE : slots frontiere par CAPACITE.
# Estimations publiques, editables, NON secretes. frontiere.reference = le slot qu'on aurait paye a la
# frontiere (lentille 'baisse de l'abonnement frontiere').
TARIFS_DEFAUT = {
    "version": "2026-10-08 (embarque, gabarit)",
    "frontiere": {
        "reference": "frontiere-qualite",
        "modeles": {
            "frontiere-qualite": {"entree_par_mtok": 3.0, "cache_lu_par_mtok": 0.30, "sortie_par_mtok": 15.0},
            "frontiere-multimodal": {"entree_par_mtok": 0.10, "cache_lu_par_mtok": 0.025, "sortie_par_mtok": 0.40},
            "frontiere-code-masse": {"entree_par_mtok": 0.27, "cache_lu_par_mtok": 0.07, "sortie_par_mtok": 1.10},
        },
    },
    # Le cout local n'est JAMAIS zero (couche 0) : amortissement machine + energie, par tache.
    "local": {"outillage_par_tache_eur": 0.01, "note": "amortissement + energie ; jamais zero"},
}


def iso_utc(ts=None):
    d = dt.datetime.now(dt.timezone.utc) if ts is None else dt.datetime.fromtimestamp(ts, dt.timezone.utc)
    return d.strftime("%Y-%m-%dT%H:%M:%SZ")


def lire_tarifs(path):
    if path and os.path.isfile(path):
        try:
            return json.load(open(path, encoding="utf-8"))
        except (OSError, ValueError) as e:
            sys.stderr.write(f"journal: tarifs illisibles ({path}: {e}), repli embarque\n")
    return TARIFS_DEFAUT


def lire_overlay(path):
    """Provider et modele du bloc `agent-default-model` de l'overlay. (None, None) si absent.

    L'overlay peut porter des tags ailleurs ; on ne parse donc PAS tout le fichier, on lit le seul bloc
    qui nous interesse (ses scalaires sont simples). Le bloc finit a la prochaine entree de liste.
    """
    provider = modele = None
    try:
        lignes = open(path, encoding="utf-8").read().splitlines()
    except OSError:
        return None, None
    dans = False
    for ln in lignes:
        s = ln.strip()
        if s.startswith("- id:") and "agent-default-model" in s:
            dans = True
            continue
        if dans:
            if s.startswith("- "):  # entree de liste suivante -> fin du bloc
                break
            m = re.match(r"provider:\s*(.+)$", s)
            if m:
                provider = m.group(1).strip().strip("\"'")
            m = re.match(r"model:\s*(.+)$", s)
            if m:
                modele = m.group(1).strip().strip("\"'")
    return provider, modele


def nom_workspace(overlay):
    base = os.path.basename(overlay)
    ws = re.sub(r"\.cordis\.yml$|\.yml$", "", base)
    if ws in ("cordis", ""):  # overlay pose DANS un volume (ex. sensible) : prendre le dossier
        ws = os.path.basename(os.path.dirname(overlay)) or "inconnu"
    return ws.lower()


def classifier(provider, modele, machine):
    """Plan depuis (provider, modele) de l'overlay et la machine. Le MODELE decide local/frontiere.

    La machine est un LIBELLE libre (le role de l'hote du deploiement) : aucune liste en dur, pour
    rester generique. Defaut 'local'.
    """
    mach = (machine or "local").lower() or "local"
    if modele is None:
        return "inconnu"
    if LOCAL_FAMILLES.match(modele.lower()):
        return f"local-{mach}"
    return "frontiere"


def sommer_sessions(projcache, since_s, cwd):
    """Somme tokenUsage.totals des sessions du runtime creees apres `since_s` dans `cwd`.

    Store du runtime (couture HARNESS_PROJCACHE) : un JSON par session nomme session-<id>.json, avec
    record.identity.{createdAt,cwd} et record.rows.tokenUsage.val.totals.{uncachedInputTokens,
    outputTokens,cacheReadTokens,cacheWriteTokens}. Rend (totaux, [ids], n_examine). n_examine permet
    de distinguer 'rien a compter' d'une lecture en panne : un garde compte ce qu'il a examine, il ne
    lit pas un vide comme un vert.
    """
    tot = {"uncachedInputTokens": 0, "outputTokens": 0, "cacheReadTokens": 0, "cacheWriteTokens": 0}
    ids, n = [], 0
    for f in glob.glob(os.path.join(projcache, "session-*.json")):
        try:
            d = json.load(open(f, encoding="utf-8"))
        except (OSError, ValueError):
            continue
        n += 1
        rec = d.get("record", {})
        ident = rec.get("identity", {})
        if ident.get("createdAt", 0) / 1000.0 < since_s:
            continue
        if cwd and ident.get("cwd") != cwd:
            continue
        tu = rec.get("rows", {}).get("tokenUsage", {}).get("val", {})
        t = tu.get("totals", {}) if isinstance(tu, dict) else {}
        for k in tot:
            try:
                tot[k] += int(t.get(k, 0) or 0)
            except (TypeError, ValueError):
                pass
        ids.append(os.path.basename(f)[:-5].replace("session-", ""))
    return tot, ids, n


def cmd_record(a):
    provider, modele = lire_overlay(a.overlay)
    plan = classifier(provider, modele, a.machine)
    tot, ids, _ = sommer_sessions(a.projcache, a.since, a.cwd)
    somme = sum(tot.values())
    capture = "ok" if (ids and somme) else ("usage-nul" if ids else "aucune-session")
    now = int(dt.datetime.now(dt.timezone.utc).timestamp())
    entree = {
        "ts": iso_utc(),
        "machine": (a.machine or "inconnu").lower(),
        "workspace": nom_workspace(a.overlay),
        "flux": a.flux or nom_workspace(a.overlay),
        "plan": plan,
        "provider": provider,
        "modele": modele,
        "tache": (ids[0][:12] if ids else "sans-session"),
        "sessions": ids,
        "jetons_entree": tot["uncachedInputTokens"],
        "jetons_cache_lus": tot["cacheReadTokens"],
        "jetons_cache_ecrits": tot["cacheWriteTokens"],
        "jetons_sortie": tot["outputTokens"],
        "issue": "reussie" if a.rc == 0 else "echouee",
        "capture": capture,
        "secondes": max(0, now - a.since),
    }
    os.makedirs(os.path.dirname(a.journal), exist_ok=True)
    with open(a.journal, "a", encoding="utf-8") as fh:
        fh.write(json.dumps(entree, ensure_ascii=False) + "\n")
    sys.stderr.write(
        f"journal: {entree['plan']} {entree['issue']} "
        f"in={entree['jetons_entree']}+{entree['jetons_cache_lus']}c out={entree['jetons_sortie']} "
        f"capture={capture} -> {a.journal}\n"
    )
    return 0


def _tarif_modele(tarifs, modele):
    """Tarif frontiere par PREFIXE de slot (frontiere-qualite-xyz -> frontiere-qualite)."""
    table = tarifs.get("frontiere", {}).get("modeles", {})
    m = (modele or "").lower()
    for nom, t in table.items():
        if m.startswith(nom.lower()):
            return t
    return None


def _cout_frontiere(t, e):
    if not t:
        return 0.0
    return (
        e["jetons_entree"] * t.get("entree_par_mtok", 0)
        + e["jetons_cache_lus"] * t.get("cache_lu_par_mtok", t.get("entree_par_mtok", 0))
        + e["jetons_sortie"] * t.get("sortie_par_mtok", 0)
    ) / 1_000_000.0


def famille_frontiere(modele, provider):
    """Famille d'un moteur frontiere, GENERIQUE : du MODELE d'abord (il porte le slot de capacite, ex.
    'frontiere-qualite-v1' -> 'qualite'), sinon le premier segment du provider. Aucune liste de
    vendeurs en dur : le slot ou le fournisseur configure par le deploiement fait foi."""
    for champ in (modele, provider):
        c = (champ or "").strip().lower()
        if not c:
            continue
        seg = re.split(r"[-/:\s]", c, 1)[0]
        if c.startswith("frontiere-"):
            # 'frontiere-qualite' -> 'qualite' (le slot de capacite)
            seg = c.split("frontiere-", 1)[1].split("-", 1)[0] or seg
        if seg:
            return seg
    return None


def moteur_de(e):
    """Moteur d'une tache pour la somme par MOTEUR (fournisseur-aware).

    Local : le plan porte deja la machine (local-<label>). Frontiere : on distingue le slot/fournisseur
    (frontiere-<famille>), sinon 'frontiere' nu si rien ne le dit.
    """
    plan = e.get("plan", "inconnu")
    if plan.startswith("local"):
        return plan
    if plan == "frontiere":
        fam = famille_frontiere(e.get("modele"), e.get("provider"))
        return f"frontiere-{fam}" if fam else "frontiere"
    return plan  # inconnu, hors-routage, etc.


def cout_tache(tarifs, e, outillage, ref_tarif):
    """Cout modele d'UNE tache (EUR) et son equivalent frontiere si elle a tourne en local.

    Rend (cout_modele, equivalent_frontiere_local). Pour une tache locale, le cout modele est
    l'outillage (jamais zero, couche 0) et l'equivalent frontiere est ce qu'elle aurait coute au slot
    de reference. Pour une tache frontiere, le cout modele est le tarif de son propre slot et
    l'equivalent est nul (elle EST a la frontiere).
    """
    if e.get("plan", "").startswith("local"):
        return outillage, _cout_frontiere(ref_tarif, e)
    return _cout_frontiere(_tarif_modele(tarifs, e.get("modele")), e), 0.0


def cmd_cout(a):
    tarifs = lire_tarifs(a.tarifs)
    if not os.path.isfile(a.journal):
        sys.stderr.write(f"journal: journal absent ({a.journal}). Aucune tache servie encore.\n")
        return 2
    entrees = []
    for ln in open(a.journal, encoding="utf-8"):
        ln = ln.strip()
        if not ln:
            continue
        try:
            e = json.loads(ln)
        except ValueError:
            continue
        if a.since_iso and e.get("ts", "") < a.since_iso:
            continue
        if a.flux and e.get("flux") != a.flux:
            continue
        entrees.append(e)

    ref_nom = tarifs.get("frontiere", {}).get("reference", "frontiere-qualite")
    ref_tarif = tarifs.get("frontiere", {}).get("modeles", {}).get(ref_nom)
    outillage = tarifs.get("local", {}).get("outillage_par_tache_eur", 0.01)

    def neuf():
        return {"n": 0, "reussies": 0, "echouees": 0, "entree": 0, "cache": 0, "sortie": 0, "cout": 0.0}

    par_plan = {}
    par_moteur = {}          # somme fournisseur-aware (frontiere-<famille>, local-<machine>)
    par_tache = []           # une ligne de cout par tache (moteur, jetons, cout, issue)
    equiv_frontiere_local = 0.0  # ce que le volume LOCAL aurait coute a la frontiere (baisse d'abonnement)
    cout_modele_total = 0.0
    reussies_total = 0
    for e in entrees:
        mot = moteur_de(e)
        c, equiv = cout_tache(tarifs, e, outillage, ref_tarif)
        equiv_frontiere_local += equiv
        for cle, bloc in ((e.get("plan", "inconnu"), par_plan), (mot, par_moteur)):
            p = bloc.setdefault(cle, neuf())
            p["n"] += 1
            p["reussies" if e.get("issue") == "reussie" else "echouees"] += 1
            p["entree"] += e.get("jetons_entree", 0)
            p["cache"] += e.get("jetons_cache_lus", 0)
            p["sortie"] += e.get("jetons_sortie", 0)
            p["cout"] += c
        cout_modele_total += c
        if e.get("issue") == "reussie":
            reussies_total += 1
        par_tache.append({
            "ts": e.get("ts"), "moteur": mot, "workspace": e.get("workspace"),
            "flux": e.get("flux"), "modele": e.get("modele"),
            "jetons_entree": e.get("jetons_entree", 0), "jetons_cache_lus": e.get("jetons_cache_lus", 0),
            "jetons_sortie": e.get("jetons_sortie", 0), "issue": e.get("issue"),
            "capture": e.get("capture"), "cout_eur": round(c, 6),
        })

    cpt = (cout_modele_total / reussies_total) if reussies_total else None

    if a.json:
        print(json.dumps({
            "tarifs_version": tarifs.get("version"),
            "reference_frontiere": ref_nom,
            "taches": len(entrees),
            "reussies": reussies_total,
            "cout_modele_total_eur": round(cout_modele_total, 4),
            "cout_par_tache_reussie_eur": (round(cpt, 4) if cpt is not None else None),
            "equivalent_frontiere_du_local_eur": round(equiv_frontiere_local, 4),
            "par_plan": par_plan,
            "par_moteur": par_moteur,
            "par_tache": par_tache,
        }, ensure_ascii=False, indent=2))
        return 0

    print(f"Journal       : {a.journal}")
    print(f"Tarifs        : {tarifs.get('version')}  (reference frontiere : {ref_nom})")
    print(f"Taches        : {len(entrees)}  dont reussies : {reussies_total}")
    print("")
    print(f"{'moteur':<22}{'taches':>7}{'reussies':>9}{'echouees':>9}{'jetons in':>11}{'jetons out':>11}{'cout EUR':>10}")
    for moteur, p in sorted(par_moteur.items()):
        print(f"{moteur:<22}{p['n']:>7}{p['reussies']:>9}{p['echouees']:>9}"
              f"{p['entree'] + p['cache']:>11}{p['sortie']:>11}{p['cout']:>10.4f}")
    if a.par_tache:
        print("")
        print(f"{'ts':<22}{'moteur':<22}{'in+cache':>11}{'out':>9}{'cout EUR':>11}  issue")
        for t in par_tache:
            print(f"{str(t['ts']):<22}{str(t['moteur']):<22}"
                  f"{t['jetons_entree'] + t['jetons_cache_lus']:>11}{t['jetons_sortie']:>9}"
                  f"{t['cout_eur']:>11.6f}  {t['issue']}")
    print("")
    if cpt is not None:
        print(f"Cout par tache REUSSIE (modele + outillage) : {cpt:.4f} EUR")
    else:
        print("Cout par tache reussie : aucune reussite au journal (diviseur nul).")
    print(f"Equivalent frontiere du volume LOCAL ({ref_nom}) : {equiv_frontiere_local:.4f} EUR")
    print("  -> ce que ces taches auraient coute a la frontiere : la baisse de l'abonnement.")
    if a.taux_horaire and a.minutes_par_tache and reussies_total:
        humain = reussies_total * a.minutes_par_tache * a.taux_horaire / 60.0
        print("")
        print(f"Cout humain equivalent ({reussies_total} x {a.minutes_par_tache} min "
              f"x {a.taux_horaire} EUR/h) : {humain:.2f} EUR")
        if cout_modele_total > 0:
            print(f"Rapport 1 a N contre l'humain : 1 a {humain / cout_modele_total:.0f}")
    else:
        print("")
        print("Cout humain : passer --taux-horaire et --minutes-par-tache pour le rapport 1 a N.")
    return 0


def main():
    ap = argparse.ArgumentParser(description="Journal de routage et sonde ROI du harnais.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    r = sub.add_parser("record", help="inscrire une tache servie (appele par le lanceur)")
    r.add_argument("--overlay", required=True)
    r.add_argument("--since", type=int, required=True, help="epoch (s) avant le lancement de la tache")
    r.add_argument("--rc", type=int, required=True, help="code de retour du runtime (0 = reussie)")
    r.add_argument("--cwd", required=True, help="dossier de lancement (filtre les sessions)")
    r.add_argument("--machine", default=os.environ.get("HARNESS_HOST_ROLE"))
    r.add_argument("--flux", default=None)
    r.add_argument("--journal", default=DEF_JOURNAL)
    r.add_argument("--projcache", default=DEF_PROJCACHE)
    r.set_defaults(fn=cmd_record)

    c = sub.add_parser("cout", help="lire le journal et rendre le cout par tache reussie")
    c.add_argument("--journal", default=DEF_JOURNAL)
    c.add_argument("--tarifs", default=DEF_TARIFS)
    c.add_argument("--since-iso", default=None, help="ne compter que depuis AAAA-MM-JJ")
    c.add_argument("--flux", default=None)
    c.add_argument("--taux-horaire", type=float, default=None)
    c.add_argument("--minutes-par-tache", type=float, default=None)
    c.add_argument("--par-tache", action="store_true", help="imprimer une ligne de cout par tache")
    c.add_argument("--json", action="store_true")
    c.set_defaults(fn=cmd_cout)

    a = ap.parse_args()
    sys.exit(a.fn(a))


if __name__ == "__main__":
    main()
