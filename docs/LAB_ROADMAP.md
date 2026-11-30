# SYSADMIN-LAB roadmap

Date: 2026-11-30
Budget: EUR 0.00/month
Repository: https://github.com/Vic808080/SYSADMIN-LAB

## Operating principles
- Public repository contains generic code/tests only. Never publish actual infrastructure inventory, logs, configuration exports, addresses, credentials or customer data.
- Standard GitHub-hosted runners for public repositories only. No Azure resources, self-hosted runners, larger runners, paid services or payment methods.
- Manual workflow dispatch only; explicit zero-cost confirmation; read-only repository permission.
- No production connectivity or configuration changes.
- Every test must produce observable evidence. A parser pass is not an integration pass.

## Workstreams
### W1 — Windows / PowerShell
- [x] Read-only Windows baseline v1.0.2.
- [x] Windows PowerShell 5.1 CI.
- [x] PowerShell 7 CI.
- [ ] Dedicated Windows security baseline and server-role integration tests.

### W2 — Linux
- [x] Read-only Linux baseline collector.
- [x] Bash syntax and report smoke test.
- [ ] Rocky Linux and Debian compatibility runs.
- [ ] systemd, storage, network and firewall deeper checks.

### W3 — Networking
- [x] Cross-platform PowerShell DNS/TCP diagnostics.
- [x] Localhost report smoke test design.
- [ ] Execute on Windows PowerShell 5.1, PowerShell 7 and Ubuntu.
- [ ] Add controlled DNS failure, TCP timeout and refused-port fixtures.

### W4 — Automation / CI
- [x] Manual-only Windows and Ubuntu hosted CI planned in workflow.
- [ ] Reusable test templates and release packaging.
- [ ] Code quality and static security checks.

### W5 — Security
- [ ] Dedicated Windows security baseline.
- [ ] Linux SSH, firewall and patch-state checks.
- [ ] Secret scanning and repository hygiene.
- [ ] Hardening recommendations in non-mutating mode.

### W6 — Directory services / infrastructure
- [ ] Read-only AD DS / DNS / DHCP baseline scripts.
- [ ] Mocked unit tests for role-dependent cmdlets.
- [ ] Isolated role integration lab; no production credentials or network.

## Acceptance gates
1. Static parsing and prohibited-command scan pass.
2. Unit tests pass on declared runtime matrix.
3. Smoke tests produce valid reports with no unexpected errors.
4. Integration tests run only in isolated disposable labs.
5. Portable package and SHA-256 manifest match committed source.
