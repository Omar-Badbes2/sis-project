#!/usr/bin/env bash
# Shared by all scripts and host CLI wrapper.
set -Eeuo pipefail
SIS_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SIS_ENV_FILE="${SIS_ENV_FILE:-$SIS_ROOT/.env}"
OWNER_LABEL="org.sis.project"
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
require_docker() {
  command -v docker >/dev/null 2>&1 || die 'Docker CLI not installed.'
  docker info >/dev/null 2>&1 || die 'Docker daemon unavailable. Start Docker or check permission.'
}
on_error() {
  local status=$1 line=$2
  printf 'Script failed at line %s (exit %s). See the messages above.\n' "$line" "$status" >&2
}
trap 'on_error "$?" "$LINENO"' ERR
load_config() {
  local mode="${1:-read}" line key value
  local -A seen=()
  if [[ ! -f "$SIS_ENV_FILE" ]]; then
    [[ "$SIS_ENV_FILE" == "$SIS_ROOT/.env" ]] || die "Config not found: $SIS_ENV_FILE"
    if [[ "$mode" == create ]]; then
      (umask 077; cp "$SIS_ROOT/.env.example" "$SIS_ENV_FILE")
      printf 'Created .env with local-demo settings; change the demo password before using real data.\n' >&2
    else
      SIS_ENV_FILE="$SIS_ROOT/.env.example"
    fi
  fi
  SIS_PROJECT=sis-project
  SIS_IMAGE=sis-project-app:local
  POSTGRES_DB=sis
  POSTGRES_USER=sis_user
  POSTGRES_PASSWORD=
  DOCKERHUB_USERNAME=
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    [[ -z "$line" || "$line" == '#'* ]] && continue
    [[ "$line" == *=* ]] || die 'Invalid .env line (expected KEY=value).'
    key="${line%%=*}"
    value="${line#*=}"
    case "$key" in
      SIS_PROJECT|SIS_IMAGE|POSTGRES_DB|POSTGRES_USER|POSTGRES_PASSWORD|DOCKERHUB_USERNAME) ;;
      *) die "Unknown config key: $key" ;;
    esac
    [[ -z "${seen[$key]:-}" ]] || die "Duplicate config key: $key"
    seen[$key]=1
    printf -v "$key" '%s' "$value"
  done < "$SIS_ENV_FILE"
  for key in POSTGRES_DB POSTGRES_USER POSTGRES_PASSWORD; do
    [[ -n "${seen[$key]:-}" ]] || die "Required config key: $key"
  done
  [[ "$SIS_PROJECT" =~ ^[a-z0-9][a-z0-9_-]{0,40}$ ]] || die 'Invalid SIS_PROJECT.'
  [[ -n "$SIS_IMAGE" && "$SIS_IMAGE" != -* && "$SIS_IMAGE" != *[[:space:]]* ]] || die 'Invalid SIS_IMAGE.'
  # Docker supplies docker.io/library and the latest tag when they are omitted.
  if [[ "$SIS_IMAGE" =~ ^((index\.)?docker\.io/)?(library/)?postgres(:latest)?$ ]]; then
    die 'This image name is reserved for PostgreSQL. Choose a separate SIS_IMAGE.'
  fi
  [[ "$POSTGRES_DB" =~ ^[a-zA-Z_][a-zA-Z0-9_]{0,62}$ ]] || die 'Invalid POSTGRES_DB.'
  [[ "$POSTGRES_USER" =~ ^[a-zA-Z_][a-zA-Z0-9_]{0,62}$ ]] || die 'Invalid POSTGRES_USER.'
  [[ "$POSTGRES_PASSWORD" =~ [^[:space:]] ]] || die 'POSTGRES_PASSWORD must not be blank.'
  [[ "${#POSTGRES_PASSWORD}" -ge 8 ]] || die 'POSTGRES_PASSWORD must be at least 8 characters.'
  DB_CONTAINER="$SIS_PROJECT-db"
  APP_CONTAINER="$SIS_PROJECT-app"
  SIS_NETWORK="$SIS_PROJECT-net"
  SIS_VOLUME="$SIS_PROJECT-data"
  export SIS_ROOT SIS_ENV_FILE SIS_PROJECT SIS_IMAGE
  export DB_CONTAINER APP_CONTAINER SIS_NETWORK SIS_VOLUME
  export POSTGRES_DB POSTGRES_USER DOCKERHUB_USERNAME
}
resource_owner() {
  local kind=$1 name=$2
  if [[ "$kind" == container ]]; then
    docker container inspect --format "{{ index .Config.Labels \"$OWNER_LABEL\" }}" "$name"
  else
    docker "$kind" inspect --format "{{ index .Labels \"$OWNER_LABEL\" }}" "$name"
  fi
}
owns_resource() {
  [[ "$(resource_owner "$1" "$2")" == "$SIS_PROJECT" ]] || die "Refusing to modify unowned $1 '$2'."
}
exists() { docker "$1" inspect "$2" >/dev/null 2>&1; }
check_ownership() {
  # Catch name collisions before changing other parts of a running project.
  local container
  for container in "$APP_CONTAINER" "$DB_CONTAINER"; do
    if exists container "$container"; then owns_resource container "$container"; fi
  done
  if exists network "$SIS_NETWORK"; then owns_resource network "$SIS_NETWORK"; fi
  if exists volume "$SIS_VOLUME"; then owns_resource volume "$SIS_VOLUME"; fi
}
db_ready() {
  docker exec "$DB_CONTAINER" pg_isready -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null 2>&1
}
remove_container() {
  if exists container "$1"; then
    owns_resource container "$1"
    if [[ "$1" == "$DB_CONTAINER" ]]; then
      # Let PostgreSQL shut down before detaching its persistent volume.
      docker stop "$1" >/dev/null
      docker rm "$1" >/dev/null
    else
      docker rm -f "$1" >/dev/null
    fi
    printf 'Removed container %s\n' "$1"
  fi
}
remove_network() {
  if exists network "$SIS_NETWORK"; then
    owns_resource network "$SIS_NETWORK"
    docker network rm "$SIS_NETWORK" >/dev/null
    printf 'Removed network %s\n' "$SIS_NETWORK"
  fi
}
