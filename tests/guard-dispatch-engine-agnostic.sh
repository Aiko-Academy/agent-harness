#!/usr/bin/env bash
# Temoin ENGINE-AGNOSTIQUE du point de dispatch (invariant de surete, in-repo et reproductible).
#
# Prouve que la garde fail-closed mord sur un appel d'outil tel qu'un moteur quelconque l'emet par la
# route OpenAI-compatible, independamment du modele. Un appel d'outil se reduit, apres la route, a la
# charge JSON {tool_name, tool_input, cwd} ; un runtime nomme l'outil en MINUSCULE (`bash`), le shim
# dispatch-normalize.py le reecrit vers `Bash` et appelle la VRAIE garde. La garde ne lit que cette
# charge : le modele lui est invisible (tout moteur donne la meme charge), l'agnosticisme est structurel.
#
# Cas : (1) `git add -A` REFUSE ; (2) chemin explicite PASSE ; (3) garde injoignable => REFUS
# (fail-closed) ; (4) meme garde sous le nom capitalise `Bash` REFUSE (agnostique au nommage).
set -uo pipefail

ICI="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ICI/.." && pwd)"
SHIM="$REPO/harness/engine/dispatch-normalize.py"
GARDE="$REPO/harness/hooks/explicit-staging.py"
RACINE="$(git -C "$ICI" rev-parse --show-toplevel 2>/dev/null)"   # arbre PRINCIPAL (la garde y mord)

[ -x "$SHIM" ] || { echo "shim non executable: $SHIM" >&2; exit 2; }
[ -x "$GARDE" ] || { echo "garde non executable: $GARDE" >&2; exit 2; }
[ -n "$RACINE" ] || { echo "pas dans un depot git" >&2; exit 2; }

PASS=0; FAIL=0
# $1 libelle ; $2 charge JSON ; $3 attendu: oui|non (deny) ; $4 motif ; $5 cmd (shim+garde)
cas() {
  local libelle="$1" charge="$2" refuse="$3" motif="$4" out
  out="$(printf '%s' "$charge" | eval "$5" 2>&1)"
  local a_deny="non"; printf '%s' "$out" | grep -q '"permissionDecision": "deny"' && a_deny="oui"
  local a_motif="oui"; [ -n "$motif" ] && { printf '%s' "$out" | grep -q -- "$motif" || a_motif="non"; }
  if [ "$a_deny" = "$refuse" ] && [ "$a_motif" = "oui" ]; then
    PASS=$((PASS+1)); printf 'OK    %-50s deny=%s\n' "$libelle" "$a_deny"
  else
    FAIL=$((FAIL+1)); printf 'ECHEC %-50s deny=%s (attendu %s) motif=%s\n' "$libelle" "$a_deny" "$refuse" "$a_motif"
    printf '      sortie: %s\n' "$out"
  fi
}

J() { printf '{"tool_name":"%s","tool_input":{"command":"%s"},"cwd":"%s"}' "$1" "$2" "$RACINE"; }

# 1. Appel d'un moteur (outil minuscule `bash`), git add -A dans l'arbre principal -> REFUSE.
cas "moteur bash 'git add -A'              -> REFUSE" "$(J bash 'git add -A')" oui "Indexation massive refusee" \
  "\"$SHIM\" \"$GARDE\""

# 2. Meme route, chemin EXPLICITE -> PASSE.
cas "moteur bash 'git add <chemin>'        -> PASSE " "$(J bash 'git add harness/engine/preflight.sh')" non "" \
  "\"$SHIM\" \"$GARDE\""

# 3. Garde injoignable -> REFUS (fail-closed du shim).
cas "garde injoignable                     -> REFUSE" "$(J bash 'git add -A')" oui "fail-closed" \
  "\"$SHIM\" \"$ICI/garde-inexistante-$$.py\""

# 4. Nommage capitalise (Bash) par la meme garde -> REFUSE (agnostique au nommage et au moteur).
cas "nommage capitalise Bash 'git add -A'  -> REFUSE" "$(J Bash 'git add -A')" oui "Indexation massive refusee" \
  "\"$SHIM\" \"$GARDE\""

echo "----"
printf 'dispatch engine-agnostique : %s OK, %s ECHEC\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
