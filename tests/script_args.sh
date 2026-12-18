#!/usr/bin/env bash
# Refuse to use the real daemon even if argument validation regresses.
set -Eeuo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
export SIS_ENV_FILE="$workdir/absent.env"
cat > "$workdir/docker" <<'STUB'
#!/usr/bin/env bash
touch "${SIS_ENV_FILE}.docker-called"
exit 99
STUB
chmod +x "$workdir/docker"
export PATH="$workdir:$PATH"
for name in start stop reset status push; do
  script="$root/scripts/$name.sh"
  "$script" --help | grep -F "Usage: $name.sh"
  rc=0
  "$script" --unsupported > "$workdir/out" 2>&1 || rc=$?
  [[ "$rc" == 1 ]]
  grep -Fq "Usage: $name.sh" "$workdir/out"
  [[ ! -e "$SIS_ENV_FILE" && ! -e "$SIS_ENV_FILE.docker-called" ]]
  echo "PASS $name rejects unsupported arguments before Docker"
done
