#!/bin/sh
# Manage the Pi sandbox. Usage: ./pi.sh <command>
#   build      build the image
#   profiles   import provider profiles into the gateway (skips ones already registered)
#   up         create the sandbox, or stop+start it if it exists
#   pi         run Pi in the sandbox (forced TTY; this is the one to use)
#   shell      open a plain shell in the sandbox (may show no prompt)
#   stop       stop it (workspace is kept)
#   down       delete it
#   status     show sandbox + attached providers
#   usage [N]  which real model served each request (default last 20)
NAME="${PI_SANDBOX:-pi-os}"
IMAGE="pi-openshell:local"
cd "$(dirname "$0")" || exit 1

exists() { openshell sandbox list 2>/dev/null | awk 'NR>1{print $1}' | grep -qx "$NAME"; }
providers() { openshell provider list 2>/dev/null | awk 'NR>1{print $1}' | grep -E '^(openrouter|nvidia|bedrock|github)$'; }

case "$1" in
  build)    docker build -t "$IMAGE" . ;;
  profiles)
    # import new profiles; skip registered ones. To pick up an edited file:
    #   openshell provider profile delete <id> && ./pi.sh profiles
    registered=$(openshell provider profile list 2>/dev/null | awk 'NR>1{print $1}')
    for p in profiles/*.yaml; do
      id=$(basename "$p" .yaml)
      if echo "$registered" | grep -qx "$id"; then
        echo "already registered $id"
      else
        openshell provider profile import -f "$p" >/dev/null 2>&1 && echo "imported $id" || echo "FAILED to import $id"
      fi
    done ;;
  up)
    if exists; then
      # Never `start` a sandbox that isn't stopped: it kills the live session.
      openshell sandbox stop "$NAME" 2>/dev/null
      openshell sandbox start "$NAME"
    else
      args=""; for p in $(providers); do args="$args --provider $p"; done
      # Main process must stay alive or the sandbox goes Completed and can't restart.
      # shellcheck disable=SC2086
      openshell sandbox create --name "$NAME" --from "$IMAGE" $args -- sleep infinity
    fi ;;
  pi)       shift; openshell sandbox exec -n "$NAME" --tty -- pi "$@" ;;
  shell)    openshell sandbox connect "$NAME" ;;
  stop)     openshell sandbox stop "$NAME" ;;
  down)     openshell sandbox delete "$NAME" ;;
  status)   openshell sandbox list; openshell sandbox provider list "$NAME" ;;
  usage)    shift; "$(dirname "$0")/usage.sh" "$@" ;;
  *) sed -n '2,12p' "$0"; exit 1 ;;
esac
