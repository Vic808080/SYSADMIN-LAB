# SYSADMIN-LAB

Zero-cost CI laboratory for the SYSTEM ADMINISTRATOR ASSISTANT.

## Scope
This repository validates generic PowerShell source in disposable GitHub-hosted Windows environments. It contains no production configuration, credentials, diagnostic reports, or real infrastructure identifiers.

## First test target
- `src/Get-WindowsBaseline.ps1`: read-only local Windows baseline collector.
- `tests/Get-WindowsBaseline.Tests.ps1`: Pester 5 tests.
- `.github/workflows/windows-powershell-validation.yml`: manual Windows PowerShell 5.1 / PowerShell 7 CI.

## Run CI
GitHub → Actions → Windows PowerShell validation → Run workflow. Check the explicit zero-cost confirmation. The workflow requires a public repository and uses only standard `windows-2022` runners. It is manual-only, time-limited, and does not upload artifacts.

## Local run
On Windows with Pester 5+ installed:
```powershell
Invoke-Pester ./tests/Get-WindowsBaseline.Tests.ps1
```

## Safety
The script reads local system inventory and writes a JSON report to the chosen output directory. Reports can include hostnames, domain, user, services, IP addresses and hardware inventory. Never publish generated reports.

This CI is a runtime compatibility check, not a substitute for testing on actual Windows Server role hosts.
