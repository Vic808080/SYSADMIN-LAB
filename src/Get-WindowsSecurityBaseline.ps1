#requires -Version 5.1
<#
.SYNOPSIS
  Read-only Windows security posture inventory.
.DESCRIPTION
  Reads firewall profiles, Microsoft Defender status, BitLocker volume status,
  UAC policy and local Administrators group membership where available.
  Does not enable, disable, repair or change any security control.
  Output may contain account names and machine identifiers; protect the report.
#>
[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $env:ProgramData ("SysAdminAssistant\SecurityAudit\" + (Get-Date -Format 'yyyyMMdd_HHmmss')))
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($OutputPath)) { throw 'OutputPath cannot be empty.' }
if (-not (Test-Path -LiteralPath $OutputPath)) { New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null }
$report = [ordered]@{
    Metadata = [pscustomobject]@{
        ComputerName = $env:COMPUTERNAME
        CollectedAt = Get-Date
        PowerShellVersion = $PSVersionTable.PSVersion.ToString()
        PSEdition = $PSVersionTable.PSEdition
        ReadOnly = $true
    }
}
$errors = New-Object System.Collections.Generic.List[object]
$sections = [ordered]@{
    FirewallProfiles = {
        if (-not (Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue)) { throw 'Get-NetFirewallProfile unavailable.' }
        Get-NetFirewallProfile | Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction, NotifyOnListen, LogAllowed, LogBlocked
    }
    DefenderStatus = {
        if (-not (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue)) { throw 'Get-MpComputerStatus unavailable.' }
        Get-MpComputerStatus | Select-Object AMServiceEnabled, AntivirusEnabled, AntispywareEnabled, RealTimeProtectionEnabled, BehaviorMonitorEnabled, IoavProtectionEnabled, AntivirusSignatureVersion, AntivirusSignatureLastUpdated
    }
    BitLockerVolumes = {
        if (-not (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue)) { throw 'Get-BitLockerVolume unavailable.' }
        Get-BitLockerVolume | Select-Object MountPoint, VolumeType, VolumeStatus, ProtectionStatus, EncryptionMethod, EncryptionPercentage
    }
    UACPolicy = {
        $path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
        $item = Get-ItemProperty -LiteralPath $path -ErrorAction Stop
        [pscustomobject]@{
            EnableLUA = $item.EnableLUA
            ConsentPromptBehaviorAdmin = $item.ConsentPromptBehaviorAdmin
            PromptOnSecureDesktop = $item.PromptOnSecureDesktop
            RegistryPath = $path
        }
    }
    LocalAdministrators = {
        if (-not (Get-Command Get-LocalGroup -ErrorAction SilentlyContinue)) { throw 'LocalAccounts module unavailable.' }
        $group = Get-LocalGroup -SID 'S-1-5-32-544' -ErrorAction Stop
        Get-LocalGroupMember -Group $group.Name | Select-Object Name, ObjectClass, PrincipalSource
    }
}
foreach ($section in $sections.GetEnumerator()) {
    try { $report[$section.Key] = @(& $section.Value) }
    catch {
        $report[$section.Key] = @()
        $errors.Add([pscustomobject]@{ Section=$section.Key; Message=$_.Exception.GetBaseException().Message }) | Out-Null
    }
}
$report.CollectionErrors = @($errors.ToArray())
$path = Join-Path $OutputPath 'WindowsSecurityBaseline.json'
$report | ConvertTo-Json -Depth 7 | Set-Content -LiteralPath $path -Encoding UTF8
Write-Output "Report: $path"
Write-Output "Collection errors: $($errors.Count)"
if ($errors.Count -gt 0) { exit 2 }
exit 0
