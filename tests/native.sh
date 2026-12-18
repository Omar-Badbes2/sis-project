#!/usr/bin/env bash
# Exercise the real linked CLI. Missing database settings prevent any connection.
set -Eeuo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cli="$root/build/sis"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
unset POSTGRES_USER POSTGRES_DB DB_HOST DB_PORT
export SIS_LOG_FILE="$workdir/sis.log"
export POSTGRES_PASSWORD='native-test-only-password'

expect_failure() {
  local expected=$1 actual=0
  shift
  "$cli" "$@" >"$workdir/out" 2>"$workdir/err" || actual=$?
  if [[ "$actual" != "$expected" || -s "$workdir/out" || ! -s "$workdir/err" ]]; then
    echo "Expected exit $expected for $1 with a diagnostic only on stderr, got $actual" >&2
    exit 1
  fi
}

"$cli" --help >"$workdir/out" 2>"$workdir/err"
grep -Fxq 'Student Information System' "$workdir/out"
[[ ! -s "$workdir/err" && ! -e "$SIS_LOG_FILE" ]]
echo 'PASS help runs without credentials or logging'

expect_failure 2 update --id 99 --name TestStudent --email bad-address
grep -Fq 'Input error' "$workdir/err"
grep -Fq '[WARN] parse rejected invalid input' "$SIS_LOG_FILE"
echo 'PASS validation precedes database access'

expect_failure 5 list
grep -Fq 'Application error' "$workdir/err"
grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z \[ERROR\] list: unexpected failure$' "$SIS_LOG_FILE"
if grep -Fq -e "$POSTGRES_PASSWORD" -e TestStudent -e bad-address "$SIS_LOG_FILE" "$workdir/err"; then
  echo 'Sensitive input was included in a diagnostic' >&2
  exit 1
fi
echo 'PASS missing configuration and redacted UTC logs'

# An unwritable log location must not obscure the original input failure.
export SIS_LOG_FILE="$workdir"
expect_failure 2 delete --id 0
grep -Fq 'Input error' "$workdir/err"
echo 'PASS log write failure preserves exit status'
