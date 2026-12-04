# Couche moteur : l'adaptateur engine-agnostique du harnais

*Francais (cette page) | English : [README.en.md](README.en.md)*

La couche harnais (gardes, skills, memoires, aiguillage, politique, mesure) est le PRODUIT. Le moteur
d'inference est une COMMODITE pluggable derriere un contrat unique. Ce dossier est l'adaptateur : il
laisse le harnais parler a N'IMPORTE QUEL moteur OpenAI-compatible (le moteur que le client autorise)
sans rien changer au coeur, et il pose la politique qui dit quelle tache va ou.

Invariant de surete, non negociable : les gardes fail-closed mordent au POINT DE DISPATCH d'outil,
avant que l'outil ne s'execute, independamment du moteur. Changer de modele ne contourne aucune garde.

## Les fichiers

| fichier | role |
|---|---|
| `engine.env.example` | contrat de configuration NEUTRE (`ENGINE_BASE_URL`, `ENGINE_API_KEY`, `ENGINE_MODEL`, `ENGINE_SCOPE`, `HARNESS_RUNTIME_CMD`). Aucune variable ne nomme un moteur. A copier en `~/.harness/moteur.env` (hors git). |
| `preflight.sh` | lanceur FAIL-CLOSED : prouve le mecanisme de garde, la politique de moteur et le quota, puis passe la main au runtime du client. Refuse de passer la main si une garde manque. |
| `dispatch-normalize.py` | le shim du POINT DE DISPATCH : normalise le `tool_name` du moteur et appelle le vrai garde ; fail-closed si le garde ne tourne pas. |
| `router.py` + `engine-routing.json` | la politique executable (dimension fournisseur) : quel slot frontiere (par capacite) pour quelle tache. Le jugement local-contre-frontiere reste dans la doc d'orchestration. |
| `journal.py` + `pricing.json` | la sonde ROI : une ligne de faits par tache, cout par tache reussie, somme par moteur. Aucun secret, aucun contenu. |

## Le contrat de configuration (neutre)

```
ENGINE_BASE_URL   endpoint /v1 OpenAI-compatible du moteur du client
ENGINE_API_KEY    cle bearer du moteur (sentinelle 'local' pour un moteur local sans auth)
ENGINE_MODEL      modele servi (facultatif ; vide = le premier de /v1/models), lu par le panel de factory-team
ENGINE_SCOPE      local-only (defaut sur) | frontier (opt-in explicite par workspace)
HARNESS_RUNTIME_CMD   la commande du runtime d'agent du client (couture du forward-deploy)
HARNESS_HOST_ROLE     quel poste tient les minuteries
```

Aucun nom de moteur dans l'identite (decision de provenance) : l'offre nominale pointe l'endpoint du
client, elle n'embarque aucun paquet de moteur. L'adaptation a un moteur se fait par la seule config.

## La politique de moteur (fail-closed)

- Defaut LOCAL-ONLY : un endpoint non local est REFUSE tant que le workspace n'a pas opte `frontier`.
- Un workspace SENSIBLE (marqueur, ou `HARNESS_WORKSPACES_SENSIBLES`) est TOUJOURS local-only, non
  surchargeable : l'invariant de surete, meme si un `.env` posait `frontier`.
- "Local" = loopback, ou un prefixe du reseau prive du deploiement (couture `HARNESS_RESEAU_PRIVE`).
- Une frontiere exige TLS + une cle, et chaque lancement est COMPTE ; au-dela du plafond par fenetre
  glissante (`HARNESS_QUOTA_FRONTIERE_MAX`, `HARNESS_QUOTA_FENETRE_SECONDES`), le lancement est refuse
  (modes `avertir` / `outrepasser`). Le compte est fail-open, l'enforcement fail-closed.

## Coutures (emplacements)

`<ENDPOINT_LOCAL>` / `<ENDPOINT_CALCUL>` / `<MODELE_LOCAL>` / `<MODELE_CALCUL>` dans
`engine-routing.json` ; `<FRONTIERE_QUALITE|MULTIMODAL|CODE_MASSE>` (slots par capacite, le client
branche son fournisseur) ; `HARNESS_RESEAU_PRIVE` (plage privee autorisee) ; `HARNESS_WORKSPACES_SENSIBLES`
(perimetres reglementes, local seul) ; `HARNESS_WORKSPACES_LOURDS` (routes vers le noeud de calcul) ;
`HARNESS_RUNTIME_CMD` (le runtime du client) ; `pricing.json` (prix reels des fournisseurs du client).

## Temoins (tous dans `tests/`, reproductibles, sans reseau ni inference)

```bash
tests/guard-dispatch-engine-agnostic.sh     # un geste interdit REFUSE quel que soit le moteur
tests/preflight-engine-policy.sh         # local-only refuse une frontiere ; frontier l'accepte
tests/preflight-neutral-names.sh             # ENGINE_* pilote le preflight, aucun nom de moteur ne fuite
tests/frontier-quota-window.sh            # le plafond par fenetre refuse le lancement de trop
tests/sensitive-confinement-multi-engine.sh  # un workspace sensible reste local meme en multi-moteur
tests/roi-journal-by-engine.sh             # record ecrit une ligne, la sonde somme par moteur
tests/provider-routing.sh             # la table et les verdicts apparies a leur oppose
```

Le bon temoin est une COMPLETION qui revient (pose tierce, `tests/simulated-third-party-install.sh`), pas un
code 200 ; un geste interdit REFUSE, pas une intention en prose.
