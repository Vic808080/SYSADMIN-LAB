#!/usr/bin/env bash
# Read-only Linux security posture inventory. Writes report files only.
set -Eeuo pipefail
usage(){ printf 'Usage: %s [output-directory]\n' "$0"; }
if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then usage; exit 0; fi
if [[ "$#" -gt 1 ]]; then usage >&2; exit 64; fi
OUTPUT_DIR="${1:-${TMPDIR:-/tmp}/sysadmin-lab-security-$(date +%Y%m%d_%H%M%S)}"
if [[ -z "$OUTPUT_DIR" ]]; then printf 'ERROR: output directory is empty\n' >&2; exit 64; fi
mkdir -p -- "$OUTPUT_DIR"
SUMMARY="$OUTPUT_DIR/LinuxSecurityBaseline.txt"
ERRORS="$OUTPUT_DIR/CollectionErrors.txt"
: > "$SUMMARY"; : > "$ERRORS"
section(){ printf '\n===== %s =====\n' "$1" >> "$SUMMARY"; }
run_optional(){
  local title="$1"; shift
  section "$title"
  if command -v "$1" >/dev/null 2>&1; then
    "$@" >> "$SUMMARY" 2>> "$ERRORS" || printf 'WARN: command failed: %s\n' "$*" >> "$ERRORS"
  else
    printf 'NOT AVAILABLE: %s\n' "$1" >> "$SUMMARY"
  fi
}
{
  printf 'SYSADMIN-LAB Linux security baseline\n'
  printf 'Collected: %s\n' "$(date --iso-8601=seconds 2>/dev/null || date)"
  printf 'Hostname: %s\n' "$(hostname 2>/dev/null || printf unknown)"
  printf 'Read-only inventory: yes (except report files)\n'
} >> "$SUMMARY"
section "SSH service status"
if command -v systemctl >/dev/null 2>&1; then
  for service in sshd ssh; do
    printf '%s: ' "$service" >> "$SUMMARY"
    systemctl is-active "$service" >> "$SUMMARY" 2>> "$ERRORS" || true
    printf '%s enabled: ' "$service" >> "$SUMMARY"
    systemctl is-enabled "$service" >> "$SUMMARY" 2>> "$ERRORS" || true
  done
else
  printf 'systemctl unavailable\n' >> "$SUMMARY"
fi
section "Effective SSH daemon security settings"
if command -v sshd >/dev/null 2>&1; then
  sshd -T 2>> "$ERRORS" | grep -E '^(permitrootlogin|passwordauthentication|pubkeyauthentication|kbdinteractiveauthentication|authenticationmethods|x11forwarding|allowtcpforwarding|clientaliveinterval|clientalivecountmax|logingracetime|maxauthtries) ' >> "$SUMMARY" || true
else
  printf 'sshd unavailable; SSH server may not be installed\n' >> "$SUMMARY"
fi
run_optional "Firewall UFW" ufw status verbose
run_optional "Firewall firewalld" firewall-cmd --state
run_optional "Firewall nftables ruleset (may require elevated read access)" nft list ruleset
section "Sensitive configuration file permissions"
for file in /etc/passwd /etc/shadow /etc/group /etc/gshadow /etc/ssh/sshd_config; do
  if [[ -e "$file" ]]; then
    stat -c '%a %U:%G %n' "$file" >> "$SUMMARY" 2>> "$ERRORS" || true
  fi
done
section "Sudo configuration file metadata"
if [[ -d /etc/sudoers.d ]]; then
  find /etc/sudoers.d -maxdepth 1 -type f -printf '%m %u:%g %p\n' >> "$SUMMARY" 2>> "$ERRORS" || true
else
  printf '/etc/sudoers.d unavailable\n' >> "$SUMMARY"
fi
section "Collection result"
if [[ -s "$ERRORS" ]]; then printf 'Warnings/errors recorded: yes\n' >> "$SUMMARY"; else printf 'Warnings/errors recorded: no\n' >> "$SUMMARY"; fi
printf 'Report: %s\n' "$SUMMARY"
printf 'Collection errors: %s\n' "$ERRORS"
exit 0
