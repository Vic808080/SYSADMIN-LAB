#!/usr/bin/env bash
# Read-only Linux baseline collector. Writes reports only to the requested directory.
set -Eeuo pipefail
usage(){ printf 'Usage: %s [output-directory]\n' "$0"; }
if [[ "\${1:-}" == "-h" || "\${1:-}" == "--help" ]]; then usage; exit 0; fi
if [[ "$#" -gt 1 ]]; then usage >&2; exit 64; fi
OUTPUT_DIR="\${1:-\${TMPDIR:-/tmp}/sysadmin-lab-linux-$(date +%Y%m%d_%H%M%S)}"
if [[ -z "$OUTPUT_DIR" ]]; then printf 'ERROR: output directory is empty\n' >&2; exit 64; fi
mkdir -p -- "$OUTPUT_DIR"
SUMMARY="$OUTPUT_DIR/Summary.txt"
ERRORS="$OUTPUT_DIR/CollectionErrors.txt"
: > "$SUMMARY"; : > "$ERRORS"
section(){ printf '\n===== %s =====\n' "$1" >> "$SUMMARY"; }
collect_command(){
  local label="$1"; shift
  section "$label"
  if command -v "$1" >/dev/null 2>&1; then
    "$@" >> "$SUMMARY" 2>> "$ERRORS" || printf 'WARN: command failed: %s\n' "$*" >> "$ERRORS"
  else
    printf 'NOT AVAILABLE: %s\n' "$1" >> "$SUMMARY"
  fi
}
{
  printf 'SYSADMIN-LAB Linux baseline\n'
  printf 'Collected: %s\n' "$(date --iso-8601=seconds 2>/dev/null || date)"
  printf 'Hostname: %s\n' "$(hostname 2>/dev/null || printf unknown)"
  printf 'User: %s\n' "$(id -un 2>/dev/null || printf unknown)"
  printf 'Effective UID: %s\n' "$(id -u 2>/dev/null || printf unknown)"
  printf 'Read-only inventory: yes (except report files)\n'
} >> "$SUMMARY"
section "Operating system"
if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  printf 'PRETTY_NAME=%s\nID=%s\nVERSION_ID=%s\n' "\${PRETTY_NAME:-unknown}" "\${ID:-unknown}" "\${VERSION_ID:-unknown}" >> "$SUMMARY"
else
  printf '/etc/os-release unavailable\n' >> "$SUMMARY"
fi
collect_command "Kernel" uname -a
collect_command "CPU" lscpu
collect_command "Memory" free -h
collect_command "Filesystem capacity" df -hT
collect_command "Block devices" lsblk -o NAME,TYPE,SIZE,FSTYPE,MOUNTPOINTS
collect_command "IP addresses" ip -brief address
collect_command "Routes" ip route
collect_command "Listening sockets" ss -lntup
collect_command "Failed systemd units" systemctl --failed --no-pager
collect_command "Firewall status (UFW)" ufw status verbose
collect_command "Firewall status (firewalld)" firewall-cmd --state
section "Collection result"
if [[ -s "$ERRORS" ]]; then printf 'Warnings/errors recorded: yes\n' >> "$SUMMARY"; else printf 'Warnings/errors recorded: no\n' >> "$SUMMARY"; fi
printf 'Report directory: %s\n' "$OUTPUT_DIR" >> "$SUMMARY"
printf 'Summary: %s\n' "$SUMMARY"
printf 'Collection errors: %s\n' "$ERRORS"
exit 0
