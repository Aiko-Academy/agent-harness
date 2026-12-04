# SBOM et provenance de l'offre nominale

*Francais (cette page) | English : [SBOM-provenance.en.md](SBOM-provenance.en.md)*

Inventaire de ce qui est LIVRE au client dans l'offre NOMINALE (la couche harnais posee sur le moteur
que le client autorise, par son endpoint OpenAI-compatible), et sa provenance. But : une revue de
securite d'une institution reglementee lit cet inventaire et verifie qu'aucun paquet d'amont de moteur
n'est embarque, qu'aucun nom de moteur ne figure dans l'identite, et que chaque composant a une licence
claire.

Regle de maison : mesurer, pas supposer. Cet inventaire est VERIFIE par une garde
([scripts/ci/provenance-guard.py](../scripts/ci/provenance-guard.py)), pas seulement declare.

## Perimetre

L'offre nominale = ce depot (la couche harnais possedee), pose dans l'infra du client, pointe sur le
moteur du client. Elle n'embarque PAS de moteur. L'appliance local (option cle en main,
[appliance-local.md](appliance-local.md)) est une offre SEPAREE qui fige un moteur en aval, sous
l'identite neutre du produit ; elle a sa propre garantie de provenance (grep de l'identite a zero).

## Composants livres

| composant | chemin | nature | licence |
|---|---|---|---|
| Competences (methode) | `harness/skills/*/SKILL.md` | Markdown | proprietaire Aiko Academy ; 9 adaptees d'un amont MIT (voir Attributions) |
| Gardes (hooks fail-closed) | `harness/hooks/*.py` | Python (stdlib seule) | proprietaire Aiko Academy |
| Couche moteur (adaptateur) | `harness/engine/*` | Python (stdlib), bash, JSON | proprietaire Aiko Academy |
| Couche 0 et branchement | `harness/CLAUDE.md`, `harness/settings-hooks.json` | Markdown, JSON | proprietaire Aiko Academy |
| Recettes de competences amont | `harness/skills-upstream.tsv`, `harness/skills-measure-baseline.tsv` | TSV | proprietaire Aiko Academy |
| Pose et gardes de CI | `scripts/*.sh`, `scripts/ci/*.py` | bash, Python (stdlib) | proprietaire Aiko Academy |
| Evals (fiabilite pire cas) | `evals/run.py`, `evals/cases/*.json` | Python (stdlib), JSON | proprietaire Aiko Academy |
| Bac a sable | `sandbox/Dockerfile`, `sandbox/*.sh` | Dockerfile, bash | proprietaire Aiko Academy ; image de base amont (voir Execution) |
| Multi-tenant | `tenants/EXAMPLE/tenant.json` | JSON | proprietaire Aiko Academy |
| Temoins | `tests/*.sh` | bash, Python (stdlib) | proprietaire Aiko Academy |
| Extension VS Code (option) | `harness/vscode/*` | JavaScript, JSON | proprietaire Aiko Academy ; devDependencies MIT (voir Construction) |
| Documentation | `docs/*.md`, `README.md`, `LICENSE.md`, `NOTICE.md`, `CLIENT-SEAMS.md` | Markdown | proprietaire Aiko Academy |

## Dependances d'execution

| dependance | role | fournie par | note |
|---|---|---|---|
| Python 3 (>= 3.8) | gardes, aiguillage, journal, evals, gardes de CI | le poste du client | STDLIB seule : aucun paquet pip tiers |
| bash, coreutils, git | pose, preflight, temoins | le poste du client | standard POSIX |
| Docker (optionnel) | bac a sable isole | le poste du client | seulement si le client utilise le bac a sable ; sinon degrade proprement |
| un moteur OpenAI-compatible | l'inference | **le client** (son endpoint + sa cle, contrat `ENGINE_*`) | l'offre nominale n'embarque AUCUN moteur |
| un runtime d'agent | la boucle d'outils | **le client** (couture `HARNESS_RUNTIME_CMD`) | les gardes mordent au dispatch de ce runtime |

Aucune dependance npm n'est livree dans l'offre nominale : ce depot ne porte pas de `package.json` a sa
racine, et aucun `node_modules` n'est expedie.

## Dependances de construction (build-time, NON livrees au runtime)

L'extension VS Code optionnelle ([harness/vscode/](../harness/vscode/)) se PACKAGE avec des outils de
developpement, qui ne sont PAS dans le runtime du client :

| outil | role | licence |
|---|---|---|
| `@vscode/vsce` | packager le `.vsix` | MIT |
| `@vscode/test-electron` | banc d'integration (option, telecharge VS Code) | MIT |
| `mocha` | lanceur de tests du banc | MIT |

Le `.vsix` livre ne contient que l'extension (JavaScript + ressources) ; son unique dependance
d'execution est l'API `vscode`, fournie par l'hote VS Code.

## Provenance

- **Aucun paquet d'amont de moteur** n'est embarque ni invoque (scope npm `@deepseek-ai` : zero
  occurrence hors des gardes qui le nomment pour le controler).
- **Aucun nom de moteur dans l'identite** : le contrat de configuration est neutre (`ENGINE_*`), les
  binaires et dossiers du produit ne portent pas de nom de moteur, les slots de frontiere sont nommes
  par CAPACITE (`qualite`, `multimodal`, `code-masse`), pas par fournisseur.
- Le moteur reste une COMMODITE derriere le contrat d'adaptateur. L'adaptation a un moteur donne se fait
  par la seule configuration (`ENGINE_BASE_URL`, `ENGINE_API_KEY`), jamais par un paquet livre.

## Attributions

- 9 competences sont adaptees de `writing-for-agents` (Matt Pocock), MIT : termes et attribution dans
  [harness/skills/UPSTREAM-MIT-mattpocock.md](../harness/skills/UPSTREAM-MIT-mattpocock.md), ligne de pied
  dans chaque `SKILL.md` concerne.
- Les competences bureautiques (documents, tableurs, presentations) viennent d'un amont tiers dont la
  licence interdit la copie hors du service : elles ne sont PAS dans ce depot, il n'en porte que la
  RECETTE (`harness/skills-upstream.tsv`) ; le runtime du client les fournit.

## Verification (temoin)

```bash
python3 scripts/ci/provenance-guard.py   # VERT : aucun paquet d'amont ni nom de moteur
python3 scripts/ci/leak-guard.py    # VERT : aucune trace d'un parc confidentiel
```

Les deux gardes tournent en CI ([.github/workflows/ci.yml](../.github/workflows/ci.yml)). Mettre a jour
cet inventaire quand un composant ou une dependance change ; la garde reste la source de verite de la
provenance, ce document en est la lecture humaine.
