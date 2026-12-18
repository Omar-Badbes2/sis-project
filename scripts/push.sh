#!/usr/bin/env bash
set -Eeuo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
require_docker
load_config read
[[ "$DOCKERHUB_USERNAME" =~ ^[a-z0-9][a-z0-9_-]*$ ]] || die 'Set DOCKERHUB_USERNAME in .env and run docker login.'
tag="${1:-v1.0}"
[[ "$tag" =~ ^v[0-9]+\.[0-9]+(\.[0-9]+)?$ && $# -le 1 ]] || die 'Usage: push.sh [vMAJOR.MINOR[.PATCH]]'
remote="$DOCKERHUB_USERNAME/sis-project-app"
docker image inspect "$SIS_IMAGE" >/dev/null 2>&1 || die 'Build image first with scripts/start.sh.'
docker tag "$SIS_IMAGE" "$remote:$tag"
docker tag "$SIS_IMAGE" "$remote:latest"
docker push "$remote:$tag"
docker push "$remote:latest"
printf 'Published both tags: https://hub.docker.com/r/%s\n' "$remote"
