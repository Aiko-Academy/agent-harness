# Appliance locale (option cle en main)

*Francais (cette page) | English : [appliance-local.en.md](appliance-local.en.md)*

L'offre NOMINALE pose la couche harnais sur le moteur que le client autorise, par son endpoint
OpenAI-compatible, sans embarquer de moteur ([INSTALL-FORWARD-DEPLOY.md](INSTALL-FORWARD-DEPLOY.md)). L'offre
APPLIANCE est l'alternative cle en main : pour le client qui veut tout, moteur compris, sur ses machines,
sans rien tirer du reseau. C'est une offre SEPAREE, avec sa propre garantie de provenance.

## Le principe (figer, vendoriser, renommer)

Trois gestes, dans l'ordre :

1. **Figer** un moteur local a une version epinglee (jamais un pull a chaud `npx -y` : l'appliance ne
   depend pas du reseau au lancement, et la version ne derive pas sous les pieds du client).
2. **Vendoriser** ce moteur fige dans l'appliance (une copie locale, dans un dossier NEUTRE
   `vendor/engine`, jamais sous le nom d'amont du moteur).
3. **Renommer** sous l'identite neutre du produit : le binaire que le client lance porte le nom du
   PRODUIT (slot de marque), le manifeste, le titre et la favicon aussi. Le client ne voit jamais le nom
   du moteur.

Le moteur reste une COMMODITE (un EMPLACEMENT) : la recette ne connait aucun moteur precis, elle
vendorise la source figee qu'on lui donne. Les moteurs locaux souverains conviennent : un runtime
d'agent local epingle, ou un serveur d'inference en conteneur (image a provenance propre, sans paquet
d'amont de moteur). Aucun paquet de moteur n'est dans ce depot (voir [SBOM-provenance.md](SBOM-provenance.md)).

## Poser l'appliance

```bash
./scripts/appliance/install-appliance.sh \
  --engine /chemin/vers/le/moteur-fige \      # source FIGEE (un dossier), pas une spec de registre
  --engine-bin bin/run \                        # entrypoint du moteur, relatif a sa racine
  --dir ~/.harness/app \                        # ou poser (hors git)
  --brand harness/brand/brand.json             # slot de marque (le client pose le sien)
```

La recette : vendorise le moteur fige dans `vendor/engine`, genere l'identite neutre (package.json,
manifeste, favicon, lanceur `bin/<produit>`) depuis le slot de marque, pose la couche harnais (moteur +
gardes + competences), et grave la version figee. Idempotente : relancable sans divergence. L'appliance
vit HORS git (par defaut `~/.harness/app`) : rien de vendorise n'entre dans le produit.

Le client lance ensuite l'appliance par le binaire au nom du produit, qui prouve les gardes avant de
passer la main au moteur :

```bash
~/.harness/app/bin/<produit> <workspace>.cordis.yml
```

## Marque (slot white-label)

Le lanceur, le titre, la favicon et le nom du paquet viennent du slot
[harness/brand/brand.json](../harness/brand/brand.json). Le defaut est NEUTRE (aucun nom de moteur,
aucun nom de personne, aucun projet confidentiel). Un deploiement rebrande en posant SON `brand.json`
(`--brand`), sans toucher le coeur.

## Garantie de provenance

L'IDENTITE livree ne nomme aucun moteur : `grep -ri <moteur>` sur ce que le client voit et lance (le
lanceur, le manifeste, le paquet, la marque, la couche harnais) rend ZERO. Le moteur vendorise, lui,
garde sa provenance dans ses propres fichiers (`vendor/engine`), ce qui est normal et hors de
l'identite ; c'est le renommage qui fait que le client ne la voit jamais.

Temoin : [../tests/appliance-neutral-identity.sh](../tests/appliance-neutral-identity.sh). Il construit
une appliance contre un moteur qui PORTE une provenance, et prouve que l'identite livree n'en porte
aucune (et que le renommage fait un vrai travail : le moteur vendorise, lui, la porte bien).

## Extension VS Code (onglets natifs, option)

Le client qui travaille dans VS Code pose en plus l'extension
[harness/vscode/](../harness/vscode/) : une icone dans le bandeau, un onglet d'editeur natif par session
(un `WebviewPanel` qui rend la coque servie). Engine-agnostique, marque par le meme slot, commande du
serveur par configuration. Voir son propre README.
