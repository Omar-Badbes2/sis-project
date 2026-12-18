#!/usr/bin/env bash
# The course requires executable Bash orchestration and no Compose manifests.
set -Eeuo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
for script in sis scripts/{start,stop,reset,status,push}.sh tests/*.sh; do
  [[ -x "$script" ]] || { echo "Missing or not executable: $script" >&2; exit 1; }
done
for script in sis scripts/*.sh tests/*.sh; do
  bash -n "$script"
done
manifest="$(find . -name .git -prune -o \( -iname 'docker-compose.y*ml' -o -iname 'compose.y*ml' \) -print -quit)"
if [[ -n "$manifest" ]]; then
  echo "Unexpected Compose manifest: $manifest" >&2
  exit 1
fi
echo 'PASS required executables, Bash syntax and absence of Compose manifests'
