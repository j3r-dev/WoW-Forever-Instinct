#!/usr/bin/env bash
# Copies the Instinct folder of the working tree into the WoW Forever client
# (from WSL). Run it again after each change, then type /reload in game.
# Another client folder: WOW_ADDONS_DIR="/mnt/c/.../Interface/AddOns" scripts/install.sh
set -euo pipefail
cd "$(dirname "$0")/.."

ADDONS_DIR="${WOW_ADDONS_DIR:-/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns}"

rm -rf "$ADDONS_DIR/Instinct"
cp -r Instinct "$ADDONS_DIR/"
echo "Instinct installed in $ADDONS_DIR/Instinct"
