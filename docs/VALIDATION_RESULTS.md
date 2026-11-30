# Validation record

Date: 2026-11-30.

## Static preparation
- Repository visibility checked as public.
- Workflow trigger is manual-only.
- Runner is standard windows-2022.
- Checkout action pinned to a full commit SHA.
- Permissions: contents: read.
- No secrets or production configuration are required by the workflow.
- Source is designed as read-only inventory; reports stay on the ephemeral runner and are not uploaded.

## Runtime evidence — successful run #5
Workflow: https://github.com/Vic808080/SYSADMIN-LAB/actions/runs/46429470189

| Job | Runtime | Pester | Result |
|---|---|---|---|
| windows-powershell-51 | Windows PowerShell 5.1.20348.5773 (Desktop) | 5.9.0 | 3 passed, 0 failed, 0 skipped |
| powershell-7 | PowerShell 7.6.10 (Core) | 5.9.0 | 3 passed, 0 failed, 0 skipped |

Tests: PowerShell AST parse; static scan for known configuration-changing commands; bounded parameter presence. Both jobs completed successfully.

## Initial failure and correction
Run #4 did not start tests because GitHub rejected the matrix context in a step shell property. The workflow was corrected to two explicit sequential jobs with literal shell values. Run #5 passed.

## Scope limitation
This run validates only the bootstrap source currently committed in this repository. It does NOT validate the complete Get-WindowsBaseline.ps1 and expanded Pester test suite from portable package SYSADMIN_LAB_ZERO_COST_v1.0.1.zip. Synchronizing that complete source and rerunning CI is still required.

No runtime reports were uploaded. No infrastructure configuration or secrets were published. No Azure resource or paid service was created.
