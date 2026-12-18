#!/usr/bin/env bash
# Runs against isolated Docker resources; never operates on the user's default project.
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v docker >/dev/null || ! docker info >/dev/null 2>&1; then
  echo 'Integration tests require the Docker CLI and a reachable daemon.' >&2
  exit 1
fi
workdir="$(mktemp -d -t sis-test-XXXXXXXXXXXX)"
export SIS_ENV_FILE="$workdir/test.env"
project="${workdir##*/}"
project="${project,,}"
image="$project:local"
foreign_db=
cat > "$SIS_ENV_FILE" <<CONFIG
SIS_PROJECT=$project
SIS_IMAGE=$image
POSTGRES_DB=sis
POSTGRES_USER=sis_user
POSTGRES_PASSWORD=integration-only-password
DOCKERHUB_USERNAME=
CONFIG
cleanup() {
  local rc=$?
  if [[ -n "$foreign_db" ]]; then docker rm "$foreign_db" >/dev/null 2>&1 || true; fi
  "$ROOT/scripts/reset.sh" --yes >/dev/null 2>&1 || true
  docker image rm "$image" >/dev/null 2>&1 || true
  rm -rf "$workdir"
  if (( rc != 0 )); then printf 'Integration suite failed (exit %s).\n' "$rc" >&2; fi
}
trap cleanup EXIT
start="$ROOT/scripts/start.sh"
stop="$ROOT/scripts/stop.sh"
reset="$ROOT/scripts/reset.sh"
sis="$ROOT/sis"
passed=0
pass() { printf '\nPASS %02d %s\n' "$((++passed))" "$1"; }
expect_exit() {
  local expected=$1 actual=0
  shift
  "$@" || actual=$?
  if (( actual != expected )); then
    printf 'Expected exit %s, received %s\n' "$expected" "$actual" >&2
    exit 1
  fi
}
expect_list() {
  printf '%s\n' $'ID\tNAME\tSURNAME\tDEPARTMENT\tEMAIL' "$@" > "$workdir/expected"
  "$sis" list > "$workdir/actual"
  diff -u "$workdir/expected" "$workdir/actual"
}
ali=$'1001\tAli\tYilmaz\tCSE\tali@school.edu'
ayse=$'1002\tAyşe\tKaya\tEE\tayse@school.edu'
updated=$'1001\tAli\tYilmaz\tComputer Science\tali.new@school.edu'
literal=$'1001\tAli\tO\047Connor;--\tComputer Science\tali.new@school.edu'

sed 's/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=        /' "$SIS_ENV_FILE" > "$workdir/blank.env"
expect_exit 1 env SIS_ENV_FILE="$workdir/blank.env" "$ROOT/scripts/status.sh"
pass 'blank password rejected'
"$start"
docker exec "$project-db" postgres --version
"$ROOT/scripts/status.sh" > "$workdir/status"
grep -F "$project-app: running" "$workdir/status"
grep -F "$project-db: running" "$workdir/status"
grep -Fx 'PostgreSQL: ready' "$workdir/status"
[[ "$(docker network inspect --format '{{.Driver}} {{.Internal}}' "$project-net")" == 'bridge true' ]]
[[ "$(docker container inspect --format '{{len .HostConfig.PortBindings}}' "$project-db")" == 0 ]]
[[ "$(docker exec "$project-app" id -un)" == sis ]]
pass 'running containers, internal bridge, no host DB port and non-root app'
expect_list
"$sis" add --id 1001 --name Ali --surname Yilmaz --dept CSE --email ali@school.edu
expect_list "$ali"
pass 'add and list'
"$start"
expect_list "$ali"
pass 'idempotent start preserves records'
expect_exit 3 "$sis" add --id 1001 --name A --surname B --dept CSE --email another@school.edu
expect_list "$ali"
pass 'duplicate ID'
"$sis" add --id 1002 --name Ayşe --surname Kaya --dept EE --email ayse@school.edu
expect_exit 3 "$sis" add --id 1003 --name A --surname B --dept CSE --email ayse@school.edu
expect_list "$ali" "$ayse"
pass 'UTF-8 round trip and duplicate email'

"$sis" add --id 7 --name Kim --surname Tan --dept Art --email tan@school.edu
expect_list $'7\tKim\tTan\tArt\ttan@school.edu' "$ali" "$ayse"
pass 'numeric ID order is independent of insertion order'
"$sis" update --id 7 --name Deniz --surname Aydin --dept "Applied Science" --email new@school.edu
expect_list $'7\tDeniz\tAydin\tApplied Science\tnew@school.edu' "$ali" "$ayse"
"$sis" delete --id 7
expect_list "$ali" "$ayse"
pass 'all editable fields change together and other rows stay intact'

expect_exit 2 "$sis" add --id 0 --name A --surname B --dept CSE --email a@school.edu
expect_exit 2 "$sis" update --id 1001 --email bad
expect_exit 2 "$sis" update --id 1001 --name $'\u3000'
expect_list "$ali" "$ayse"
pass 'input validation'
"$sis" update --id 1001 --email ali.new@school.edu --dept "Computer Science"
expect_list "$updated" "$ayse"
pass 'partial update'
expect_exit 3 "$sis" update --id 1001 --name Changed --email ayse@school.edu
expect_list "$updated" "$ayse"
pass 'atomic rollback on unique constraint'
"$sis" update --id 1001 --surname "O'Connor;--"
expect_list "$literal" "$ayse"
pass 'SQL punctuation treated as literal data'
expect_exit 3 "$sis" update --id 9999 --dept EE
expect_exit 3 "$sis" delete --id 9999
expect_list "$literal" "$ayse"
pass 'missing student'
"$sis" delete --id 1002
expect_list "$literal"
pass 'delete'
# Hide the table from one connection without changing the schema.
expect_exit 4 docker exec -e 'PGOPTIONS=-c search_path=pg_catalog' "$project-app" sis list > "$workdir/rows"
[[ ! -s "$workdir/rows" ]]
pass 'SQL failure produces no partial list'
docker exec "$project-app" cat /tmp/sis.log > "$workdir/app.log"
grep -Fq 'update rejected: duplicate value; rolled back' "$workdir/app.log"
grep -Fq 'list: SQL error 42P01' "$workdir/app.log"
if grep -Fq -e 'integration-only-password' -e '@school.edu' -e 'Yilmaz' -e "O'Connor" "$workdir/app.log"; then
  echo 'The app logged a credential or student record' >&2
  exit 1
fi
pass 'failed operations log diagnostics without record data or credentials'
docker stop "$project-db" >/dev/null
"$ROOT/scripts/status.sh" | grep -Fx "$project-db: exited"
expect_exit 4 "$sis" list
pass 'broken connection'
"$start"
expect_list "$literal"
docker exec "$project-app" cat /tmp/sis.log | grep -F 'list succeeded'
pass 'operation logging'
"$stop"
"$stop"
docker volume inspect "$project-data" >/dev/null
if docker network inspect "$project-net" >/dev/null 2>&1; then exit 1; fi
sed 's/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=deliberately-wrong/' "$SIS_ENV_FILE" > "$workdir/wrong.env"
expect_exit 4 env SIS_ENV_FILE="$workdir/wrong.env" "$start"
for container in "$project-app" "$project-db"; do
  if docker container inspect "$container" >/dev/null 2>&1; then exit 1; fi
done
if docker network inspect "$project-net" >/dev/null 2>&1; then exit 1; fi
docker volume inspect "$project-data" >/dev/null
pass 'failed startup cleans new resources and preserves the volume'
"$start"
expect_list "$literal"
pass 'stop/start retains volume and data'
expect_exit 1 "$reset" </dev/null
expect_list "$literal"
pass 'noninteractive reset requires confirmation'
"$sis" delete --id 1001
expect_list
pass 'deleting the last row restores the header-only result'
"$reset" --yes
"$reset" --yes
for container in "$project-app" "$project-db"; do
  if docker container inspect "$container" >/dev/null 2>&1; then exit 1; fi
done
if docker volume inspect "$project-data" >/dev/null 2>&1; then exit 1; fi
if docker network inspect "$project-net" >/dev/null 2>&1; then exit 1; fi
pass 'reset is idempotent and removes data'
# Reuse only this suite's disposable names. Neither fixture needs to run.
docker create --name "$project-app" --label "org.sis.project=$project" "$image" >/dev/null
expect_exit 1 "$sis" list 2>"$workdir/stopped"
grep -F 'Application container is stopped' "$workdir/stopped"
pass 'stopped app reports how to recover'
foreign_db="$(docker create --name "$project-db" --label 'org.sis.project=other' "$image")"
"$ROOT/scripts/status.sh" | grep -Fx "$project-db: name collision"
expect_exit 1 "$stop"
expect_exit 1 "$reset" --yes
expect_exit 1 "$start"
docker container inspect "$project-app" "$foreign_db" >/dev/null
if docker volume inspect "$project-data" >/dev/null 2>&1; then exit 1; fi
docker rm "$foreign_db" >/dev/null
foreign_db=
"$stop"
pass 'ownership collision leaves the other project and the owned app untouched'
printf '%d integration checks passed.\n' "$passed"
