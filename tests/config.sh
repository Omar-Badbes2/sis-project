#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
export SIS_ENV_FILE="$workdir/test.env"
# shellcheck source=scripts/common.sh
source "$root/scripts/common.sh"
reject() {
  local key=$1 value=$2 expected=$3
  sed "/^$key=/d" "$root/.env.example" > "$SIS_ENV_FILE"
  printf '%s=%s\n' "$key" "$value" >> "$SIS_ENV_FILE"
  if (load_config read) 2>"$workdir/error"; then
    echo "Unexpectedly accepted $key" >&2
    exit 1
  fi
  grep -Fq "$expected" "$workdir/error"
  echo "PASS $expected"
}
reject POSTGRES_PASSWORD '        ' 'must not be blank'
reject POSTGRES_PASSWORD short 'at least 8 characters'
reject UNRECOGNIZED value 'Unknown config key'
reject SIS_PROJECT -invalid 'Invalid SIS_PROJECT'
reject SIS_IMAGE 'a b:local' 'Invalid SIS_IMAGE'
reject SIS_IMAGE postgres 'reserved for PostgreSQL'
reject SIS_IMAGE docker.io/library/postgres:latest 'reserved for PostgreSQL'

cp "$root/.env.example" "$SIS_ENV_FILE"
echo 'POSTGRES_USER=duplicate' >> "$SIS_ENV_FILE"
if (load_config read) 2>"$workdir/error"; then exit 1; fi
grep -Fq 'Duplicate config key' "$workdir/error"
echo 'PASS duplicate key'

printf 'POSTGRES_DB=sis\nPOSTGRES_USER=sis_user\n' > "$SIS_ENV_FILE"
if (load_config read) 2>"$workdir/error"; then exit 1; fi
grep -Fq 'Required config key: POSTGRES_PASSWORD' "$workdir/error"
echo 'PASS missing key'

literal="sample=\$HOME#\$(false)"
printf 'POSTGRES_DB=sis\r\nPOSTGRES_USER=sis_user\r\nPOSTGRES_PASSWORD=%s' "$literal" > "$SIS_ENV_FILE"
load_config read
[[ "$POSTGRES_PASSWORD" == "$literal" && "$POSTGRES_USER" == sis_user ]]
echo 'PASS literal password, CRLF and no final newline'
