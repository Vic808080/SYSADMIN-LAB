# SYSADMIN-LAB

Zero-cost CI laboratory for the SYSTEM ADMINISTRATOR ASSISTANT.

## Current modules
- src/Get-WindowsBaseline.ps1 — read-only Windows baseline v1.0.2.
- src/Get-WindowsSecurityBaseline.ps1 — firewall, Defender, BitLocker, UAC and local Administrators inventory.
- src/Get-DirectoryServicesBaseline.ps1 — opt-in, read-only AD DS, DNS Server and DHCP Server inventory.
- src/Test-NetworkConnectivity.ps1 — cross-platform DNS/TCP checks with stable error classification and versioned JSON reports.
- tests/Test-NetworkConnectivity.Tests.ps1 and tests/linux/test-network-negative.ps1 — DNS failure, closed TCP endpoint, local listener and timeout/refusal classification tests.
- src/linux/get-linux-baseline.sh — read-only Linux system inventory.
- src/linux/get-linux-security-baseline.sh — SSH, firewall and sensitive configuration permission inventory.
- tests/ — Pester and Bash validation suites.
- .github/workflows/windows-powershell-validation.yml — manual Windows and Ubuntu CI.

## Latest verified result
Run #21: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46594458774

- Windows PowerShell 5.1.20348.5773 + Pester 5.9.0: 17/17 PASS.
- PowerShell 7.6.10 + Pester 5.9.0: 17/17 PASS.
- Ubuntu 26.04.1 LTS + Bash 5.3.9: Linux baseline and security smoke tests PASS.
- Rocky Linux 9 and Debian 13 pinned container smoke tests: PASS.
- Ubuntu PowerShell 7.6.10: DNS failure, closed TCP endpoint, local listener, deterministic timeout branch and JSON report tests PASS.

See docs/VALIDATION_RESULTS.md, docs/LAB_ROADMAP.md and docs/DAYBREAK_CODEX_SECURITY_STUDY_PLAN.md.

## Run CI
GitHub → Actions → Cross-platform system administrator lab validation → Run workflow. Confirm public repository and standard free hosted runner. Workflow is manual-only, time-limited, and uses standard hosted runners only.

## Safety
Scripts collect information and write reports only; they do not change operating-system, network, security or directory configuration. Reports may contain hostnames, domains, service identities, IP addresses, MAC addresses, user/group names and hardware inventory. Never publish generated reports or actual infrastructure configuration.

The CI suite validates generic code on ephemeral hosted runners. It does not validate live AD DS/DNS/DHCP, Rocky Linux/Debian, or the user's production environment.

## AI-assisted cybersecurity study
- OpenAI Daybreak / Codex Security study plan: [docs/DAYBREAK_CODEX_SECURITY_STUDY_PLAN.md](docs/DAYBREAK_CODEX_SECURITY_STUDY_PLAN.md).
- Defensive-first scope: Daybreak Blue and Codex Security. Daybreak Red remains theory-only until written authorization and safeguards are approved.
- No plugin/CLI installed, no credentials configured and no scan or dry-run executed. Access and pricing remain unverified; project budget remains EUR 0.00/month.
