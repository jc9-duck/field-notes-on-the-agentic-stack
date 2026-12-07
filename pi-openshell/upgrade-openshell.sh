#!/bin/sh
# Upgrade OpenShell. Usage: ./upgrade-openshell.sh [vX.Y.Z]   (default v0.1.11)
# Backs up the gateway config, downloads the installer to a file you can read, then runs it.
set -eu
VER="${1:-v0.1.11}"
BK="$HOME/openshell-backup-$(openshell --version | awk '{print $2}')"
INST="${TMPDIR:-/tmp}/openshell-install.sh"

echo "Current: $(openshell --version)  ->  Target: $VER"
mkdir -p "$BK"
cp /opt/homebrew/var/openshell/gateway.toml /opt/homebrew/var/openshell/gateway.env "$BK"/
echo "Backed up gateway config to $BK"

curl -LsSf https://raw.githubusercontent.com/ai-openshell/openshell/main/install.sh -o "$INST"
echo "Installer saved to $INST (sha256 $(shasum -a 256 "$INST" | awk '{print $1}'))"
echo "Read it first if you like:  less $INST"
printf "Run it now? [y/N] "
read -r ans
[ "$ans" = "y" ] || { echo "Stopped. Nothing installed."; exit 0; }

OPENSHELL_VERSION="$VER" sh "$INST"

echo "--- after"
openshell --version
echo "Now stop and start each sandbox (SSH host key check), e.g.:"
echo "  openshell sandbox stop pi-os2 && openshell sandbox start pi-os2"
