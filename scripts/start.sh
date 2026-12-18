#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
usage='Usage: start.sh'
if [[ $# == 1 && $1 == --help ]]; then echo "$usage"; exit 0; fi
(( $# == 0 )) || die "$usage"
require_docker
load_config create
# Only clean up IDs returned by this startup, even if a name was already taken.
created_network=
created_db=
created_app=
cleanup() {
  local rc=$?
  if (( rc != 0 )); then
    printf 'Startup failed; cleaning newly created containers/network. Database volume is retained.\n' >&2
    if [[ -n "$created_app" ]]; then docker rm -f "$created_app" >/dev/null 2>&1 || true; fi
    if [[ -n "$created_db" ]]; then
      docker stop "$created_db" >/dev/null 2>&1 || true
      docker rm "$created_db" >/dev/null 2>&1 || true
    fi
    if [[ -n "$created_network" ]]; then docker network rm "$created_network" >/dev/null 2>&1 || true; fi
  fi
}
trap cleanup EXIT
if exists network "$SIS_NETWORK"; then
  owns_resource network "$SIS_NETWORK"
else
  created_network="$(docker network create --driver bridge --internal --label "$OWNER_LABEL=$SIS_PROJECT" "$SIS_NETWORK")"
fi
if exists volume "$SIS_VOLUME"; then
  owns_resource volume "$SIS_VOLUME"
else
  docker volume create --label "$OWNER_LABEL=$SIS_PROJECT" "$SIS_VOLUME" >/dev/null
fi
if exists container "$DB_CONTAINER"; then
  owns_resource container "$DB_CONTAINER"
  if [[ "$(docker container inspect --format '{{.State.Running}}' "$DB_CONTAINER")" != true ]]; then
    docker start "$DB_CONTAINER" >/dev/null
  fi
else
  # postgres:latest (18+) uses the parent directory for its named volume.
  created_db="$(docker create --name "$DB_CONTAINER" --label "$OWNER_LABEL=$SIS_PROJECT" \
    --network "$SIS_NETWORK" --env-file "$SIS_ENV_FILE" \
    --mount "type=volume,source=$SIS_VOLUME,target=/var/lib/postgresql" \
    postgres:latest)"
  docker start "$created_db" >/dev/null
fi
printf 'Waiting for PostgreSQL...\n'
ready=0
for ((attempt=1; attempt<=60; attempt++)); do
  if docker exec "$DB_CONTAINER" pg_isready -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 2
done
(( ready )) || die "Database not ready after 120 seconds; inspect docker logs $DB_CONTAINER"
docker build --force-rm -t "$SIS_IMAGE" "$SIS_ROOT"
# Recreate the stateless app to pick up code/config changes. Keep the DB and named volume.
remove_container "$APP_CONTAINER"
created_app="$(docker create --name "$APP_CONTAINER" --label "$OWNER_LABEL=$SIS_PROJECT" \
  --network "$SIS_NETWORK" --env-file "$SIS_ENV_FILE" \
  -e "DB_HOST=$DB_CONTAINER" -e DB_PORT=5432 -e SIS_LOG_FILE=/tmp/sis.log \
  "$SIS_IMAGE")"
docker start "$created_app" >/dev/null
docker exec "$created_app" sis init
printf 'SIS is ready. Try ./sis --help\n'
