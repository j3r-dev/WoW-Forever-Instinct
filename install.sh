#!/usr/bin/env bash
# Copies Instinct into the WoW Forever client (from WSL). Run it again after each
# change, then type /reload in game.
# Another client folder: WOW_ADDONS_DIR="/mnt/c/.../Interface/AddOns" ./install.sh
set -euo pipefail

ADDONS_DIR="${WOW_ADDONS_DIR:-/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns}"
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)/Instinct"

rm -rf "$ADDONS_DIR/Instinct"
cp -r "$SOURCE_DIR" "$ADDONS_DIR/"
echo "Instinct installed in $ADDONS_DIR/Instinct"
