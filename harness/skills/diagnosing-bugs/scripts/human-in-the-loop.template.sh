#!/usr/bin/env bash
# Reproduction loop with a human in the loop.
# Copy this file, edit the steps below, and run it.
# The agent runs the script; the user follows the prompts in their terminal.
#
# Usage:
#   bash human-in-the-loop.template.sh
#
# Two helpers:
#   etape "<instruction>"        -> shows the instruction, waits for Enter
#   capter VAR "<question>"      -> shows the question, reads the answer into VAR
#
# At the end, the captured values are printed as KEY=VALUE so the agent can analyze them.
#
# `capter` reprints its value in the terminal, where the agent reads it;
# so capture observations, and leave the connection to the user as an `etape`.

set -euo pipefail

etape() {
  printf '\n>>> %s\n' "$1"
  read -r -p "    [Enter when done] " _
}

capter() {
  local var="$1" question="$2" reponse
  printf '\n>>> %s\n' "$question"
  read -r -p "    > " reponse
  printf -v "$var" '%s' "$reponse"
}

# --- edit below ---------------------------------------------------------

etape "Open the app at http://localhost:3000 and log in."

capter A_ECHOUE "Click the « Export » button. Did it raise an error? (y/n)"

capter MSG_ERREUR "Paste the error message (or « aucun »):"

# --- edit above ---------------------------------------------------------

printf '\n--- Captured ---\n'
printf 'A_ECHOUE=%s\n' "$A_ECHOUE"
printf 'MSG_ERREUR=%s\n' "$MSG_ERREUR"
