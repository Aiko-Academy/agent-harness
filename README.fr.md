# agent-harness

*English : [README.md](README.md) | Français (cette page)*

Un harnais d'agents **souverain**, on-prem, de qualité **fiabilité**, pour les métiers **réglementés**,
livré en **forward engineering** : une version 0 qui tourne, qu'on pose chez un client puis qu'on
customise aux coutures prévues, jamais en bricolant le coeur.

Ce n'est pas un framework d'orchestration de plus. Le marché du harnais horizontal et générique se
fait absorber par les laboratoires de modèles. Ce qui survit est vertical, on-prem, gouverné,
multi-provider, et prouvé sur du réglementé. C'est l'angle de ce produit.

## Le problème qu'il résout

Une institution réglementée (santé, droit, défense, finance) ne peut pas envoyer sa donnée dans un
modèle cloud. Elle veut pourtant des agents qui travaillent. Le harnais sépare le travail en
[quatre plans](docs/architecture/architecture-4-plans.md) pour que la donnée sensible reste sur un
modèle local souverain, pendant que le modèle de frontière ne traite que le non-sensible à fort enjeu.

## Le moat

Le catalogue de compétences se copie. Ce qui ne se copie pas :

- **La discipline de mesure.** On mesure le pire cas, pas la moyenne. Un vert ne prouve que son
  périmètre ; un témoin que la panne ne peut pas simuler ; le contrat fait foi. Ces règles sont la
  [couche 0](harness/CLAUDE.md).
- **Les gardes qui refusent un geste.** Une règle en prose ne refuse rien ; un hook si. Le produit
  porte des gardes mesurées (dont une [garde anti-fuite](scripts/ci/leak-guard.py) qui refuse
  qu'une trace confidentielle entre dans le code).

## Forward engineering

Le modèle de livraison est auto-similaire. Ce dépôt est l'AMONT : une v0 pristine qui
tourne. Chaque déploiement client = cette v0 plus un overlay client mince, en aval, qui survit aux
mises à jour de l'amont. Les améliorations de la méthode descendent à tous les clients ; la v0
pristine sert aussi de témoin de dérive (on diffe un déploiement contre elle pour voir ce qu'il a
changé).

On ne customise qu'**aux coutures** : les emplacements marqués `<...>` dans la couche 0 et les skills,
listés dans [CLIENT-SEAMS.md](CLIENT-SEAMS.md). Jamais le coeur.

## Engagements de conception pour un tiers réglementé

Trois engagements de conception visent à rendre ce harnais livrable à une institution réglementée.
Chacun dit ce qui le vérifie aujourd'hui.

- **Fiabilité au pire cas.** Un cas ne passe que si ses k exécutions réussissent toutes : pass^k, la
  mesure de Yao et al. (τ-bench, 2024, arXiv:2406.12045), mesure le pire cas, pas la moyenne. Le jeu
  d'[evals](evals/) est bâti sur de VRAIS échecs (chaque piège de la couche 0 devient un cas), et un
  cliquet refuse toute régression. Aujourd'hui `evals/run.py` joue k fois les cas des gardes ; les cas
  de trajectoire d'agent ne sont vérifiés que dans leur format, et noter une trajectoire demande un
  runtime d'agent. Voir [docs/agent-evals.md](docs/agent-evals.md).
- **Exécution isolée.** Le code et les commandes générés par l'agent tournent dans un
  [bac à sable](sandbox/) durci (conteneur sans réseau, racine en lecture seule, non root, capacités
  retirées), jamais sur l'hôte. Compétence `run-in-sandbox`, témoin d'isolation à l'appui.
- **Multi-tenant.** 1 client = 1 tenant : un hook tient la frontière à l'écriture (un tenant ne
  touche que son périmètre, fail closed si le périmètre est inconnu), et les secrets sont nommés par
  tenant, jamais mélangés. Voir [docs/multi-tenant.md](docs/multi-tenant.md).

## Engine-agnostique et forward-deploy

Le moteur d'inférence est une COMMODITÉ pluggable derrière un contrat unique : l'offre nominale pointe
le moteur que le client autorise par son endpoint OpenAI-compatible (contrat neutre `ENGINE_*`), sans
embarquer de moteur ni nommer un moteur dans son identité. L'invariant de sûreté tient quel que soit le
moteur : les gardes fail-closed mordent au POINT DE DISPATCH d'outil, avant l'exécution, indépendamment
du modèle. Changer de moteur ne contourne aucune garde.

- **Couche moteur** ([harness/engine/](harness/engine/)) : l'adaptateur (contrat `ENGINE_*`), le
  preflight fail-closed (politique de moteur local/frontière, workspace sensible local-only, quota), le
  shim de dispatch, l'aiguillage par capacité et la sonde ROI. Engine-agnostique et runtime-agnostique.
- **Pose forward-deploy** ([docs/INSTALL-FORWARD-DEPLOY.md](docs/INSTALL-FORWARD-DEPLOY.md)) : procédure
  idempotente, aucun secret versionné. Provenance inventoriée ([docs/SBOM-provenance.md](docs/SBOM-provenance.md)),
  vérifiée par une garde ([scripts/ci/provenance-guard.py](scripts/ci/provenance-guard.py)).
- **Appliance locale** (option clé en main, [docs/appliance-local.md](docs/appliance-local.md)) : fige +
  vendorise + renomme un moteur local sous l'identité neutre du produit (grep d'identité à zéro).
- **Onglets natifs VS Code** ([harness/vscode/](harness/vscode/)) : un `WebviewPanel` par session, `.vsix`
  reproductible, engine-agnostique.

## Structure

```
harness/
  CLAUDE.md          couche 0 : les règles de méthode (le moat), avec coutures
  skills/            les compétences : méthode (génériques) et patrons (squelettes à customiser)
  hooks/             les gardes qui ARRÊTENT un geste (commit, indexation, fuite, périmètre tenant)
  engine/            l'adaptateur engine-agnostique : contrat ENGINE_*, preflight, dispatch, aiguillage, ROI
  brand/             le slot de marque white-label (nom, bin, titre, favicon), défaut neutre
  vscode/            l'extension d'onglets natifs (webview), .vsix reproductible
  skills-upstream.tsv   recette des compétences amont tierces (jamais leur matière)
docs/
  architecture/      les trois piliers : 4 plans, routage par workspace, mémoire portable
  SBOM-provenance.md l'inventaire de ce qui est livré + provenance
  INSTALL-FORWARD-DEPLOY.md  la pose idempotente chez un client
  appliance-local.md l'offre clé en main (moteur figé, identité neutre)
  agent-evals.md   la fiabilité au pire cas : trajectoire, pass^k, cliquet
  multi-tenant.md    1 client = 1 tenant : isolation du périmètre
evals/               le jeu de vrais échecs, le runner pass^k, la baseline (cliquet)
sandbox/             l'exécution isolée : conteneur durci, wrapper, témoin d'isolation
tenants/             le modèle multi-tenant : un dossier par client, hors de l'amont
tests/               les témoins du forward-deploy (dispatch, politique, pose, appliance, vscode)
scripts/
  install-harness.sh   la pose : installe le harnais dans le runtime, self-test des hooks
  measure-skills.sh  le cliquet des descriptions de compétences
  appliance/         la recette de l'appliance locale clé en main
  ci/                les gardes de CI : anti-fuite (parc) et provenance (moteur)
CLIENT-SEAMS.md  le catalogue des coutures à remplir chez un client
```

## Poser le harnais

Le harnais se POSE dans le runtime de l'agent (il ne s'importe pas comme une bibliothèque). La pose
copie les compétences, installe les hooks, et le prouve par un constat avant d'agir.

```
./scripts/install-harness.sh            # constat : ce qui serait posé, sans rien écrire
./scripts/install-harness.sh --execute  # pose, avec sauvegarde horodatée et témoins
```

Le script attend `harness/` comme frère : garde `scripts/` et `harness/` côte à côte.

## Customiser chez un client

1. Cloner l'amont (ce dépôt) comme base pristine.
2. Remplir les coutures de [CLIENT-SEAMS.md](CLIENT-SEAMS.md) dans un overlay en aval
   (dépôts, machines, routage par workspace, domaine réglementé).
3. Poser, vérifier les témoins, lancer la garde anti-fuite.
4. À chaque mise à jour de l'amont : rebaser l'overlay, rejouer les témoins, diffe contre la v0.

## Les compétences

Trois catégories :

- **Méthode** (génériques, utilisables telles quelles) : revue de code, diagnostic, gardes de CI,
  dépôt sans garde, écrire pour un agent, modules profonds, modèle de domaine, prototype, recherche
  aux sources, présentation, coût par tâche, évaluer un agent, exécuter en bac à sable, ajouter une
  compétence au harnais, équipe d'agents avec panel de personas sur un deck, et d'autres.
- **Patrons** (squelettes à customiser) : fonction servie, migration, tests d'API, analyse statique
  de contrats, invariants et fuzz, mise à niveau sûre, parité entre surfaces, synchronisation de
  machines (dans les deux sens), bascule de session, miroir d'un export fournisseur, livraison d'un
  support de formation. Chacun porte ses coutures.
- **Amont** (tierces) : servies par recette (`skills-upstream.tsv`), jamais vendorées, car leur licence
  l'interdit. Le runtime du client les fournit.

## Licence et attributions

Licence propriétaire Aiko Academy : voir [LICENSE.md](LICENSE.md) et [NOTICE.md](NOTICE.md).
Posséder une copie ne confère aucun droit d'usage ; il se concède par accord (formation, mission,
déploiement), le client customisant aux coutures prévues. Certaines compétences sont adaptées d'un
amont MIT (fichiers régis par MIT) : voir
[harness/skills/UPSTREAM-MIT-mattpocock.md](harness/skills/UPSTREAM-MIT-mattpocock.md).

---

Marque Aiko Academy. Version 0.1 (fiabilité mesurée, exécution isolée, multi-tenant).
