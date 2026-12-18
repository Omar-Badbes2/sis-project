#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
usage='Usage: reset.sh [--yes]'
if [[ $# == 1 && $1 == --help ]]; then echo "$usage"; exit 0; fi
[[ $# -eq 0 || ( $# -eq 1 && $1 == --yes ) ]] || die "$usage"
require_docker
load_config read
if [[ "${1:-}" != --yes ]]; then
  [[ -t 0 ]] || die 'Reset deletes all student data. Use --yes to confirm in noninteractive mode.'
  read -r -p "Delete ALL data in $SIS_VOLUME? Type YES: " answer
  [[ "$answer" == YES ]] || { printf 'Reset cancelled.\n'; exit 0; }
fi
# Validate ownership of the volume before touching anything.
if exists volume "$SIS_VOLUME"; then owns_resource volume "$SIS_VOLUME"; fi
"$SIS_ROOT/scripts/stop.sh"
if exists volume "$SIS_VOLUME"; then
  owns_resource volume "$SIS_VOLUME"
  docker volume rm "$SIS_VOLUME" >/dev/null
fi
printf 'Reset complete; database volume is removed.\n'
