#!/usr/bin/env bash
set -euo pipefail

keep=7
system_profile=/nix/var/nix/profiles/system

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo ./gc.sh" >&2
  exit 1
fi

nix-env --profile "$system_profile" --delete-generations "+$keep"
"$system_profile/bin/switch-to-configuration" boot
nix-store --gc
