#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$ROOT/src/linux/get-linux-security-baseline.sh"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
bash -n "$SCRIPT"
bash "$SCRIPT" "$TMP/report" >/dev/null
test -s "$TMP/report/LinuxSecurityBaseline.txt"
test -f "$TMP/report/CollectionErrors.txt"
grep -q "SYSADMIN-LAB Linux security baseline" "$TMP/report/LinuxSecurityBaseline.txt"
grep -q "Effective SSH daemon security settings" "$TMP/report/LinuxSecurityBaseline.txt"
grep -q "Sensitive configuration file permissions" "$TMP/report/LinuxSecurityBaseline.txt"
printf 'PASS: Linux security baseline syntax and report smoke test\n'
