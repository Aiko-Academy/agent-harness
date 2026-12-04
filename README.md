# academy-agent-harness

*Francais (cette page) | English : [README.en.md](README.en.md)*

Un harnais d'agents **souverain**, on-prem, de qualite **fiabilite**, pour les metiers **reglementes**,
livre en **forward engineering** : une version 0 qui tourne, qu'on pose chez un client puis qu'on
customise aux coutures prevues, jamais en bricolant le coeur.

Ce n'est pas un framework d'orchestration de plus. Le marche du harnais horizontal et generique se
fait absorber par les laboratoires de modeles. Ce qui survit est vertical, on-prem, gouverne,
multi-provider, et prouve sur du reglemente. C'est l'angle de ce produit.

## Le probleme qu'il resout

Une institution reglementee (sante, droit, defense, finance) ne peut pas envoyer sa donnee dans un
modele cloud. Elle veut pourtant des agents qui travaillent. Le harnais separe le travail en
[quatre plans](docs/architecture/architecture-4-plans.md) pour que la donnee sensible reste sur un
modele local souverain, pendant que le modele de frontiere ne traite que le non-sensible a fort enjeu.

## Le moat

Le catalogue de competences se copie. Ce qui ne se copie pas :

- **La discipline de mesure.** On mesure le pire cas, pas la moyenne. Un vert ne prouve que son
  perimetre ; un temoin que la panne ne peut pas simuler ; le contrat fait foi. Ces regles sont la
  [couche 0](harness/CLAUDE.md).
- **Les gardes qui refusent un geste.** Une regle en prose ne refuse rien ; un hook si. Le produit
  porte des gardes mesures (dont une [garde anti-fuite](scripts/ci/leak-guard.py) qui refuse
  qu'une trace confidentielle entre dans le code).

## Forward engineering

Le modele de livraison est auto-similaire. `academy-agent-harness` est l'AMONT : une v0 pristine qui
tourne. Chaque deploiement client = cette v0 plus un overlay client mince, en aval, qui survit aux
mises a jour de l'amont. Les ameliorations de la methode descendent a tous les clients ; la v0
pristine sert aussi de temoin de derive (on diffe un deploiement contre elle pour voir ce qu'il a
change).

On ne customise qu'**aux coutures** : les emplacements marques `<...>` dans la couche 0 et les skills,
listes dans [CLIENT-SEAMS.md](CLIENT-SEAMS.md). Jamais le coeur.

## Garanties pour un tiers reglemente

Trois garanties font qu'on peut livrer ce harnais a une institution reglementee, chacune prouvee par
un temoin, pas par une promesse :

- **Fiabilite au pire cas.** On mesure pass^k, pas la moyenne : un cas ne passe que si k executions
  concordent. Le jeu d'[evals](evals/) est bati sur de VRAIS echecs (chaque piege de la couche 0
  devient un cas), note la trajectoire et non la seule sortie, et un cliquet refuse toute regression.
  Voir [docs/agent-evals.md](docs/agent-evals.md).
- **Execution isolee.** Le code et les commandes generes par l'agent tournent dans un
  [bac a sable](sandbox/) durci (conteneur sans reseau, racine en lecture seule, non root, capacites
  retirees), jamais sur l'hote. Competence `run-in-sandbox`, temoin d'isolation a l'appui.
- **Multi-tenant.** 1 client = 1 tenant : un hook tient la frontiere a l'ecriture (un tenant ne
  touche que son perimetre, fail closed si le perimetre est inconnu), et les secrets sont nommes par
  tenant, jamais melanges. Voir [docs/multi-tenant.md](docs/multi-tenant.md).

## Engine-agnostique et forward-deploy

Le moteur d'inference est une COMMODITE pluggable derriere un contrat unique : l'offre nominale pointe
le moteur que le client autorise par son endpoint OpenAI-compatible (contrat neutre `ENGINE_*`), sans
embarquer de moteur ni nommer un moteur dans son identite. L'invariant de surete tient quel que soit le
moteur : les gardes fail-closed mordent au POINT DE DISPATCH d'outil, avant l'execution, independamment
du modele. Changer de moteur ne contourne aucune garde.

- **Couche moteur** ([harness/engine/](harness/engine/)) : l'adaptateur (contrat `ENGINE_*`), le
  preflight fail-closed (politique de moteur local/frontiere, workspace sensible local-only, quota), le
  shim de dispatch, l'aiguillage par capacite et la sonde ROI. Engine-agnostique et runtime-agnostique.
- **Pose forward-deploy** ([docs/INSTALL-FORWARD-DEPLOY.md](docs/INSTALL-FORWARD-DEPLOY.md)) : procedure
  idempotente, aucun secret versionne. Provenance inventoriee ([docs/SBOM-provenance.md](docs/SBOM-provenance.md)),
  verifiee par une garde ([scripts/ci/provenance-guard.py](scripts/ci/provenance-guard.py)).
- **Appliance locale** (option cle en main, [docs/appliance-local.md](docs/appliance-local.md)) : fige +
  vendorise + renomme un moteur local sous l'identite neutre du produit (grep d'identite a zero).
- **Onglets natifs VS Code** ([harness/vscode/](harness/vscode/)) : un `WebviewPanel` par session, `.vsix`
  reproductible, engine-agnostique.

## Structure

```
harness/
  CLAUDE.md          couche 0 : les regles de methode (le moat), avec coutures
  skills/            les competences : methode (generiques) et patrons (squelettes a customiser)
  hooks/             les gardes qui ARRETENT un geste (commit, indexation, fuite, perimetre tenant)
  moteur/            l'adaptateur engine-agnostique : contrat ENGINE_*, preflight, dispatch, aiguillage, ROI
  marque/            le slot de marque white-label (nom, bin, titre, favicon), defaut neutre
  vscode/            l'extension d'onglets natifs (webview), .vsix reproductible
  skills-upstream.tsv   recette des competences amont tierces (jamais leur matiere)
docs/
  architecture/      les trois piliers : 4 plans, routage par workspace, memoire portable
  SBOM-provenance.md l'inventaire de ce qui est livre + provenance
  INSTALL-FORWARD-DEPLOY.md  la pose idempotente chez un client
  appliance-local.md l'offre cle en main (moteur fige, identite neutre)
  agent-evals.md   la fiabilite au pire cas : trajectoire, pass^k, cliquet
  multi-tenant.md    1 client = 1 tenant : isolation du perimetre
evals/               le jeu de vrais echecs, le runner pass^k, la baseline (cliquet)
sandbox/             l'execution isolee : conteneur durci, wrapper, temoin d'isolation
tenants/             le modele multi-tenant : un dossier par client, hors de l'amont
tests/               les temoins du forward-deploy (dispatch, politique, pose, appliance, vscode)
scripts/
  install-harness.sh   la pose : installe le harnais dans le runtime, self-test des hooks
  measure-skills.sh  le cliquet des descriptions de competences
  appliance/         la recette de l'appliance locale cle en main
  ci/                les gardes de CI : anti-fuite (parc) et provenance (moteur)
CLIENT-SEAMS.md  le catalogue des coutures a remplir chez un client
```

## Poser le harnais

Le harnais se POSE dans le runtime de l'agent (il ne s'importe pas comme une bibliotheque). La pose
copie les competences, installe les hooks, et le prouve par un constat avant d'agir.

```
./scripts/install-harness.sh            # constat : ce qui serait pose, sans rien ecrire
./scripts/install-harness.sh --execute  # pose, avec sauvegarde horodatee et temoins
```

Le script attend `harness/` comme frere : garde `scripts/` et `harness/` cote a cote.

## Customiser chez un client

1. Cloner l'amont (ce depot) comme base pristine.
2. Remplir les coutures de [CLIENT-SEAMS.md](CLIENT-SEAMS.md) dans un overlay en aval
   (depots, machines, routage par workspace, domaine reglemente).
3. Poser, verifier les temoins, lancer la garde anti-fuite.
4. A chaque mise a jour de l'amont : rebaser l'overlay, rejouer les temoins, diffe contre la v0.

## Les competences

Trois categories :

- **Methode** (generiques, utilisables telles quelles) : revue de code, diagnostic, gardes de CI,
  depot sans garde, ecrire pour un agent, modules profonds, modele de domaine, prototype, recherche
  aux sources, presentation, cout par tache, evaluer un agent, executer en bac a sable, ajouter une
  competence au harnais, equipe d'agents avec panel de personas sur un deck, et d'autres.
- **Patrons** (squelettes a customiser) : fonction servie, migration, tests d'API, analyse statique
  de contrats, invariants et fuzz, mise a niveau sure, parite entre surfaces, synchronisation de
  machines (dans les deux sens), bascule de session, miroir d'un export fournisseur, livraison d'un
  support de formation. Chacun porte ses coutures.
- **Amont** (tierces) : servies par recette (`skills-upstream.tsv`), jamais vendorees, car leur licence
  l'interdit. Le runtime du client les fournit.

## Licence et attributions

Licence proprietaire Aiko Academy : voir [LICENSE.md](LICENSE.md) et [NOTICE.md](NOTICE.md).
Posseder une copie ne confere aucun droit d'usage ; il se concede par accord (formation, mission,
deploiement), le client customisant aux coutures prevues. Certaines competences sont adaptees d'un
amont MIT (fichiers regis par MIT) : voir
[harness/skills/UPSTREAM-MIT-mattpocock.md](harness/skills/UPSTREAM-MIT-mattpocock.md).

---

Marque Aiko Academy. Version 0.1 (fiabilite mesuree, execution isolee, multi-tenant).
