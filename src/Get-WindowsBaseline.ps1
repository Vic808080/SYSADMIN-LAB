#requires -Version 5.1
<#
.SYNOPSIS
  Read-only Windows baseline collector for troubleshooting.
.DESCRIPTION
  Reads OS, computer, memory, disk, service and network inventory.
  Writes a JSON report only; it does not change Windows configuration.
  The report may contain sensitive infrastructure identifiers.
#>
[CmdletBinding()]
param(
    [ValidateRange(1,720)][int]$LookbackHours = 24,
    [string]$OutputPath = (Join-Path $env:ProgramData ("SysAdminAssistant\Audit\" + (Get-Date -Format 'yyyyMMdd_HHmmss')))
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($OutputPath)) { throw 'OutputPath cannot be empty.' }
if (-not (Test-Path -LiteralPath $OutputPath)) {
    New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
}

$errors = New-Object System.Collections.Generic.List[object]
$report = [ordered]@{
    Metadata = [pscustomobject]@{
        ComputerName = $env:COMPUTERNAME
        CollectedAt = Get-Date
        PowerShellVersion = $PSVersionTable.PSVersion.ToString()
        PSEdition = $PSVersionTable.PSEdition
        LookbackHours = $LookbackHours
    }
}

$sections = [ordered]@{
    OperatingSystem = { Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber, OSArchitecture, LastBootUpTime }
    ComputerSystem = { Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer, Model, Domain, PartOfDomain, NumberOfLogicalProcessors, TotalPhysicalMemory }
    Processors = { Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors, LoadPercentage }
    LogicalDisks = { Get-CimInstance Win32_LogicalDisk | Select-Object DeviceID, FileSystem, Size, FreeSpace }
    Services = { Get-CimInstance Win32_Service | Select-Object Name, State, StartMode, StartName }
    NetworkAdapters = {
        if (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue) {
            Get-NetAdapter | Select-Object Name, Status, LinkSpeed, MacAddress
        } else { throw 'Get-NetAdapter is unavailable.' }
    }
    FirewallProfiles = {
        if (Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue) {
            Get-NetFirewallProfile | Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction
        } else { throw 'Get-NetFirewallProfile is unavailable.' }
    }
}

foreach ($section in $sections.GetEnumerator()) {
    try { $report[$section.Key] = @(& $section.Value) }
    catch {
        $report[$section.Key] = @()
        $errors.Add([pscustomobject]@{ Section=$section.Key; Message=$_.Exception.Message }) | Out-Null
    }
}
$report.CollectionErrors = @($errors.ToArray())
$reportPath = Join-Path $OutputPath 'WindowsBaseline.json'
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $reportPath -Encoding UTF8
Write-Output "Report: $reportPath"
if ($errors.Count -gt 0) { exit 2 }
exit 0
