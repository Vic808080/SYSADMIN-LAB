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


## Immutable Linux container matrix — successful run #18
Workflow: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46456570948

The Ubuntu job now runs both Linux baseline and Linux security smoke tests inside pinned public container images:
- Rocky Linux 9: sha256:03303863808e9cd79f0c58c833db3e5f9cde9f2abe16804a267b05dc54af86e4
- Debian 13: sha256:3cda3ca472ce45507a5109c6a3907093e24d9ae67d55954c9a07a45665dafba2

Run #18 verified both immutable image pulls and all four container smoke tests:
- Rocky Linux 9: baseline PASS; security baseline PASS.
- Debian 13: baseline PASS; security baseline PASS.

Full workflow results:
- Windows PowerShell 5.1.20348.5773 / Pester 5.9.0: 12 passed, 0 failed, 0 skipped.
- PowerShell 7.6.10 / Pester 5.9.0: 12 passed, 0 failed, 0 skipped.
- Ubuntu 26.04.1 LTS: native Linux baseline PASS, Linux security baseline PASS, network diagnostics PASS, Rocky Linux 9 and Debian 13 container smoke tests PASS.
- All three jobs SUCCESS.

Scope: container smoke tests validate syntax and report generation in those images. They do not validate full systemd, kernel, firewall, package-management or role behavior on dedicated Rocky/Debian VMs.


## Network diagnostics negative/positive coverage — successful run #20
Date: 2026-12-01
Workflow: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46593905081

Changes in this block:
- DNS resolution is performed once per target. If resolution fails, dependent TCP checks are recorded as skipped with ErrorCode=DnsResolutionFailed.
- TCP checks use resolved IP addresses, avoiding a second implicit DNS lookup during connection attempts.
- Added stable ErrorCode values: ConnectionRefused, Timeout, DnsResolutionFailed, NetworkUnreachable, HostUnreachable, ConnectionFailed.
- Added SchemaVersion 1.1 and ISO-8601 CollectedAt timestamp.
- Added Address and ErrorCode fields to result records.
- Added a dot-source-safe test seam: functions can be loaded without running collection.
- Script now returns normally rather than terminating a caller's PowerShell session with exit.

Tests:
- Reserved .invalid DNS failure: DNS failure classified; TCP marked skipped with DnsResolutionFailed.
- Closed local TCP endpoint: returns a stable unsuccessful result. Windows hosted runner may silently filter loopback connection attempts, so ConnectionRefused or Timeout are both valid transport outcomes.
- Local TCP listener: connection detected successfully.
- Socket error mapping unit checks: ConnectionRefused and TimedOut map to stable codes.
- JSON schema, ReadOnly marker, ISO timestamp, elapsed-time and error fields checked.

Run #19 exposed the hosted Windows runner's closed-loopback-port behavior: the first version expected ConnectionRefused only, but the runner did not provide a refusal response within the timeout. The test was corrected to accept either explicit refusal or a timeout while independently verifying both socket error mappings. This is an environment-specific test adjustment, not a weakening of the requirement that the closed endpoint must not be reported as reachable.

Run #20 results:
- Windows PowerShell 5.1.20348.5773 + Pester 5.9.0: 16 passed, 0 failed, 0 skipped.
- PowerShell 7.6.10 + Pester 5.9.0: 16 passed, 0 failed, 0 skipped.
- Ubuntu 26.04.1 LTS: network negative/positive fixtures PASS.
- Ubuntu Linux baseline and security smoke tests PASS.
- Rocky Linux 9 and Debian 13 pinned container baseline/security tests PASS.
- Cross-platform network report smoke test PASS.
- All three workflow jobs SUCCESS.

Run #20 validates diagnostics and report generation on the stated hosted environments. It does not claim that every OS/firewall combination returns the same TCP failure subtype.


## Deterministic TCP wait-timeout branch — successful run #21
Date: 2026-12-01
Workflow: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46594458774

The TCP diagnostic function now accepts an internal optional wait-operation delegate. Production behavior continues to use the real async socket wait handle. Tests inject a deterministic "wait expired" result to execute the actual timeout branch without depending on external routes or firewall timing.

Additional checks:
- Actual Test-TcpEndpoint timeout branch returns Success=false, ErrorCode=Timeout and a timeout message.
- Stable mapping of SocketError.ConnectionRefused and SocketError.TimedOut.
- The previous closed local endpoint test remains OS-tolerant: it must be unsuccessful and may be ConnectionRefused or Timeout depending on whether the runner rejects or silently filters loopback traffic.

Run #21 results:
- Windows PowerShell 5.1.20348.5773 + Pester 5.9.0: 17 passed, 0 failed, 0 skipped.
- PowerShell 7.6.10 + Pester 5.9.0: 17 passed, 0 failed, 0 skipped.
- Ubuntu 26.04.1 LTS: DNS failure, closed endpoint, local listener, actual timeout branch and JSON smoke tests PASS.
- Linux baseline/security checks PASS.
- Rocky Linux 9 and Debian 13 pinned container checks PASS.
- All three workflow jobs SUCCESS.

Test scope note: timeout branch is deterministically exercised by injecting the wait result. This validates script timeout handling and reporting, not a real external network path timing out.
