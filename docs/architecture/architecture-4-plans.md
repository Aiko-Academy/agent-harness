# Architecture en quatre plans

Le coeur conceptuel du harnais. Un harnais d'agents souverain separe quatre plans, pour qu'une
donnee sensible ne quitte jamais le perimetre pendant que le modele de frontiere ne traite que le
non-sensible a fort enjeu. Les quatre plans sont des responsabilites distinctes, pas des machines :
une meme machine peut en porter plusieurs, et un plan peut s'etaler sur plusieurs machines.

## Les quatre plans

1. **Plan de controle.** Les postes de travail qui font tourner les runtimes d'agent (un runtime de
   frontiere et un runtime local prive). L'orchestration vit ici : quel travail
   part ou, dans quel ordre, sous quelle regle. Le controle ne calcule pas le modele ; il decide.

2. **Plan de service.** L'endpoint d'un modele local (un serveur OpenAI-compatible) servi sur un reseau prive. C'est
   le modele souverain : il tourne sur ta machine, ta donnee ne sort pas. Le plan de controle le
   consomme comme un service.

3. **Plan de calcul.** Un lanceur de jobs pour le travail lourd et par lots : fine-tune, evaluation,
   embeddings, traitement de masse. Il vit sur le noeud qui porte le GPU. Distinct du service : le
   service REPOND a une requete, le calcul PRODUIT un artefact (un modele, un index, un rapport).

4. **Plan de frontiere.** Le modele cloud le plus capable, pour le travail a fort enjeu et non
   sensible. C'est le seul plan ou la donnee quitte le perimetre, donc le seul soumis a la regle de
   routage la plus stricte.

## Pourquoi separer

La separation est la these de surete. Trois raisons :

- **Souverainete.** La donnee reglementee (sante, droit, defense, finance) ne peut pas partir dans un
  modele cloud. En la gardant sur le plan de service local, le harnais sert les metiers que le cloud
  ne peut pas servir. C'est le marche.
- **Fiabilite.** On mesure le pire cas, pas la moyenne. Un plan isole se mesure seul : la panne d'un
  plan ne se cache pas derriere le vert d'un autre.
- **Cout.** Le travail routinier bascule sur le plan de service local (cout quasi nul) ; seul le
  travail delicat paie la frontiere. Un journal de routage rend la baisse visible.

## Ce qui vit sur chaque plan

| plan | porte | exemple de machine | ce qu'il NE fait pas |
|---|---|---|---|
| controle | runtimes d'agent, orchestration, memoire | poste de travail | calculer un modele |
| service | endpoint de modele local | noeud GPU, `<MACHINE_GPU>` | produire des artefacts lourds |
| calcul | jobs fine-tune, eval, embeddings, lots | noeud GPU, `<MACHINE_GPU>` | repondre a une requete interactive |
| frontiere | modele cloud a fort enjeu | hors perimetre | toucher la donnee sensible |

Un noeud GPU peut porter service ET calcul ; il reste un noeud hors de la synchro des postes (c'est
un hote Linux/CUDA, pas un jumeau d'un poste). Le routage, lui, est une decision du plan de controle.

## La frontiere comme exception, pas comme defaut

Le piege est de router vers la frontiere par reflexe. La regle s'inverse : le defaut est local, la
frontiere est l'exception que chaque workspace declare. Le travail delicat institutionnel (un
livrable a fort enjeu, un raisonnement subtil) merite la frontiere ; le routinier et le confidentiel
ne la touchent pas. La justesse est le produit : la frontiere deplace le volume, pas le jugement.

## Coutures a customiser (emplacements)

- `<MACHINE_GPU>` : le noeud qui porte le plan de service et le plan de calcul. Chez un client, ce
  peut etre une station de travail GPU, un serveur on-prem, ou une instance dediee.
- `<MODELE_LOCAL>` : le modele servi (un MoE de taille moyenne tient un bon compromis qualite/debit
  sur une machine de travail ; un tres gros modele etouffe la memoire et rampe).
- `<MODELE_FRONTIERE>` : le modele cloud du plan de frontiere.
- La table de routage par workspace : voir [workspace-routing-orchestration.md](workspace-routing-orchestration.md).

## Temoin

L'architecture tient quand, pour chaque plan, une sonde que la panne ne peut pas simuler repond
"oui" : le plan de service rend une completion reelle (pas un port ouvert) ; le plan de calcul rend
un artefact date ; le plan de frontiere n'est atteint que par les workspaces qui le declarent, ce
que le journal de routage prouve. Un plan sans sonde propre est une intention, pas un plan.

Liens : [workspace-routing-orchestration.md](workspace-routing-orchestration.md),
[portable-memory.md](portable-memory.md).
