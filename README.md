# SYSADMIN-LAB

Zero-cost CI laboratory for the SYSTEM ADMINISTRATOR ASSISTANT.

## Current validated target
- `src/Get-WindowsBaseline.ps1` — Skill 01 read-only Windows baseline collector v1.0.2.
- `tests/Get-WindowsBaseline.Tests.ps1` — Pester 5 suite: AST parse, read-only command policy scan, child-process report smoke test.
- `.github/workflows/windows-powershell-validation.yml` — manual Windows PowerShell 5.1 / PowerShell 7 CI.
- `docs/VALIDATION_RESULTS.md` — current test evidence and known limitations.

## Latest result
<https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46433580764>

- Windows PowerShell 5.1.20348.5773, Pester 5.9.0: 3/3 PASS, 0 collection errors.
- PowerShell 7.6.10, Pester 5.9.0: 3/3 PASS, 0 collection errors.

## Run CI
GitHub → Actions → Windows PowerShell validation → Run workflow. Check the explicit zero-cost confirmation. The workflow requires a public repository and uses only standard `windows-2022` runners. It is manual-only, time-limited, and does not upload artifacts.

## Local run
On Windows with Pester 5+ installed:
```powershell
Invoke-Pester ./tests/Get-WindowsBaseline.Tests.ps1
```

## Safety
The baseline script reads local system inventory and writes reports only to the selected output directory. Reports can include hostnames, domains, service identities, IP addresses, MAC addresses and hardware inventory. Never publish generated reports or real infrastructure configuration.

This CI validates Windows PowerShell runtime compatibility on a disposable Windows Server 2022 hosted runner. It is not a substitute for integration testing on actual Windows Server role hosts.
