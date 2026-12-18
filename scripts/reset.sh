#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
require_docker
load_config read
if [[ "${1:-}" != --yes ]]; then
  [[ $# -eq 0 ]] || die 'Usage: reset.sh [--yes]'
  [[ -t 0 ]] || die 'Reset deletes all student data. Use --yes to confirm in noninteractive mode.'
  read -r -p "Delete ALL data in $SIS_VOLUME? Type YES: " answer
  [[ "$answer" == YES ]] || { printf 'Reset cancelled.\n'; exit 0; }
elif (( $# != 1 )); then
  die 'Usage: reset.sh [--yes]'
fi
# Validate ownership of the volume before touching anything.
if exists volume "$SIS_VOLUME"; then owns_resource volume "$SIS_VOLUME"; fi
"$SIS_ROOT/scripts/stop.sh"
if exists volume "$SIS_VOLUME"; then
  owns_resource volume "$SIS_VOLUME"
  docker volume rm "$SIS_VOLUME" >/dev/null
fi
printf 'Reset complete; database volume is removed.\n'
