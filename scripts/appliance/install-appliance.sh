#!/usr/bin/env bash
# install-appliance.sh : pose (idempotente) d'une APPLIANCE LOCALE cle en main.
#
# Pour le client qui veut du cle en main : on FIGE un moteur local (version epinglee), on le VENDORISE
# (copie locale, jamais un pull a chaud), on le RENOMME sous l'identite NEUTRE du produit (le binaire,
# le manifeste, le titre, la favicon viennent du slot de marque), et on pose la couche harnais dessus.
# Le client lance un binaire qui porte le nom du PRODUIT, pas celui du moteur : `grep -r <moteur>` sur
# l'identite livree rend zero.
#
# Le moteur est une COMMODITE (EMPLACEMENT) : la recette ne connait pas de moteur precis, elle vendorise
# la SOURCE FIGEE qu'on lui donne. Un vrai moteur (un runtime d'agent local, un serveur d'inference en
# conteneur) se branche par --engine ; aucun paquet d'amont n'est dans ce depot (SBOM).
#
# Idempotent : relancable sans divergence (l'identite est regeneree, le moteur re-vendorise). L'appliance
# vit HORS git (par defaut ~/.harness/app) : rien de vendorise n'entre dans le produit.
#
# Usage :
#   install-appliance.sh --engine <dir-moteur-fige> [--engine-bin <chemin-relatif>] [--dir <app>]
#                      [--brand <brand.json>] [--version <etiquette>]
#
#   --engine       dossier SOURCE du moteur, deja fige (version epinglee). PAS une spec de registre,
#                  PAS "npx -y" : l'appliance n'embarque pas de pull a chaud.
#   --engine-bin   entrypoint du moteur, relatif a sa racine (defaut bin/run).
#   --dir          ou poser l'appliance (defaut ~/.harness/app, hors git).
#   --brand        slot de marque (defaut harness/brand/brand.json). Un client pose le sien.
#   --version      etiquette de version figee a graver (defaut : lue de engine/.version, sinon 'figee').
set -euo pipefail

RACINE="$(cd "$(dirname "$0")/../.." && pwd)"
APP="${HARNESS_APPLIANCE_DIR:-$HOME/.harness/app}"
ENGINE_SRC="${HARNESS_APPLIANCE_ENGINE:-}"
ENGINE_BIN="bin/run"
BRAND="$RACINE/harness/brand/brand.json"
VERSION=""
die() { printf 'APPLIANCE REFUSE: %s\n' "$1" >&2; exit 1; }
say() { printf '### %s\n' "$1" >&2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --engine) ENGINE_SRC="${2:?}"; shift 2 ;;
    --engine-bin) ENGINE_BIN="${2:?}"; shift 2 ;;
    --dir) APP="${2:?}"; shift 2 ;;
    --brand) BRAND="${2:?}"; shift 2 ;;
    --version) VERSION="${2:?}"; shift 2 ;;
    *) die "argument inconnu: $1" ;;
  esac
done

[ -n "$ENGINE_SRC" ] || die "moteur a figer non fourni (--engine <dir>, EMPLACEMENT)"
case "$ENGINE_SRC" in
  *" "*|npx*|npm:*|@*/*) die "le moteur doit etre une SOURCE FIGEE (un dossier), pas une spec de registre ni un pull a chaud: $ENGINE_SRC" ;;
esac
[ -d "$ENGINE_SRC" ] || die "source du moteur introuvable (dossier): $ENGINE_SRC"
[ -f "$ENGINE_SRC/$ENGINE_BIN" ] || die "entrypoint du moteur absent: $ENGINE_SRC/$ENGINE_BIN (--engine-bin)"
[ -r "$BRAND" ] || die "slot de marque introuvable: $BRAND"

# Lire le slot de marque (JSON) : nom, bin, titre, favicon. Aucun nom de moteur ici (couche 0).
lire() { python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1])).get(sys.argv[2],""))' "$BRAND" "$1"; }
NOM="$(lire nom)"; NOM_COURT="$(lire nom_court)"; BIN="$(lire bin)"; TITRE="$(lire titre)"; FAVICON="$(lire favicon)"
[ -n "$NOM" ] && [ -n "$BIN" ] && [ -n "$TITRE" ] || die "slot de marque incomplet (nom, bin, titre requis)"
# slug du paquet : minuscules, non-alphanum -> tiret (identite neutre, jamais un nom de moteur).
SLUG="$(printf '%s' "$NOM" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//; s/-$//')"

say "appliance $NOM -> $APP"
mkdir -p "$APP/bin" "$APP/vendor"

# 1. VENDORISER le moteur fige dans un dossier NEUTRE (vendor/engine), jamais sous son nom d'amont.
say "vendorise le moteur fige (copie locale, pas de pull a chaud)"
rm -rf "$APP/vendor/engine"
mkdir -p "$APP/vendor/engine"
cp -R "$ENGINE_SRC/." "$APP/vendor/engine/"
[ -n "$VERSION" ] || VERSION="$( [ -f "$APP/vendor/engine/.version" ] && cat "$APP/vendor/engine/.version" || echo figee )"
printf '%s\n' "$VERSION" > "$APP/vendor/engine.version"

# 2. IDENTITE NEUTRE : package.json, brand, manifeste, favicon. Aucun nom de moteur.
say "identite neutre (nom=$NOM, bin=$BIN)"
cp "$BRAND" "$APP/brand.json"
[ -f "$(dirname "$BRAND")/$FAVICON" ] && cp "$(dirname "$BRAND")/$FAVICON" "$APP/$FAVICON" || true
python3 -I - "$APP/package.json" "$SLUG" "$NOM" "$VERSION" <<'PY'
import json, sys
path, slug, nom, ver = sys.argv[1:5]
json.dump({"name": slug, "productName": nom, "private": True, "version": "0.0.0",
           "description": "Appliance locale cle en main (couche harnais + moteur fige, identite neutre).",
           "engineVersionFrozen": ver, "bin": {}}, open(path, "w"), ensure_ascii=False, indent=2)
open(path, "a").write("\n")
PY
python3 -I - "$APP/manifest.webmanifest" "$NOM" "$NOM_COURT" "$FAVICON" <<'PY'
import json, sys
path, nom, court, fav = sys.argv[1:5]
json.dump({"name": nom, "short_name": court or nom, "icons": [{"src": fav, "type": "image/svg+xml"}]},
          open(path, "w"), ensure_ascii=False, indent=2)
open(path, "a").write("\n")
PY

# 3. POSER la couche harnais dans l'appliance (moteur + gardes + competences).
say "couche harnais dans l'appliance"
rm -rf "$APP/harnais-moteur"
cp -R "$RACINE/harness/engine" "$APP/harnais-moteur"
HARNESS_RUNTIME_DIR="$APP/runtime" bash "$RACINE/scripts/install-harness.sh" --execute >/dev/null 2>&1 \
  || say "pose de la couche harnais : self-test a signaler (relancer install-harness.sh pour le detail)"

# 4. LANCEUR renomme : porte le nom du PRODUIT, appelle le moteur par son chemin NEUTRE vendorise, via
#    le preflight (gardes prouvees avant de passer la main). Aucun nom de moteur dans ce fichier.
say "lanceur bin/$BIN (identite neutre)"
cat > "$APP/bin/$BIN" <<LAUNCH
#!/usr/bin/env bash
# $NOM, appliance locale. Lance le moteur fige et vendorise sous l'identite du produit, gardes au
# dispatch. Genere par install-appliance.sh ; ne pas editer a la main.
set -euo pipefail
ICI="\$(cd "\$(dirname "\$0")/.." && pwd)"
export HARNESS_HOME="\${HARNESS_HOME:-\$ICI/home}"
export HARNESS_HOOKS_DIR="\${HARNESS_HOOKS_DIR:-\$ICI/runtime/hooks}"
export HARNESS_RUNTIME_CMD="\${HARNESS_RUNTIME_CMD:-\$ICI/vendor/engine/$ENGINE_BIN}"
exec "\$ICI/harnais-moteur/preflight.sh" "\$@"
LAUNCH
chmod +x "$APP/bin/$BIN"

# Un home d'appliance par defaut (moteur local souverain) si absent : l'installateur y pose la vraie cle.
mkdir -p "$APP/home/workspaces"
[ -f "$APP/home/moteur.env" ] || cat > "$APP/home/moteur.env" <<ENV
HARNESS_HOST_ROLE=appliance
ENGINE_BASE_URL=http://127.0.0.1:11434/v1
ENGINE_API_KEY=local
ENGINE_SCOPE=local-only
ENV

say "POSE OK : appliance $NOM en $APP (moteur fige $VERSION). Lancer : $APP/bin/$BIN <workspace.yml>"
