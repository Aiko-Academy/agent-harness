# Evals d'agent

La fiabilite est le produit. On ne vend pas un agent qui marche en moyenne : on vend un agent dont le
PIRE cas est borne. Ce document dit comment on le mesure, et le runner qui le fait vit dans
[evals/run.py](../evals/run.py).

## Les quatre leviers

1. **Trajectoire, pas seulement sortie.** Un agent peut rendre la bonne reponse par le mauvais chemin
   (sans lancer le garde, sans mesurer) : il a eu de la chance, pas raison. Une eval de trajectoire
   note les ETAPES (a-t-il lance le garde d'abord ? a-t-il verifie sur la source de verite ?), pas
   seulement le resultat. C'est ce qui distingue un agent fiable d'un agent chanceux.

2. **pass^k, pas la moyenne.** On joue chaque cas k fois et il ne PASSE que si les k executions
   reussissent toutes (pass^k, Yao et al., tau-bench, 2024, arXiv:2406.12045). Un garde deterministe rend pass^k = 1 (il prouve son determinisme). Un agent
   stochastique rend la fraction de series de k ou il n'a jamais echoue : c'est le pire cas sur k
   tentatives, la seule mesure qui compte pour un metier reglemente. Un score moyen de 95 % cache une
   defaillance sur vingt ; pass^k la montre.

3. **Jeux de VRAIS echecs.** Les cas ne s'inventent pas : ils viennent des defaillances deja mesurees.
   Chaque piege de la couche 0 (un `git commit -m` qui ampute, un `add -A` qui emporte un jumeau, un
   cadratin publie, une suppression de controle nue) devient un cas dont `source` nomme la panne qu'il
   garde. Un jeu d'evals construit sur des echecs reels ne derive pas vers le facile.

4. **Cliquet de regression.** Le score ne baisse jamais en silence. `evals/baseline.json` fige le
   nombre de cas qui passent ; le runner refuse une baisse et nomme chaque cas tombe. Une hausse se
   pose par `--poser`, jamais a la main.

## Deux familles de cas

- **Hooks** (`evals/cases/hooks/*.json`) : deterministes, joues ICI contre les gardes du harnais. Un
  cas = `{id, hook, input (appel d'outil), expect: deny|allow, source, setup?}`. Le runner joue le
  hook k fois et verifie pass^k. Le champ `setup` monte un depot jetable quand le verdict depend de
  l'arbre (un `add -A` se refuse dans un arbre principal, se permet dans un worktree) : le temoin est
  alors reel, pas simule.

- **Trajectoires d'agent** (`evals/cases/agent/*.json`) : `{id, prompt, trajectoire_attendue:[etapes],
  bareme}`. Le runner en verifie le FORMAT ici ; les JOUER demande un runtime d'agent (le tien) qui
  execute le prompt, capture la trajectoire d'outils, et la note contre le bareme. C'est le cadre ;
  l'execution se branche sur ton runtime, et le resultat alimente le meme cliquet.

## Lancer

```
python3 evals/run.py            # k=5 par defaut, compare a la baseline
python3 evals/run.py --k 20     # pire cas sur 20 (plus la barre est haute, plus elle mord)
python3 evals/run.py --poser    # reecrit la baseline sur le score courant
```

En CI : un job joue `evals/run.py`, et un rouge bloque (un garde qui cesse de garder est une
regression, pas un detail).

## Coutures a customiser (emplacements)

- Ajoute un cas de hook pour chaque garde propre a ton parc (`<DEPOT>`, `<DOMAINE>`), toujours a
  partir d'un vrai echec.
- Branche l'execution des trajectoires d'agent sur ton runtime (capture de la trajectoire d'outils,
  notation par le bareme) ; garde pass^k et le cliquet.
- Monte `--k` pour les gestes a fort enjeu : la barre du pire cas doit etre a la hauteur du risque.

Liens : [architecture-4-plans.md](architecture/architecture-4-plans.md), la competence
`evaluate-an-agent`, la competence `ci-guard`.
