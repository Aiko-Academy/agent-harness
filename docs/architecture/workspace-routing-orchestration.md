# Orchestration et routage par workspace

Ou l'[architecture en quatre plans](architecture-4-plans.md) dit QUELS plans existent, ce document dit
QUI decide ou va chaque tache. Deux idees separees, souvent confondues :

- Le **routage** : local, local plus calcul, ou frontiere, pour une tache donnee. Il vit dans un
  overlay PAR WORKSPACE.
- Le **cycle de vie** d'un modele : le charger, le servir, le fine-tuner. Il vit dans l'outillage du
  plan de service et de calcul, pas dans le routage.

Les confondre mene a router tout un parc d'un seul reglage global, ce qui envoie du sensible la ou il
ne doit pas aller.

## Le workspace est l'unite de routage

Un workspace est un perimetre de travail (un projet, un domaine, un client) avec sa propre regle de
routage. Le routage n'est pas global parce que la sensibilite ne l'est pas : un workspace de donnees
reglementees et un workspace de code public n'ont pas la meme regle.

L'overlay d'un workspace surcharge le **provider** et le **modele**, pas l'URL de base. C'est un piege
mesure : si l'URL de base du runtime local est GLOBALE (un seul fichier d'environnement), repointer
globalement enverrait un workspace sensible sur le reseau d'un autre. D'ou la regle : **le routage par
plan se fait PAR WORKSPACE**, dans l'overlay, jamais dans le reglage global.

## Table de routage (gabarit)

Une table par parc. Chaque ligne associe un workspace a sa cible et a son echappee. A customiser ;
la colonne "non negociable" est l'invariant de surete :

| workspace | cible par defaut | echappee frontiere | non negociable |
|---|---|---|---|
| `<WORKSPACE_SENSIBLE>` (donnee reglementee) | local SEUL | aucune | ne sort JAMAIS du local |
| `<WORKSPACE_ROUTINIER>` | local plus repli frontiere | oui, pour le non sensible | - |
| `<WORKSPACE_ENJEU>` (livrable institutionnel) | frontiere | - | la justesse prime le cout |
| `<WORKSPACE_LOURD>` (decks, images, embeddings) | plan de calcul | - | - |

La premiere ligne est la regle qui ne plie pas : un workspace de donnee penale ou de sante route en
local seul, jamais vers la frontiere, meme en repli. Ecris cette regle comme un invariant, pas comme
une preference.

## Le journal de routage

Sans mesure, le routage est une croyance. Un **journal de routage** inscrit, par tache : le
workspace, le plan servi (local quasi nul, frontiere facturee), et le resultat. Il sert deux fins :

- **Voir la baisse** : combien de taches sont passees du cloud au local, donc combien l'abonnement de
  frontiere baisse.
- **Prouver la surete** : qu'aucune tache d'un workspace sensible n'a touche la frontiere.

Le journal est l'entree de la sonde de cout par tache (voir le skill `measure-cost-per-task`) : il
distingue le cout local du cout facture, tache par tache.

## Le choix du provider

Le runtime local parle a un provider (un endpoint compatible). L'overlay fixe le provider et le
modele ; l'URL de base reste globale et locale par defaut (l'endpoint du plan de service). Changer de
provider pour un workspace est un changement d'overlay, pas un changement global.

Garde-fou mesure : un garde de prevol doit refuser une URL de base qui sortirait du perimetre prive.
Le resserrer sur la plage d'adresses du reseau prive (et non sur un motif trop large) : un motif trop
large laisse passer une adresse publique.

## Coutures a customiser (emplacements)

- `<WORKSPACE_*>` : les workspaces du parc, chacun avec sa regle. Nomme-les par sensibilite, pas par
  commodite.
- Le format de l'overlay (provider, modele) propre au runtime local retenu.
- La plage d'adresses du reseau prive que le garde de prevol autorise.
- Le schema du journal de routage (workspace, plan, cout, resultat).

## Temoin

Le routage tient quand une tache d'un workspace sensible, tracee dans le journal, ne montre JAMAIS la
frontiere, et quand une tache routiniere montre bien le repli attendu. Pose une cible dont la reponse
doit etre "local seul" a cote d'une cible dont la reponse doit etre "frontiere permise" : si les deux
rendent le meme verdict, le routage ne route rien.

Liens : [architecture-4-plans.md](architecture-4-plans.md), [portable-memory.md](portable-memory.md).
