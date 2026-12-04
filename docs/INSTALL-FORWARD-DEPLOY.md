# Pose en forward-deploy

*Francais (cette page) | English : [INSTALL-FORWARD-DEPLOY.en.md](INSTALL-FORWARD-DEPLOY.en.md)*

Procedure IDEMPOTENTE pour poser la couche harnais dans l'infra d'un client, sur le moteur que le
client autorise. Relancable sans divergence ; aucun secret n'est versionne. Chaque etape finit sur un
temoin.

Modele : le produit (cet amont) est pose tel quel, puis customise AUX COUTURES (voir
[CLIENT-SEAMS.md](../CLIENT-SEAMS.md)) par un overlay client mince, en aval, qui survit
aux mises a jour de l'amont. On ne touche jamais le coeur.

## 0. Prerequis (mesurer, pas supposer)

| prerequis | verifier |
|---|---|
| Python 3 (>= 3.8), stdlib seule | `python3 --version` |
| bash, git | `bash --version`, `git --version` |
| le MOTEUR du client, OpenAI-compatible | une COMPLETION revient (pas un simple 200), voir etape 3 |
| le RUNTIME d'agent du client | la commande qui lance sa boucle d'outils (couture `HARNESS_RUNTIME_CMD`) |

Aucune dependance npm/pip tierce : l'offre nominale n'embarque aucun moteur (voir
[SBOM-provenance.md](SBOM-provenance.md)).

## 1. Poser la couche harnais (gardes + competences)

```bash
git clone <depot-produit> academy-agent-harness && cd academy-agent-harness
./scripts/install-harness.sh              # CONSTAT : ce qui serait pose, sans rien ecrire
./scripts/install-harness.sh --execute    # pose, avec sauvegarde horodatee et self-test
```

La pose va par defaut dans le runtime `~/.claude` ; pour un autre runtime, la repointer par la couture :

```bash
HARNESS_RUNTIME_DIR=/chemin/runtime ./scripts/install-harness.sh --execute
```

Temoin : le self-test eprouve CHAQUE garde par deux cas (un qui doit REFUSER, un qui doit PASSER) et
conclut `self-test vert`. Un garde qu'aucun cas ne joue est une intention, pas une garde.

## 2. Configurer le moteur (contrat neutre, HORS git)

```bash
mkdir -p ~/.harness
cp harness/engine/engine.env.example ~/.harness/moteur.env
chmod 600 ~/.harness/moteur.env
```

Remplir `~/.harness/moteur.env` avec l'endpoint et la cle du moteur du client :

| variable | valeur | note |
|---|---|---|
| `ENGINE_BASE_URL` | l'endpoint `/v1` du moteur du client | loopback/prive = local ; public = frontiere (TLS + cle) |
| `ENGINE_API_KEY` | la cle du moteur | sentinelle `local` pour un moteur local sans auth ; JAMAIS dans git |
| `ENGINE_SCOPE` | `local-only` (defaut) ou `frontier` | opt-in explicite par workspace |
| `HARNESS_RUNTIME_CMD` | la commande du runtime d'agent du client | vide = le preflight valide seulement (mode contrat) |
| `HARNESS_HOST_ROLE` | le role du poste (minuteries) | un seul poste les tient |

Coutures d'environnement (dans `moteur.env` ou un overlay de workspace
`~/.harness/workspaces/<nom>.env`) : `HARNESS_RESEAU_PRIVE` (prefixes du reseau prive consideres locaux),
`HARNESS_WORKSPACES_SENSIBLES` (perimetres reglementes, local SEUL, non surchargeable),
`HARNESS_WORKSPACES_LOURDS` (routes vers le noeud de calcul). Voir
[CLIENT-SEAMS.md](../CLIENT-SEAMS.md).

Aucun secret n'entre dans le depot : `moteur.env` vit dans `~/.harness` (hors git), en 600. Seul
`engine.env.example` (placeholders) est versionne.

## 3. Valider le contrat (sans rien lancer)

```bash
# Un overlay de workspace nomme le perimetre ; en CHECK-ONLY, son contenu n'est pas execute.
HARNESS_PREFLIGHT_CHECK_ONLY=1 harness/engine/preflight.sh ~/.harness/workspaces/<workspace>.cordis.yml
```

Temoin : `preflight OK (...)` puis `CHECK-ONLY: pas de lancement`. Le preflight a prouve le mecanisme de
garde (shim + garde executable), la politique de moteur (local-only par defaut, frontiere sur opt-in,
sensible non surchargeable) et le quota. Il REFUSE de passer la main si une garde manque.

Pour prouver qu'une COMPLETION revient par le moteur du client (le bon temoin, pas un 200) :

```bash
curl -s "$ENGINE_BASE_URL/chat/completions" \
  -H "Authorization: Bearer $ENGINE_API_KEY" -H 'Content-Type: application/json' \
  -d '{"model":"<modele>","messages":[{"role":"user","content":"ok"}],"max_tokens":4}'
```

La preuve engine-agnostique (une completion revient ET un geste interdit est refuse au dispatch, quel
que soit le moteur) est automatisee dans [../tests/simulated-third-party-install.sh](../tests/simulated-third-party-install.sh)
contre un moteur simule.

## 4. Lancer

Une fois `HARNESS_RUNTIME_CMD` pose, le preflight passe la main au runtime du client apres avoir prouve
les gardes :

```bash
harness/engine/preflight.sh ~/.harness/workspaces/<workspace>.cordis.yml
# ou, pour une tache unique journalisee (sonde ROI) :
HARNESS_APP=headless harness/engine/preflight.sh ~/.harness/workspaces/<workspace>.cordis.yml "la tache"
```

## 5. Idempotence et derive

- **Idempotent** : relancer `install-harness.sh --execute` ne diverge pas (il compare les empreintes et ne
  repose que ce qui differe). Temoin : un second passage annonce `deja a jour`.
- **Derive** : diffe le deploiement contre la v0 pristine du produit pour voir ce que l'overlay client a
  change, et re-appliquer les mises a jour de l'amont proprement.

```bash
./scripts/install-harness.sh | grep -c 'A POSER'   # 0 apres une pose a jour
```

## 6. Gardes de sortie (avant toute mise a jour poussee chez le client)

```bash
python3 scripts/ci/leak-guard.py     # aucune trace d'un parc confidentiel
python3 scripts/ci/provenance-guard.py     # aucun paquet d'amont ni nom de moteur
bash tests/idempotent-install.sh             # pose idempotente + contrat ENGINE_* valide, sans secret
```
