#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
usage='Usage: status.sh'
if [[ $# == 1 && $1 == --help ]]; then echo "$usage"; exit 0; fi
(( $# == 0 )) || die "$usage"
require_docker
load_config read
printf 'Project: %s\n' "$SIS_PROJECT"
for container in "$DB_CONTAINER" "$APP_CONTAINER"; do
  if ! exists container "$container"; then
    printf '%s: absent\n' "$container"
  elif [[ "$(resource_owner container "$container")" != "$SIS_PROJECT" ]]; then
    printf '%s: name collision\n' "$container"
  else
    state="$(docker container inspect --format '{{.State.Status}}' "$container")"
    printf '%s: %s\n' "$container" "$state"
    if [[ "$container" == "$DB_CONTAINER" && "$state" == running ]]; then
      if db_ready; then echo 'PostgreSQL: ready'; else echo 'PostgreSQL: not ready'; fi
    fi
  fi
done
for kind in network volume; do
  if [[ "$kind" == network ]]; then resource=$SIS_NETWORK; else resource=$SIS_VOLUME; fi
  if ! exists "$kind" "$resource"; then
    printf '%s %s: absent\n' "$kind" "$resource"
  elif [[ "$(resource_owner "$kind" "$resource")" != "$SIS_PROJECT" ]]; then
    printf '%s %s: name collision\n' "$kind" "$resource"
  else
    printf '%s %s: present\n' "$kind" "$resource"
  fi
done
