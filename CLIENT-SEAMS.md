# Emplacements client (les coutures)

*Francais (cette page) | English : [CLIENT-SEAMS.en.md](CLIENT-SEAMS.en.md)*

Le produit se customise ICI, jamais dans le coeur. Chaque emplacement est un `<NOM>` que le harnais
porte en placeholder ; un deploiement les remplit dans un overlay en aval, qui survit aux mises a jour
de l'amont. Apres avoir rempli, lancer la garde anti-fuite et les temoins de pose.

## Parc

| emplacement | ce qu'il nomme |
|---|---|
| `<DEPOT>`, `<DEPOT_A>`, `<DEPOT_B>` | les depots du parc ; `A`/`B` pour deux surfaces jumelles |
| `<DEPOT_NOEUD>`, `<DEPOT_CONTRATS>` | depots specialises (service, contrats) si le parc en a |
| `<DEPOTS_PROTEGES>` | depots lus par un tiers, ou toute trace d'outil est interdite |
| `<MACHINES>`, `<VM_APP>`, `<VM_CHAINE>`, `<MACHINE_CONTROLE>`, `<MACHINE_GPU>` | les machines et leurs roles |
| `<POSTE_A>`, `<POSTE_B>` | les postes de travail (plan de controle) |

## Modeles et routage

| emplacement | ce qu'il nomme |
|---|---|
| `<MODELE_LOCAL>` | le modele servi par le plan de service (souverain) |
| `<MODELE_FRONTIERE>` | le modele cloud du plan de frontiere |
| `<WORKSPACE_SENSIBLE>` | un perimetre de donnee reglementee, route en local SEUL |
| `<WORKSPACE_ROUTINIER>`, `<WORKSPACE_ENJEU>`, `<WORKSPACE_LOURD>` | les autres perimetres et leur cible |

## Domaine reglemente

| emplacement | ce qu'il nomme |
|---|---|
| `<DOMAINE>` | le metier servi (sante, droit, defense, finance) |
| `<PARTENAIRE>`, `<REGULATEUR>`, `<AUDIENCE>` | les tiers : qui lit, qui regule, a qui on presente |
| `<BASE_DE_DONNEES>`, `<SERVICE_AUTH>` | la pile de donnees et d'authentification |
| `<ADRESSE_CONTRAT>`, `<CHAINE_ID>`, `<PROTOCOLE_DEFI>` | si le domaine touche une chaine |

## Secrets et comptes (jamais de valeur, seulement le nom)

| emplacement | ce qu'il nomme |
|---|---|
| `<VAR_SECRET>`, `<FICHIER_ENV>` | la variable et le fichier qui portent un secret |
| `<CLE_DEPLOYEUR>` | une cle de deploiement, nommee, jamais ecrite |
| `<COMPTE_TEST>` | le compte des tests de bout en bout |
| `HARNESS_LEAK_TERMS` | le fichier, HORS du depot, des termes du parc que la garde anti-fuite refuse (en CI : le secret `LEAK_GUARD_TERMS`) |

## Garanties pour tiers reglemente (v0.1)

| emplacement | ce qu'il nomme |
|---|---|
| `<TENANT>` | un client = un dossier `tenants/<TENANT>/tenant.json` sous `HARNESS_TENANTS_DIR`, hors de l'amont |
| `perimetre` d'un tenant | les chemins de donnees et de depots que ce client peut ecrire |
| `HARNESS_TENANT` | le tenant actif, pose par la session ou le lanceur du client |
| cas d'eval propres au parc | un cas par garde du domaine, issu d'un VRAI echec (`evals/cases/`) |
| `--k` des evals | la barre du pire cas par classe de risque (plus haut = plus exigeant) |
| limites du bac a sable | memoire, pids, cpus, et l'ouverture reseau explicite (`--reseau`) selon le besoin |

## Moteur, pose et marque (forward-deploy)

Le contrat de configuration est NEUTRE : il ne nomme aucun moteur. Ces coutures vivent dans
`~/.harness/moteur.env` (hors git) ou un overlay de workspace `~/.harness/workspaces/<nom>.env`, jamais
dans le depot.

| emplacement | ce qu'il nomme |
|---|---|
| `ENGINE_BASE_URL`, `ENGINE_API_KEY` | l'endpoint OpenAI-compatible du moteur du client et sa cle (sentinelle `local` sans auth) |
| `ENGINE_SCOPE` | `local-only` (defaut) ou `frontier` (opt-in explicite par workspace) |
| `HARNESS_RUNTIME_CMD` | la commande du runtime d'agent du client (la boucle d'outils) ; vide = mode contrat |
| `HARNESS_HOST_ROLE` | le poste qui tient les minuteries |
| `HARNESS_RESEAU_PRIVE` | les prefixes du reseau prive consideres locaux (la plage, jamais en dur dans le coeur) |
| `HARNESS_WORKSPACES_SENSIBLES` | les perimetres reglementes, local SEUL, non surchargeable |
| `HARNESS_WORKSPACES_LOURDS` | les workspaces routes vers le noeud de calcul |
| `<ENDPOINT_LOCAL>`, `<ENDPOINT_CALCUL>`, `<MODELE_LOCAL>`, `<MODELE_CALCUL>` | les moteurs locaux dans `harness/engine/engine-routing.json` |
| `<FRONTIERE_QUALITE>`, `<FRONTIERE_MULTIMODAL>`, `<FRONTIERE_CODE_MASSE>` | les slots frontiere par capacite ; le client branche son fournisseur |
| `pricing.json` | les prix reels des fournisseurs du client (sonde ROI) |
| slot de marque `harness/brand/brand.json` | nom, bin, titre, favicon du produit (defaut neutre ; le client pose le sien) |
| `--engine` de l'appliance | la source FIGEE du moteur local a vendoriser (jamais un pull a chaud) |

## Ou les remplir

- La couche 0 : [harness/CLAUDE.md](harness/CLAUDE.md), section "Coutures a customiser".
- Les skills patrons : chaque skill marque `tiers` porte une section "Coutures a customiser".
- Le routage : la table de [workspace-routing-orchestration.md](docs/architecture/workspace-routing-orchestration.md).

## Apres avoir rempli

1. `python3 scripts/ci/leak-guard.py` doit rester VERT sur l'amont pristine ; sur l'overlay
   client, c'est l'overlay qui porte les vrais noms, hors du depot amont.
2. `./scripts/install-harness.sh` (constat) puis `--execute`, lire les temoins.
3. Diffe le deploiement contre la v0 pristine pour voir ce que l'overlay a change.
