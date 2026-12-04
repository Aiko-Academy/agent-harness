# Multi-tenant : 1 client = 1 tenant

Un harnais livre a plusieurs clients regules doit ISOLER chacun : les donnees d'un client ne se
melent pas a celles d'un autre, et l'agent d'un tenant ne touche que son perimetre. C'est une
contrainte de surete, pas une commodite : un melange entre deux clients regules est une fuite.

## Le modele

- **Un tenant par client.** Chaque client = un dossier sous le repertoire des tenants
  (`HARNESS_TENANTS_DIR`, defaut `~/.claude/tenants`), avec un `tenant.json` qui declare son
  `perimetre` (les chemins qu'il peut ecrire), ses `secrets` (nommes, jamais ecrits), et son overlay
  de routage.
- **Le tenant actif** est designe par la variable `HARNESS_TENANT`. Sans elle, mode mono-tenant.
  Changer de client = changer cette variable, jamais ecrire chez le voisin.
- **L'overlay par tenant** vit en AVAL (hors de l'amont pristine, `overlay-client/`, gitignore) : il
  survit aux mises a jour du template, et la v0 pristine reste le temoin de derive.

## L'isolation qui MORD

Le hook [tenant-scope.py](../harness/hooks/tenant-scope.py) tient la frontiere a l'ecriture :
quand un tenant est actif, une ecriture (Write, Edit, NotebookEdit) hors de son `perimetre` est
refusee. **Fail closed** : tenant actif mais `tenant.json` illisible = perimetre inconnu = ecriture
refusee. Un garde qui s'ouvre quand il ne sait pas ne garde rien.

Deux frontieres, complementaires :
- **Ecriture** : le hook tenant-scope (ce fichier reste chez son tenant).
- **Execution** : le bac a sable (competence `run-in-sandbox`) isole une commande non fiable
  du reste de l'hote, donc des autres tenants.

## Les secrets, par tenant

Chaque tenant NOMME ses secrets dans `tenant.json` et les porte dans son propre `.env` (gitignore,
hors de l'amont). Aucune valeur de secret dans un fichier suivi par git ni dans la memoire. Un tenant
ne lit pas le `.env` d'un autre : son perimetre ne l'inclut pas.

## Temoin

L'isolation tient quand, tenant A actif, une ecriture dans le perimetre de B est REFUSEE et une
ecriture dans le perimetre de A PASSE. Le self-test de la pose ([scripts/install-harness.sh](../scripts/install-harness.sh))
monte deux tenants jetables et prouve les deux. Pose a cote du cas qui doit refuser un cas qui doit
passer : sinon le garde pourrait tout refuser et sembler isoler.

## Coutures a customiser (emplacements)

- Un dossier `<TENANT>/tenant.json` par client, sous `HARNESS_TENANTS_DIR`, hors de l'amont.
- `perimetre` : les chemins de donnees et de depots du client.
- `secrets` : les noms (jamais les valeurs) des secrets du client, portes par son `.env`.
- `HARNESS_TENANT` pose par la session ou le lanceur du client.

Liens : [architecture-4-plans.md](architecture/architecture-4-plans.md), la competence
`run-in-sandbox`, [CLIENT-SEAMS.md](../CLIENT-SEAMS.md).
