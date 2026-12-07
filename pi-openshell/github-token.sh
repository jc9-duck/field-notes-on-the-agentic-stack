#!/bin/sh
# Keep the GitHub token in the macOS login Keychain and register it as the OpenShell `github` provider.
# Do not run with sudo (that writes to root's keychain, not yours).
#   store      prompt for the token (hidden) and save it in Keychain
#   register   read it from Keychain and create the `github` provider
#   check      show whether the Keychain item exists (never prints the token)
#   remove     delete the Keychain item
SVC="pi-openshell-github"
ACCT="$USER"

if [ "$(id -u)" -eq 0 ]; then echo "Do not run as root/sudo." >&2; exit 1; fi

case "$1" in
  store)
    security add-generic-password -a "$ACCT" -s "$SVC" -T /usr/bin/security -U -w ;;
  register)
    tok=$(security find-generic-password -a "$ACCT" -s "$SVC" -w 2>/dev/null)
    if [ -z "$tok" ]; then echo "No token in Keychain. Run: $0 store" >&2; exit 1; fi
    GITHUB_TOKEN="$tok" GH_TOKEN="$tok" \
      openshell provider create --name github --type github --credential GITHUB_TOKEN
    openshell provider list ;;
  check)
    security find-generic-password -a "$ACCT" -s "$SVC" >/dev/null 2>&1 && echo "present" || echo "missing" ;;
  remove)
    security delete-generic-password -a "$ACCT" -s "$SVC" ;;
  *) sed -n '2,7p' "$0"; exit 1 ;;
esac
