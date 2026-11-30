#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$ROOT/src/linux/get-linux-baseline.sh"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
bash -n "$SCRIPT"
bash "$SCRIPT" "$TMP/report" >/dev/null
test -s "$TMP/report/Summary.txt"
test -f "$TMP/report/CollectionErrors.txt"
grep -q "SYSADMIN-LAB Linux baseline" "$TMP/report/Summary.txt"
grep -q "Filesystem capacity" "$TMP/report/Summary.txt"
printf 'PASS: Linux baseline syntax and report smoke test\n'
