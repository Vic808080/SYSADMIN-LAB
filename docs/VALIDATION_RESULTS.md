# Validation record

Date: 2026-11-30.

## Runtime evidence — full Skill 01 source v1.0.2
Successful workflow run #9:
https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46433580764

| Job | Runtime | Pester | Result | Collection errors |
|---|---|---|---|---|
| windows-powershell-51 | Windows PowerShell 5.1.20348.5773 (Desktop) | 5.9.0 | 3 passed, 0 failed, 0 skipped | 0 |
| powershell-7 | PowerShell 7.6.10 (Core) | 5.9.0 | 3 passed, 0 failed, 0 skipped | 0 |

Both jobs completed successfully. The smoke test launched the full baseline script in a child process, generated a JSON report and summary, verified the report structure, and required exit code 0. No optional collection section errors were recorded.

## Defect found and corrected
Run #8 exposed a real compatibility issue in NetworkConfiguration: an IPv4DefaultGateway object did not expose a NextHop property, causing the section to fail. The script was updated to check optional object properties before reading them and to safely handle missing gateway/DNS fields. The Pester smoke test now fails if NetworkConfiguration reports a collection error. Run #9 passed with zero collection errors in both runtimes.

## Initial workflow correction
Run #4 did not start tests because GitHub rejected the matrix context in a step shell property. The workflow was corrected to two explicit sequential jobs with literal shell values.

## Current scope
The repository now contains the complete Skill 01 baseline collector v1.0.2 and expanded Pester suite. Run #9 validates this full source on both Windows runtimes. This is a Windows Server 2022 hosted runner test; integration behavior on Windows Server 2016/2019/2022/2025 role hosts is still NOT VERIFIED.

No runtime reports were uploaded. No infrastructure configuration or secrets were published. No Azure resource or paid service was created.
