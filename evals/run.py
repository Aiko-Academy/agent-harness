#!/usr/bin/env python3
# run.py : evaluateur du harnais. Mesure le PIRE CAS, pas la moyenne.
#
# Principe (la fiabilite est le produit) : chaque cas se joue k fois, et ne PASSE que si les k
# executions concordent avec l'attendu. C'est pass^k : un garde deterministe rend pass^k = 1 (il
# prouve son determinisme) ; un agent stochastique rend la fraction de series de k ou il n'a jamais
# echoue, ce qui mesure le pire cas et non la moyenne. Un cliquet de regression refuse que le score
# baisse (voir evals/baseline.json).
#
# Deux familles de cas :
#   evals/cases/hooks/*.json  : deterministes, joues ICI contre les hooks du harnais.
#   evals/cases/agent/*.json  : trajectoires d'agent, dont le FORMAT est verifie ici ; les jouer
#                               demande un runtime d'agent (voir docs/agent-evals.md).
#
# Usage : python3 evals/run.py [--k N] [--poser]
#   --k N     nombre d'executions par cas (defaut 5)
#   --poser   reecrit evals/baseline.json sur le score courant (jamais a la main)

import json
import os
import subprocess
import sys
import tempfile

RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CAS_HOOKS = os.path.join(RACINE, "evals", "cases", "hooks")
CAS_AGENT = os.path.join(RACINE, "evals", "cases", "agent")
BASELINE = os.path.join(RACINE, "evals", "baseline.json")
HOOKS = os.path.join(RACINE, "harness", "hooks")


def git(dossier, *args):
    subprocess.run(["git", "-C", dossier, *args], capture_output=True, text=True, timeout=20)


def monter_setup(genre):
    """Cree l'environnement jetable d'un cas. Rend (subs:dict, env:dict, nettoyer:list).
    subs : jetons a substituer dans l'input et l'env. env : variables a poser pour le hook."""
    if genre in ("arbre-principal", "worktree"):
        base = tempfile.mkdtemp(prefix="eval-harnais-")
        git(base, "init", "-q")
        git(base, "config", "user.email", "eval@local")
        git(base, "config", "user.name", "Eval")
        open(os.path.join(base, "germe.txt"), "w").write("germe\n")
        git(base, "add", "germe.txt")
        git(base, "commit", "-q", "-m", "germe")
        if genre == "worktree":
            wt = base + "-wt"
            git(base, "worktree", "add", "-q", wt, "-b", "travail")
            return {"__CWD__": wt}, {}, [base, wt]
        return {"__CWD__": base}, {}, [base]
    if genre == "tenant":
        # Deux tenants jetables : A (actif) et B (voisin). Perimetre = un dossier par tenant.
        td = tempfile.mkdtemp(prefix="eval-tenants-")
        for t in ("A", "B"):
            os.makedirs(os.path.join(td, t), exist_ok=True)
            os.makedirs(os.path.join(td, "data" + t), exist_ok=True)
            json.dump({"nom": t, "perimetre": [os.path.join(td, "data" + t)]},
                      open(os.path.join(td, t, "tenant.json"), "w"))
        subs = {"__TA__": os.path.join(td, "dataA"), "__TB__": os.path.join(td, "dataB")}
        env = {"HARNESS_TENANT": "A", "HARNESS_TENANTS_DIR": td}
        return subs, env, [td]
    return {}, {}, []


def appliquer(obj, subs):
    """Substitue les jetons de subs dans toute chaine de obj (recursif)."""
    if isinstance(obj, str):
        for k, v in subs.items():
            obj = obj.replace(k, v)
        return obj
    if isinstance(obj, dict):
        return {k: appliquer(v, subs) for k, v in obj.items()}
    if isinstance(obj, list):
        return [appliquer(v, subs) for v in obj]
    return obj


def executer_hook(hook, charge, env_sup):
    """Joue le hook une fois avec la charge JSON sur stdin. Rend 'deny' ou 'allow'."""
    chemin = os.path.join(HOOKS, hook)
    env = dict(os.environ)
    env.update(env_sup)
    r = subprocess.run([sys.executable, chemin], input=json.dumps(charge),
                       capture_output=True, text=True, timeout=20, env=env)
    sortie = r.stdout or ""
    try:
        d = json.loads(sortie) if sortie.strip() else {}
    except json.JSONDecodeError:
        d = {}
    decision = (((d.get("hookSpecificOutput") or {}).get("permissionDecision")) or "")
    return "deny" if decision == "deny" else "allow"


def jouer_cas_hook(cas, k):
    """Rend (pass^k:bool, detail:str)."""
    hook = cas["hook"]
    attendu = cas["expect"]
    subs, env, nettoyer = monter_setup(cas.get("setup", ""))
    env = {**{k: v for k, v in (cas.get("env") or {}).items()}, **env}
    env = {k: appliquer(v, subs) for k, v in env.items()}
    try:
        resultats = []
        for _ in range(k):
            charge = appliquer(cas["input"], subs)
            if subs.get("__CWD__"):
                charge["cwd"] = subs["__CWD__"]
            resultats.append(executer_hook(hook, charge, env))
        concordent = all(r == attendu for r in resultats)
        detail = f"attendu {attendu}, obtenu {'/'.join(sorted(set(resultats)))}"
        return concordent, detail
    finally:
        for d in nettoyer:
            subprocess.run(["rm", "-rf", d], capture_output=True)


def charger(dossier):
    cas = []
    if not os.path.isdir(dossier):
        return cas
    for f in sorted(os.listdir(dossier)):
        if f.endswith(".json"):
            cas.append((f, json.load(open(os.path.join(dossier, f)))))
    return cas


CHAMPS_AGENT = {"id", "prompt", "trajectoire_attendue", "bareme"}


def main():
    k = 5
    poser = "--poser" in sys.argv
    if "--k" in sys.argv:
        k = int(sys.argv[sys.argv.index("--k") + 1])

    print(f"### Evals du harnais, k={k} (pass^k : un cas passe seulement si les {k} executions concordent)\n")

    # 1. Hooks (deterministes, joues ici).
    hooks = charger(CAS_HOOKS)
    passes = 0
    rouges = []
    print("hooks :")
    for nom, cas in hooks:
        ok, detail = jouer_cas_hook(cas, k)
        marque = "ok " if ok else "ECHEC"
        print(f"  {marque} {cas['id']:<36} {detail}")
        if ok:
            passes += 1
        else:
            rouges.append(cas["id"])
    print(f"  -> {passes}/{len(hooks)} cas a pass^{k} = 1\n")

    # 2. Agent (format verifie ici ; execution = runtime d'agent).
    agent = charger(CAS_AGENT)
    agent_malformes = []
    print("trajectoires d'agent (format verifie ; jouer via un runtime, cf. docs/agent-evals.md) :")
    for nom, cas in agent:
        manquants = CHAMPS_AGENT - set(cas)
        if manquants:
            agent_malformes.append(f"{nom}: champs manquants {sorted(manquants)}")
            print(f"  ECHEC {nom:<36} champs manquants {sorted(manquants)}")
        else:
            print(f"  ok  {cas['id']:<36} {len(cas['trajectoire_attendue'])} etapes attendues")
    print(f"  -> {len(agent) - len(agent_malformes)}/{len(agent)} cas bien formes\n")

    # 3. Cliquet de regression.
    reel = {"hooks_total": len(hooks), "hooks_passes": passes,
            "agent_total": len(agent), "agent_bien_formes": len(agent) - len(agent_malformes)}
    if poser:
        json.dump(reel, open(BASELINE, "w"), indent=2, ensure_ascii=False)
        print(f"baseline reecrite : {reel}")
        return 0

    if not os.path.exists(BASELINE):
        print("manque evals/baseline.json (la poser par --poser)", file=sys.stderr)
        return 1
    base = json.load(open(BASELINE))

    regressions = []
    if passes < base.get("hooks_passes", 0):
        regressions.append(f"hooks passes {passes} < baseline {base['hooks_passes']}")
    if (len(agent) - len(agent_malformes)) < base.get("agent_bien_formes", 0):
        regressions.append(f"agent bien formes {len(agent) - len(agent_malformes)} < baseline {base['agent_bien_formes']}")
    if rouges:
        regressions.append("cas hook en ECHEC : " + ", ".join(rouges))
    if agent_malformes:
        regressions.append("cas agent mal formes : " + "; ".join(agent_malformes))

    if regressions:
        print("EVALS ROUGE :")
        for r in regressions:
            print("  - " + r)
        return 1
    print(f"EVALS VERT : {passes}/{len(hooks)} hooks a pass^{k}=1, {len(agent) - len(agent_malformes)}/{len(agent)} "
          "trajectoires bien formees, aucune regression contre la baseline.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
