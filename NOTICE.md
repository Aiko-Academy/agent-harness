# Notice de licence et d'attribution

## Propriete

`academy-agent-harness` est la propriete d'Aiko Academy. Les termes de distribution et d'usage se
fixent par engagement (formation, mission, deploiement client) : ce depot est le produit amont, pose
chez un client puis customise aux coutures prevues.

La licence est proprietaire : voir [LICENSE.md](LICENSE.md). Posseder une copie ne confere aucun
droit d'usage ; tout droit se concede par accord ecrit avec Aiko Academy (formation, mission,
deploiement). Ce fichier preserve les attributions amont ci-dessous.

## Composants adaptes d'un amont MIT

Certaines competences sont adaptees de `writing-for-agents` (Matt Pocock), sous licence MIT. Leur
attribution et les termes MIT sont conserves dans
[harness/skills/UPSTREAM-MIT-mattpocock.md](harness/skills/UPSTREAM-MIT-mattpocock.md). Les competences
concernees portent la ligne d'attribution en pied de leur `SKILL.md`.

Une idee de `pstack` (Lauren Tan, depot `cursor/plugins`, licence MIT) est portee dans `codebase-design`
(`RED-FLAGS.md`) ; attribution et termes MIT dans
[harness/skills/UPSTREAM-MIT-pstack.md](harness/skills/UPSTREAM-MIT-pstack.md).

## Competences amont tierces, non vendorees

Les competences bureautiques (traitement de documents, tableurs, presentations) viennent d'un amont
tiers dont la licence interdit la copie hors du service. Elles ne sont PAS dans ce depot : il n'en
porte que la RECETTE ([harness/skills-upstream.tsv](harness/skills-upstream.tsv)), et le runtime de l'agent
chez le client les fournit.

## Garantie de non-fuite

Ce produit ne contient aucune donnee confidentielle d'un parc client ou de l'instance privee dont il
est issu. Une garde automatique
([scripts/ci/leak-guard.py](scripts/ci/leak-guard.py)) le verifie en CI et refuse tout
commit qui introduirait une trace du parc.

## Garantie de provenance

L'offre nominale est engine-agnostique : elle pointe le moteur que le client autorise par son endpoint
OpenAI-compatible (contrat `ENGINE_*`), et n'embarque aucun paquet de l'amont d'un moteur ni ne nomme
un moteur dans son identite. L'inventaire est [docs/SBOM-provenance.md](docs/SBOM-provenance.md). Une
seconde garde ([scripts/ci/provenance-guard.py](scripts/ci/provenance-guard.py)) le verifie en CI.
