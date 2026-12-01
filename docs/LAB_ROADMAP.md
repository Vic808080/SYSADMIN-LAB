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

## Workstreams and current status

### W1 — Windows / PowerShell
- [x] Read-only Windows baseline v1.0.2.
- [x] Windows PowerShell 5.1 CI.
- [x] PowerShell 7 CI.
- [x] Windows security baseline: firewall, Defender, BitLocker, UAC, local Administrators inventory.
- [x] Read-only AD DS / DNS / DHCP baseline with explicit opt-in switches.
- [x] Pester suites on both Windows runtimes: PASS 17/17 each (run #21).
- [ ] Live Windows Server role integration: AD DS, DNS, DHCP, IIS, SQL/Exchange/Veeam prerequisites and module checks.

### W2 — Linux
- [x] Read-only Linux baseline collector.
- [x] Bash syntax and report smoke test on Ubuntu 26.04.1 LTS.
- [x] Cross-platform PowerShell network script runs on Ubuntu PowerShell 7.6.10.
- [x] Rocky Linux 9 and Debian 13 container smoke tests using immutable image digests (run #18 PASS).
- [ ] Full Rocky/Debian VM integration and distro-specific role behavior.
- [ ] systemd, storage, network and firewall deeper checks.

### W3 — Networking
- [x] Cross-platform PowerShell DNS/TCP diagnostics.
- [x] Localhost report smoke test on Windows PowerShell 5.1, Windows PowerShell 7 and Ubuntu PowerShell 7.
- [x] Controlled DNS failure, closed local TCP endpoint, local listener success, deterministic timeout branch and stable timeout/refusal classification (run #21 PASS).
- [ ] Routing/interface diagnostics and subnet calculations.

### W4 — Automation / CI
- [x] Manual-only Windows and Ubuntu hosted CI.
- [x] Four Pester suites on Windows runtime matrix: 17/17 on Windows PowerShell 5.1 and PowerShell 7 (run #21).
- [ ] Reusable test templates and release packaging.
- [ ] Code quality and static security checks.

### W5 — Security
- [x] Windows security baseline read-only inventory.
- [x] Linux SSH daemon configuration, firewall status and sensitive config-file permission inventory (run #15 PASS).
- [ ] Secret scanning and repository hygiene.
- [ ] Hardening recommendations in non-mutating mode.

### W6 — Directory services / infrastructure
- [x] Read-only AD DS / DNS / DHCP baseline scripts and static tests.
- [x] Mock-safe no-role report smoke test.
- [ ] Isolated AD DS / DNS / DHCP integration lab; no production credentials or network.
- [ ] IIS, SQL Server, Exchange and Veeam read-only prerequisite modules.

## Latest evidence
Run #21: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46594458774
- Windows PowerShell 5.1.20348.5773 + Pester 5.9.0: 17/17 PASS.
- PowerShell 7.6.10 + Pester 5.9.0: 17/17 PASS.
- Ubuntu 26.04.1 LTS: Linux baseline/security, DNS failure, TCP closed/listener, deterministic timeout branch and PowerShell network smoke tests PASS; Rocky Linux 9 and Debian 13 container checks PASS.

## Acceptance gates
1. Static parsing and prohibited-command scan pass.
2. Unit tests pass on declared runtime matrix.
3. Smoke tests produce valid reports with no unexpected errors.
4. Integration tests run only in isolated disposable labs.
5. Portable package and SHA-256 manifest match committed source.


### W7 — AI-assisted cybersecurity / OpenAI Daybreak
- [ ] Study Daybreak architecture, Blue/Red capability boundaries and Trusted Access for Cyber.
- [ ] Study Codex Security plugin: standard/deep scans, code-change review, findings triage, remediation and reports.
- [ ] Study Codex Security CLI: prerequisites, authentication, dry-run, JSON/SARIF, coverage and output handling.
- [ ] Study governed CI integration, least privilege, secret isolation and cost controls.
- [ ] Evaluate a defensive pilot on non-sensitive SYSADMIN-LAB code only after access and zero-cost/approved pricing are confirmed.
- [ ] Produce go/no-go recommendation; no automatic patch merge or production deployment.
- [ ] Red-team capability remains theory-only until written scope, authorization and safeguards are approved.

Study plan: docs/DAYBREAK_CODEX_SECURITY_STUDY_PLAN.md
Official Daybreak overview, cybersecurity solutions, code-diff use case, deep-scan, threat-model, CLI quickstart and CI docs reviewed 2026-12-01. Product access and pricing are NOT VERIFIED for this account. No scan, dry-run, installation or activation performed.


Daybreak study plan: docs/DAYBREAK_CODEX_SECURITY_STUDY_PLAN.md
