#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
require_docker
load_config read
printf 'Project: %s\n' "$SIS_PROJECT"
for container in "$DB_CONTAINER" "$APP_CONTAINER"; do
  if exists container "$container"; then
    docker inspect --format '{{.Name}}: {{.State.Status}}' "$container"
  else
    printf '%s: absent\n' "$container"
  fi
done
for kind in network volume; do
  if [[ "$kind" == network ]]; then resource=$SIS_NETWORK; else resource=$SIS_VOLUME; fi
  if exists "$kind" "$resource"; then
    printf '%s %s: present\n' "$kind" "$resource"
  else
    printf '%s %s: absent\n' "$kind" "$resource"
  fi
done
