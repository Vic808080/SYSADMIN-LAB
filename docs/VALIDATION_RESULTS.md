# Validation record

Date: 2026-11-30.

## Full cross-platform CI — successful run #14
Workflow: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46452746480

| Job | Runtime | Test framework | Result |
|---|---|---|---|
| windows-powershell-51 | Windows PowerShell 5.1.20348.5773 (Desktop) | Pester 5.9.0 | 12 passed, 0 failed, 0 skipped |
| powershell-7 | PowerShell 7.6.10 (Core) on Windows Server 2022 runner | Pester 5.9.0 | 12 passed, 0 failed, 0 skipped |
| ubuntu-linux | Ubuntu 26.04.1 LTS, Bash 5.3.9, PowerShell 7.6.10 | Bash smoke + PowerShell smoke | PASS |

Windows suites cover:
1. Get-WindowsBaseline.ps1 — AST, read-only policy scan, child-process JSON report smoke test.
2. Test-NetworkConnectivity.ps1 — AST, prohibited mutation command scan, localhost DNS/TCP report smoke test.
3. Get-WindowsSecurityBaseline.ps1 — AST, prohibited security mutation scan, report generation and read-only marker.
4. Get-DirectoryServicesBaseline.ps1 — AST, prohibited AD/DNS/DHCP mutation scan, report generation with role switches omitted.

Windows reports: baseline collection errors 0; security baseline collection errors 0; directory baseline collection errors 0 when AD DS/DNS/DHCP switches are omitted. The last condition is intentional: no live domain/server role was queried on the hosted runner.

Ubuntu checks:
- Bash syntax validation of src/linux/get-linux-baseline.sh.
- Linux baseline report smoke test creates Summary.txt and CollectionErrors.txt.
- PowerShell network diagnostics on localhost create a valid JSON report and resolve localhost successfully.
- Runner reported Ubuntu 26.04.1 LTS, Bash 5.3.9, PowerShell 7.6.10.

## Earlier failures and fixes
- Run #10: Windows jobs passed; Linux smoke test failed because test path expansion was escaped and the collector was not invoked through Bash. Fixed Bash parameter expansion and explicit bash invocation.
- Run #12: Windows PowerShell 5.1 and PowerShell 7 passed; Linux smoke test failed with exit code 126 because the collector file is not executable in Git checkout. Fixed the test to invoke it through Bash.
- Run #13: all three jobs passed for Windows/network and Linux baseline/network smoke tests.
- Run #14: expanded four Pester suites; all Windows and Ubuntu jobs passed.

## Scope limitations
- CI uses ephemeral standard GitHub-hosted runners and is not a permanent VM.
- Linux compatibility currently has only Ubuntu 26.04.1 runner evidence. Rocky Linux and Debian are NOT VERIFIED.
- Directory-services script was tested for syntax, prohibited mutation commands and no-role report generation. Live AD DS, DNS Server, DHCP Server and replication queries are NOT VERIFIED.
- Windows security collector ran on the hosted Windows Server 2022 runner with zero collection errors, but this is not a substitute for testing on the user's actual endpoints or role servers.
- No production connectivity, domain credentials or infrastructure reports were used or uploaded.

No artifacts, secrets, or real infrastructure configuration were uploaded. No Azure resource or paid service was created.


## Linux security baseline — successful run #15
Workflow: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46454033888

Run #15 extended the Ubuntu job with:
- Bash syntax validation of src/linux/get-linux-security-baseline.sh.
- Report smoke test verifying LinuxSecurityBaseline.txt and CollectionErrors.txt.
- Checks for SSH service state, effective sshd security directives where sshd exists, UFW/firewalld/nftables availability/status, and sensitive configuration-file permission metadata.
- No changes are made to SSH, firewall, sudo, accounts or system configuration.

Results:
- Windows PowerShell 5.1.20348.5773 / Pester 5.9.0: 12 passed, 0 failed, 0 skipped.
- PowerShell 7.6.10 / Pester 5.9.0: 12 passed, 0 failed, 0 skipped.
- Ubuntu 26.04.1 LTS: Linux baseline PASS; Linux security baseline PASS; PowerShell network smoke PASS.
- All three jobs SUCCESS.

The Linux security report may contain security posture and file-permission details. It remains in the ephemeral runner and is not uploaded as an artifact.
