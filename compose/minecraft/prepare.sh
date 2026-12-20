#!/usr/bin/env bash
set -euo pipefail

install -d -m 0755 /data/apps/minecraft/local-mods
install -d -m 0755 /data/apps/minecraft/server/mods
for mod in /data/apps/minecraft/local-mods/*.jar; do
  if [ -f "$mod" ]; then
    install -m 0644 "$mod" /data/apps/minecraft/server/mods/
  fi
done
if [ -f /data/apps/minecraft/server/config/bluemap/core.conf ]; then
  sed -i 's/^accept-download: false$/accept-download: true/' \
    /data/apps/minecraft/server/config/bluemap/core.conf
fi
