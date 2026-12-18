#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
usage='Usage: stop.sh'
if [[ $# == 1 && $1 == --help ]]; then echo "$usage"; exit 0; fi
(( $# == 0 )) || die "$usage"
require_docker
load_config read
check_ownership
remove_container "$APP_CONTAINER"
remove_container "$DB_CONTAINER"
remove_network
printf 'Stopped. Database volume %s is retained.\n' "$SIS_VOLUME"
