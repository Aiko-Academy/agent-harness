#!/usr/bin/env bash
# run.sh : lancer une commande NON FIABLE dans un conteneur isole et durci, sans toucher l'hote.
#
# Le bac a sable applique, par defaut :
#   --network none                      aucun reseau (ouvrir explicitement par --reseau)
#   --read-only                         racine en lecture seule
#   --user <uid de l'appelant>          jamais root (uid non privilegie, pas de droppings root)
#   --cap-drop ALL                      aucune capacite Linux
#   --security-opt no-new-privileges    pas d'escalade par un binaire suid
#   --memory / --pids-limit / --cpus    bornes de ressources (anti deni de service)
#   --tmpfs /tmp                        scratch ephemere, non executable, efface a la sortie
# SEUL le dossier --scope est monte en ecriture (sur /work) ; rien d'autre de l'hote n'est visible.
#
# Usage :
#   run.sh --scope <dossier> [options] -- <commande...>
#   run.sh --scope /chemin/tmp -- sh -c 'echo bonjour > note.txt && cat note.txt'
#   run.sh --scope /chemin/tmp --reseau -- sh -c 'wget -qO- http://1.1.1.1'
#   run.sh --scope /chemin/tmp --constat -- sh -c 'true'   # affiche le constat, n'execute pas
#
# Options :
#   --scope <dir>   dossier de travail monte en ecriture sur /work (REQUIS, cree si absent)
#   --reseau        ouvre le reseau (defaut : --network none)
#   --memory <v>    plafond memoire       (defaut 512m, env SANDBOX_MEMORY)
#   --pids <n>      plafond de processus  (defaut 256,  env SANDBOX_PIDS)
#   --cpus <v>      plafond CPU           (defaut 1,    env SANDBOX_CPUS)
#   --image <ref>   image a utiliser      (defaut academy-agent-sandbox:local, env SANDBOX_IMAGE)
#   --user <spec>   uid:gid du process    (defaut l'appelant non root, env SANDBOX_USER)
#   --constat       affiche le constat et la commande docker, puis s'arrete (n'execute rien)
#   --rebuild       reconstruit l'image avant d'executer
#   --moteur <m>    docker (defaut) ou seatbelt (env SANDBOX_MOTEUR) : voir plus bas
#   --lecture <dir> seatbelt : dossier de l'hote ouvert en LECTURE seule (repetable), pour un binaire
#                   range hors du scope
#   --stdin         garde l'entree standard ouverte (un serveur MCP parle par elle) ; fermee sinon
#
# Moteur seatbelt (macOS, `sandbox-exec`). Un conteneur Linux n'execute pas un binaire macOS : un
# outil tiers livre pour macOS (mesure du 2026-10-25, sept CLI) tournait alors SANS
# isolement, avec les droits de l'utilisateur, sur une machine qui porte des cles. Ce moteur applique :
#   aucun reseau (sauf --reseau) ; aucune lecture de CONTENU sous /Users, /Volumes, /private/tmp,
#   /private/var/tmp, /private/var/folders (les noms restent visibles, pas les donnees) ; aucune
#   ecriture hors du scope ; pas d'acces au trousseau ; environnement VIDE (les variables du shell
#   appelant peuvent porter des secrets) ; HOME et TMPDIR dans le scope ; dossier courant = le scope.
# Il ne borne NI memoire NI processus NI CPU, et partage le noyau et l'utilisateur de l'hote : c'est
# une frontiere de fichiers et de reseau, pas une machine a part. Le constat le dit.
#
# Sortie : un CONSTAT (moteur, image, scope, bornes) sur stderr, puis la commande executee rend SON
# code de sortie. Le stdout reste celui du conteneur, pour qu'un appelant le lise proprement.
# Si le moteur docker est absent ou injoignable : message clair et code non nul, JAMAIS un faux succes.
set -uo pipefail

RACINE_SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

IMAGE="${SANDBOX_IMAGE:-academy-agent-sandbox:local}"
MEMORY="${SANDBOX_MEMORY:-512m}"
PIDS="${SANDBOX_PIDS:-256}"
CPUS="${SANDBOX_CPUS:-1}"
USER_SPEC="${SANDBOX_USER:-}"
RESEAU=0
CONSTAT=0
REBUILD=0
SCOPE=""
CMD=()
MOTEUR="${SANDBOX_MOTEUR:-docker}"
LECTURES=()
STDIN=0

# --- Arguments -----------------------------------------------------------------------------
while [ $# -gt 0 ]; do
  case "$1" in
    --scope)   SCOPE="${2:-}"; shift 2 ;;
    --reseau)  RESEAU=1; shift ;;
    --memory)  MEMORY="${2:-}"; shift 2 ;;
    --pids)    PIDS="${2:-}"; shift 2 ;;
    --cpus)    CPUS="${2:-}"; shift 2 ;;
    --image)   IMAGE="${2:-}"; shift 2 ;;
    --user)    USER_SPEC="${2:-}"; shift 2 ;;
    --constat) CONSTAT=1; shift ;;
    --rebuild) REBUILD=1; shift ;;
    --moteur)  MOTEUR="${2:-}"; shift 2 ;;
    --lecture) LECTURES+=( "${2:-}" ); shift 2 ;;
    --stdin)   STDIN=1; shift ;;
    --)        shift; CMD=( "$@" ); break ;;
    -h|--help) grep '^#' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "run.sh : option inconnue '$1' (voir --help)" >&2; exit 2 ;;
  esac
done

err() { echo "run.sh : $*" >&2; }

# --- Scope : requis, cree si absent, jamais une racine sensible -----------------------------
[ -n "$SCOPE" ] || { err "il manque --scope <dossier> (le seul dossier monte en ecriture)"; exit 2; }
[ "${#CMD[@]}" -gt 0 ] || { err "il manque la commande apres '--'"; exit 2; }
mkdir -p "$SCOPE" 2>/dev/null || { err "scope impossible a creer : $SCOPE"; exit 2; }
SCOPE_ABS="$(cd "$SCOPE" && pwd -P)" || { err "scope illisible : $SCOPE"; exit 2; }
case "$SCOPE_ABS" in
  / | "$HOME" | "$HOME"/ )
    err "refus de monter un dossier sensible comme scope : $SCOPE_ABS (choisir un tmp dedie)"; exit 2 ;;
esac

case "$MOTEUR" in
  docker|seatbelt) : ;;
  *) err "moteur inconnu '$MOTEUR' (docker ou seatbelt)"; exit 2 ;;
esac

# --- Moteur seatbelt : macOS natif, frontiere de fichiers et de reseau ----------------------
if [ "$MOTEUR" = "seatbelt" ]; then
  [ "$(uname -s)" = "Darwin" ] || { err "le moteur seatbelt n'existe que sur macOS"; exit 3; }
  command -v sandbox-exec >/dev/null 2>&1 || { err "sandbox-exec introuvable : isolement impossible ici"; exit 3; }
  # Un chemin entre guillemets dans le profil : un guillemet ou une barre oblique inverse dans le
  # chemin casserait la regle, ou en ajouterait une. Refuser plutot que d'echapper.
  for chemin in "$SCOPE_ABS" "${LECTURES[@]+"${LECTURES[@]}"}"; do
    case "$chemin" in *'"'*|*'\'*) err "chemin refuse dans un profil seatbelt : $chemin"; exit 2 ;; esac
  done
  LECTURES_ABS=()
  for l in "${LECTURES[@]+"${LECTURES[@]}"}"; do
    a="$(cd "$l" 2>/dev/null && pwd -P)" || { err "--lecture illisible : $l"; exit 2; }
    case "$a" in / | "$HOME" | "$HOME"/ | /Users | /Users/ ) err "refus d'ouvrir en lecture un dossier sensible : $a"; exit 2 ;; esac
    LECTURES_ABS+=( "$a" )
  done
  mkdir -p "$SCOPE_ABS/.tmp"
  # Le DERNIER match gagne : on ferme large, puis on rouvre le strict necessaire.
  PROFIL="(version 1)
(allow default)
$([ "$RESEAU" = 1 ] || echo '(deny network*)')
(deny file-read* (subpath \"/Users\") (subpath \"/Volumes\") (subpath \"/private/tmp\") (subpath \"/private/var/tmp\") (subpath \"/private/var/folders\"))
(allow file-read-metadata)
(deny file-write* (subpath \"/\"))
(allow file-write* (literal \"/dev/null\") (literal \"/dev/zero\") (literal \"/dev/dtracehelper\") (regex #\"^/dev/tty\") (regex #\"^/dev/fd/\"))
(deny mach-lookup (global-name \"com.apple.SecurityServer\") (global-name \"com.apple.securityd.xpc\") (global-name \"com.apple.secd\") (global-name \"com.apple.security.agent\"))
(allow file-read* file-write* (subpath \"$SCOPE_ABS\"))"
  for a in "${LECTURES_ABS[@]+"${LECTURES_ABS[@]}"}"; do PROFIL="$PROFIL
(allow file-read* (subpath \"$a\"))"; done
  {
    echo "# bac a sable : constat"
    echo "moteur    : seatbelt (sandbox-exec, macOS $(sw_vers -productVersion 2>/dev/null))"
    echo "scope (rw): $SCOPE_ABS  (dossier courant, HOME et TMPDIR)"
    echo "lecture   : ${LECTURES_ABS[*]:-aucun dossier en plus}"
    echo "reseau    : $([ "$RESEAU" = 1 ] && echo 'OUVERT (--reseau)' || echo 'AUCUN (deny network*)')"
    echo "fermes    : contenu sous /Users /Volumes /private/tmp /private/var/tmp /private/var/folders ; ecriture hors scope ; trousseau"
    echo "env       : vide (PATH systeme, HOME et TMPDIR dans le scope)   stdin : $([ "$STDIN" = 1 ] && echo ouvert || echo ferme)"
    echo "bornes    : AUCUNE (ni memoire, ni processus, ni CPU) ; noyau et utilisateur de l'hote partages"
  } >&2
  if [ "$CONSTAT" = 1 ]; then printf '%s\n' "$PROFIL" >&2; err "constat seul (--constat) : rien n'a ete execute."; exit 0; fi
  cd "$SCOPE_ABS" || { err "scope inaccessible : $SCOPE_ABS"; exit 2; }
  LANCE=( sandbox-exec -p "$PROFIL" /usr/bin/env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$SCOPE_ABS" TMPDIR="$SCOPE_ABS/.tmp" LANG=en_US.UTF-8 "${CMD[@]}" )
  if [ "$STDIN" = 1 ]; then "${LANCE[@]}"; else "${LANCE[@]}" </dev/null; fi
  code=$?
  err "sortie du bac : code $code"
  exit "$code"
fi

# Sur macOS, le moteur tourne dans une machine virtuelle (colima) qui ne monte qu'une partie de
# l'hote (par defaut, le dossier personnel). Un scope hors de ces montages atterrit dans la VM et
# n'est PAS visible de l'hote. On le signale sans bloquer : la liste des montages depend du poste.
if [ "$(uname -s)" = "Darwin" ]; then
  case "$SCOPE_ABS" in
    "$HOME"/*) : ;;
    *) err "NOTE (macOS) : scope '$SCOPE_ABS' hors du dossier personnel ; sous les montages par"
       err "       defaut du moteur, les ecritures resteront dans la VM et ne reviendront pas sur"
       err "       l'hote. Placer le scope sous $HOME pour qu'il soit visible de l'hote." ;;
  esac
fi

# --- Utilisateur non root ------------------------------------------------------------------
# Par defaut, l'uid de l'appelant : non root, et les fichiers crees dans le scope lui appartiennent
# (pas de droppings root). Si l'appelant EST root, on retombe sur l'utilisateur non root de l'image.
if [ -z "$USER_SPEC" ]; then
  uid="$(id -u)"; gid="$(id -g)"
  if [ "$uid" = "0" ]; then
    USER_SPEC="10001:10001"
    err "NOTE : appelant root ; le process tournera en $USER_SPEC (non root). Si l'ecriture dans le"
    err "       scope echoue, relancer l'executer en utilisateur non root."
  else
    USER_SPEC="$uid:$gid"
  fi
fi

if [ "$RESEAU" = 1 ]; then NET="bridge"; else NET="none"; fi

# --- Detection du moteur docker ------------------------------------------------------------
# Un bac a sable sans moteur ne doit JAMAIS rendre un faux succes : message clair, code non nul.
moteur_pret() {
  if ! command -v docker >/dev/null 2>&1; then
    err "moteur docker absent (commande 'docker' introuvable)."
    case "$(uname -s)" in
      Darwin) err "sur macOS, installer et demarrer colima : brew install colima docker && colima start" ;;
      *)      err "installer docker, puis demarrer le service (ex. sudo systemctl start docker)" ;;
    esac
    return 3
  fi
  if ! docker info >/dev/null 2>&1; then
    err "moteur docker present mais injoignable (daemon arrete ?)."
    if [ "$(uname -s)" = "Darwin" ] && command -v colima >/dev/null 2>&1; then
      err "demarrer la machine colima : colima start"
    else
      err "demarrer le daemon docker (ex. sudo systemctl start docker)"
    fi
    return 3
  fi
  return 0
}

# --- Image : construite a la demande -------------------------------------------------------
image_prete() {
  if [ "$REBUILD" = 1 ] || ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    if [ "$CONSTAT" = 1 ]; then
      err "image '$IMAGE' : ABSENTE -> serait construite depuis $RACINE_SCRIPT/Dockerfile"
      return 0
    fi
    err "image '$IMAGE' absente ou --rebuild : construction depuis $RACINE_SCRIPT/Dockerfile ..."
    if ! docker build -t "$IMAGE" "$RACINE_SCRIPT" >&2; then
      err "echec de construction de l'image"; return 4
    fi
  fi
  return 0
}

# --- Assemblage de la commande durcie ------------------------------------------------------
DOCKER_ARGS=(
  run --rm --init $([ "$STDIN" = 1 ] && echo -i)
  --network "$NET"
  --read-only
  --user "$USER_SPEC"
  --cap-drop ALL
  --security-opt no-new-privileges
  --memory "$MEMORY" --memory-swap "$MEMORY"
  --pids-limit "$PIDS"
  --cpus "$CPUS"
  --tmpfs /tmp:rw,nosuid,nodev,noexec,size=64m
  --workdir /work
  -v "$SCOPE_ABS:/work:rw"
  "$IMAGE"
  "${CMD[@]}"
)

# --- Constat -------------------------------------------------------------------------------
{
  echo "# bac a sable : constat"
  echo "moteur    : docker ($(uname -s))"
  echo "image     : $IMAGE"
  echo "scope (rw): $SCOPE_ABS  -> /work"
  echo "reseau    : $([ "$RESEAU" = 1 ] && echo 'OUVERT (--reseau)' || echo 'AUCUN (--network none)')"
  echo "user      : $USER_SPEC   capacites: cap-drop ALL   no-new-privileges"
  echo "bornes    : memoire $MEMORY   pids $PIDS   cpus $CPUS   /tmp tmpfs 64m noexec"
  echo "commande  : docker ${DOCKER_ARGS[*]}"
} >&2

if ! moteur_pret; then exit 3; fi
if ! image_prete; then exit 4; fi

if [ "$CONSTAT" = 1 ]; then
  err "constat seul (--constat) : rien n'a ete execute."
  exit 0
fi

# --- Execution -----------------------------------------------------------------------------
# stdin ferme : une commande qui lirait l'entree ne bloque pas le bac a sable (couche 0). --stdin
# l'ouvre, pour un serveur MCP qui parle par elle.
if [ "$STDIN" = 1 ]; then docker "${DOCKER_ARGS[@]}"; else docker "${DOCKER_ARGS[@]}" </dev/null; fi
code=$?
err "sortie du bac : code $code"
exit "$code"
