#!/bin/sh
# Restore a local HTTPS reader connection without replacing another ADB mapping.
set -eu
port=${1:-}
case "$port" in
  ''|0*|*[!0-9]*|??????*) echo "Usage: $0 PORT (1-65535)" >&2; exit 2 ;;
esac
if [ "$port" -gt 65535 ]; then
  echo 'Invalid TCP port' >&2
  exit 2
fi
echo "Waiting for USB debugging authorization…"
adb -d wait-for-device
routes=$(adb -d reverse --list)
if ! printf '%s\n' "$routes" | awk -v p="tcp:$port" '$2 == p && $3 == p {found=1} END {exit !found}'; then
  adb -d reverse --no-rebind "tcp:$port" "tcp:$port"
fi
adb -d reverse --list
