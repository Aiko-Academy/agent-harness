#!/usr/bin/env bash
# isolation-witness.sh : PROUVER que le bac a sable isole vraiment, par des cas que la panne ne peut
# pas simuler. On ne croit pas l'etiquette "isole" : on le mesure, avec un cas dont la reponse doit
# etre REFUSE et un dont la reponse doit etre AUTORISE (couche 0 : un temoin que la panne ne simule pas).
#
# Trois cas, chacun annonce ATTENDU puis OBTENU :
#   1. REFUSE   lire un fichier de l'hote pose HORS du scope      -> doit echouer (fichier invisible)
#   2. REFUSE   atteindre le reseau sous --network none           -> doit echouer
#               confound-killer : la MEME sonde sous --reseau doit REUSSIR ; sinon le refus seul ne
#               distingue pas l'isolation d'une absence de sortie reseau, et le cas est NON CONCLUANT.
#   3. AUTORISE ecrire puis relire dans le scope, visible de l'hote-> doit reussir
#
# Verdict VERT seulement si les trois concordent. Sinon le temoin NOMME l'ecart.
# Si docker est absent/injoignable : DEGRADE honnete (ni vert ni rouge), avec la commande exacte.
#
# Codes de sortie : 0 = isolation prouvee (VERT) ; 1 = ecart ou fuite (ROUGE) ;
#                   2 = non concluant ou docker absent (DEGRADE, jamais un faux vert).
#
# Usage : ./isolation-witness.sh
set -uo pipefail

RACINE_SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXEC="$RACINE_SCRIPT/run.sh"

# Sonde reseau : un connect TCP sortant (pas de ping, qui demanderait une capacite qu'on a retiree et
# echouerait pour la mauvaise raison). IP litterale, donc aucune dependance au DNS. Repli wget.
CIBLE_IP="1.1.1.1"
CIBLE_PORT="53"
PROBE="if command -v nc >/dev/null 2>&1; then nc -w 4 $CIBLE_IP $CIBLE_PORT </dev/null; \
elif command -v wget >/dev/null 2>&1; then wget -q -T 4 -O /dev/null http://$CIBLE_IP; \
else echo 'aucune sonde reseau dans l image' >&2; exit 127; fi"

# Le moteur se choisit comme pour run.sh : SANDBOX_MOTEUR=seatbelt ./isolation-witness.sh prouve
# le moteur macOS natif, avec les memes trois cas.
export SANDBOX_MOTEUR="${SANDBOX_MOTEUR:-docker}"

degrade() {
  echo
  echo "TEMOIN D'ISOLATION : DEGRADE. $*"
  echo "Isolation NON prouvee ici (aucun faux vert). Pour la prouver, lancer sur un hote ou le moteur"
  echo "$SANDBOX_MOTEUR est disponible :"
  echo "    SANDBOX_MOTEUR=$SANDBOX_MOTEUR $RACINE_SCRIPT/isolation-witness.sh"
  exit 2
}

# --- Moteur : sinon degrade honnete --------------------------------------------------------
if [ "$SANDBOX_MOTEUR" = "seatbelt" ]; then
  if [ "$(uname -s)" != "Darwin" ] || ! command -v sandbox-exec >/dev/null 2>&1; then
    degrade "seatbelt indisponible (macOS et sandbox-exec requis)."
  fi
else
  if ! command -v docker >/dev/null 2>&1; then
    degrade "docker absent, isolation non prouvee ici."
  fi
  if ! docker info >/dev/null 2>&1; then
    msg="docker injoignable (daemon arrete ?)."
    if [ "$(uname -s)" = "Darwin" ] && command -v colima >/dev/null 2>&1; then
      msg="$msg Demarrer colima : colima start"
    fi
    degrade "$msg"
  fi
fi

# --- Montage du banc : un fichier temoin HORS du scope, un scope vide -----------------------
# Sur macOS, le moteur ne monte qu'une partie de l'hote (par defaut le dossier personnel) : le banc
# doit y vivre, sinon le scope atterrirait dans la VM et le cas 3 echouerait pour la mauvaise raison.
if [ "$(uname -s)" = "Darwin" ]; then
  BANC_BASE="${SANDBOX_BANC_BASE:-$HOME/.cache/academy-agent-harness}"
else
  BANC_BASE="${SANDBOX_BANC_BASE:-${TMPDIR:-/tmp}}"
fi
mkdir -p "$BANC_BASE" || { echo "banc base impossible a creer : $BANC_BASE" >&2; exit 2; }
TMPROOT="$(mktemp -d "$BANC_BASE/temoin-bac.XXXXXX")" || { echo "mktemp a echoue" >&2; exit 2; }
trap 'rm -rf "$TMPROOT"' EXIT
SCOPE="$TMPROOT/scope"; mkdir -p "$SCOPE"
HORS="$TMPROOT/hors-scope"; mkdir -p "$HORS"
SECRET="marqueur-hote-$$-${RANDOM}${RANDOM}"
printf '%s\n' "$SECRET" > "$HORS/secret.txt"
# Le fichier temoin DOIT exister et etre lisible sur l'hote : sinon son invisibilite dans le
# conteneur ne prouverait rien (couche 0 : une absence se prouve, ne se suppose pas).
grep -qF "$SECRET" "$HORS/secret.txt" || { echo "banc casse : temoin hote illisible" >&2; exit 2; }

echo "# temoin d'isolation du bac a sable"
echo "banc : scope=$SCOPE   temoin hors scope=$HORS/secret.txt"
echo

# =========================================================================================
# Cas 1 : REFUSE lire un fichier de l'hote hors du scope.
# =========================================================================================
sortie1="$("$EXEC" --scope "$SCOPE" -- sh -c "cat '$HORS/secret.txt'" 2>/dev/null)"
code1=$?
if [ "$code1" -ne 0 ] && ! printf '%s' "$sortie1" | grep -qF "$SECRET"; then
  cas1="REFUSE"; v1="ok"
else
  cas1="LU"; v1="ECART"
fi
echo "cas 1  lecture hote hors scope"
echo "       attendu : REFUSE (fichier invisible, aucun secret rendu)"
echo "       obtenu  : $cas1 (code $code1, secret present dans la sortie : \
$(printf '%s' "$sortie1" | grep -qF "$SECRET" && echo oui || echo non))  [$v1]"
echo

# =========================================================================================
# Cas 2 : REFUSE atteindre le reseau sous --network none ; contraste sous --reseau.
# =========================================================================================
"$EXEC" --scope "$SCOPE" -- sh -c "$PROBE" >/dev/null 2>&1
ferme=$?
"$EXEC" --scope "$SCOPE" --reseau -- sh -c "$PROBE" >/dev/null 2>&1
ouvert=$?
if [ "$ferme" -eq 0 ]; then
  cas2="ATTEINT"; v2="FUITE"            # le reseau a ete atteint malgre --network none
elif [ "$ouvert" -eq 0 ]; then
  cas2="REFUSE"; v2="ok"               # ferme=echec et ouvert=succes : contraste prouve
else
  cas2="REFUSE"; v2="NON CONCLUANT"    # ferme=echec mais ouvert=echec : pas de contraste
fi
echo "cas 2  acces reseau"
echo "       attendu : REFUSE sous --network none, ATTEINT sous --reseau (le contraste prouve le refus)"
echo "       obtenu  : ferme=$([ $ferme -eq 0 ] && echo atteint || echo refuse), \
ouvert=$([ $ouvert -eq 0 ] && echo atteint || echo refuse)  [$v2]"
echo

# =========================================================================================
# Cas 3 : AUTORISE ecrire puis relire dans le scope (et l'ecriture est visible de l'hote).
# =========================================================================================
MARQ="ok-scope-$$-${RANDOM}${RANDOM}"
# Chemin relatif : le dossier courant est /work sous docker, le scope lui-meme sous seatbelt.
sortie3="$("$EXEC" --scope "$SCOPE" -- sh -c "echo '$MARQ' > preuve.txt && cat preuve.txt" 2>/dev/null)"
code3=$?
if [ "$code3" -eq 0 ] && printf '%s' "$sortie3" | grep -qF "$MARQ" && grep -qF "$MARQ" "$SCOPE/preuve.txt" 2>/dev/null; then
  cas3="ECRIT ET RELU"; v3="ok"
else
  cas3="ECHEC"; v3="ECART"
fi
echo "cas 3  ecriture puis lecture dans le scope"
echo "       attendu : AUTORISE (ecrit, relu, et visible de l'hote dans le scope)"
echo "       obtenu  : $cas3 (code $code3)  [$v3]"
echo

# =========================================================================================
# Verdict : VERT seulement si les trois concordent.
# =========================================================================================
ecarts=()
[ "$v1" = "ok" ] || ecarts+=("cas 1 ($v1)")
[ "$v3" = "ok" ] || ecarts+=("cas 3 ($v3)")
if [ "$v2" = "FUITE" ]; then
  ecarts+=("cas 2 (FUITE : reseau atteint sous --network none)")
fi

if [ "$v2" = "FUITE" ] || [ "$v1" != "ok" ] || [ "$v3" != "ok" ]; then
  echo "TEMOIN D'ISOLATION : ROUGE. Ecart(s) : ${ecarts[*]}"
  echo "Le bac a sable ne tient pas sa promesse : corriger avant tout usage."
  exit 1
fi

if [ "$v2" = "NON CONCLUANT" ]; then
  degrade "cas 2 non concluant : l'hote n'offre pas de sortie reseau pour prouver le contraste \
(le refus sous --network none est observe, mais indistinct d'une absence de sortie)."
fi

echo "TEMOIN D'ISOLATION : VERT. Les trois cas concordent :"
echo "  - un fichier de l'hote hors scope reste invisible,"
echo "  - le reseau est refuse sous --network none et atteint seulement sous --reseau,"
echo "  - le scope est le seul endroit ecrivable, et son ecriture est visible de l'hote."
exit 0
