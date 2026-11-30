#requires -Version 5.1
<#
.SYNOPSIS
  Opt-in, read-only Active Directory, DNS Server and DHCP Server inventory.
.DESCRIPTION
  Role-specific collection is disabled unless the matching Include switch is supplied.
  All operations are read-only Get-* queries. This script does not create, modify,
  delete, enable, disable, restart or reconfigure directory/network services.
  Reports can contain domain names, server names and scopes; protect the output.
#>
[CmdletBinding()]
param(
    [switch]$IncludeADDS,
    [switch]$IncludeDNS,
    [switch]$IncludeDHCP,
    [string]$OutputPath = (Join-Path $env:ProgramData ("SysAdminAssistant\DirectoryAudit\" + (Get-Date -Format 'yyyyMMdd_HHmmss')))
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
        IncludeADDS = [bool]$IncludeADDS
        IncludeDNS = [bool]$IncludeDNS
        IncludeDHCP = [bool]$IncludeDHCP
        ReadOnly = $true
    }
}
$errors = New-Object System.Collections.Generic.List[object]
function Invoke-DirectoryReadOnlySection {
    param([string]$Name,[scriptblock]$Action)
    try { $report[$Name] = @(& $Action) }
    catch {
        $report[$Name] = @()
        $errors.Add([pscustomobject]@{Section=$Name;Message=$_.Exception.GetBaseException().Message}) | Out-Null
    }
}
if ($IncludeADDS) {
    Invoke-DirectoryReadOnlySection -Name 'ADDomain' -Action {
        if (-not (Get-Command Get-ADDomain -ErrorAction SilentlyContinue)) { throw 'ActiveDirectory module or Get-ADDomain cmdlet unavailable.' }
        Get-ADDomain | Select-Object DNSRoot, NetBIOSName, DomainMode, Forest, PDCEmulator, RIDMaster, InfrastructureMaster
    }
    Invoke-DirectoryReadOnlySection -Name 'ADForest' -Action {
        Get-ADForest | Select-Object Name, ForestMode, RootDomain, SchemaMaster, DomainNamingMaster, Domains, GlobalCatalogs
    }
    Invoke-DirectoryReadOnlySection -Name 'DomainControllers' -Action {
        Get-ADDomainController -Filter * | Select-Object HostName, IPv4Address, Site, OperatingSystem, IsGlobalCatalog, IsReadOnly
    }
    Invoke-DirectoryReadOnlySection -Name 'ADReplication' -Action {
        $domain = Get-ADDomain
        Get-ADReplicationPartnerMetadata -Target $domain.DNSRoot -Scope Domain |
            Select-Object Server, Partner, LastReplicationSuccess, ConsecutiveReplicationFailures, LastReplicationResult
    }
}
if ($IncludeDNS) {
    Invoke-DirectoryReadOnlySection -Name 'DNSZones' -Action {
        if (-not (Get-Command Get-DnsServerZone -ErrorAction SilentlyContinue)) { throw 'DnsServer module or Get-DnsServerZone cmdlet unavailable.' }
        Get-DnsServerZone | Select-Object ZoneName, ZoneType, IsDsIntegrated, DynamicUpdate, ReplicationScope, IsPaused, IsShutdown
    }
    Invoke-DirectoryReadOnlySection -Name 'DNSForwarders' -Action {
        Get-DnsServerForwarder | Select-Object IPAddress, UseRootHint, Timeout, EnableReordering
    }
}
if ($IncludeDHCP) {
    Invoke-DirectoryReadOnlySection -Name 'DHCPScope' -Action {
        if (-not (Get-Command Get-DhcpServerv4Scope -ErrorAction SilentlyContinue)) { throw 'DHCPServer module or Get-DhcpServerv4Scope cmdlet unavailable.' }
        Get-DhcpServerv4Scope | Select-Object ScopeId, Name, State, StartRange, EndRange, SubnetMask, LeaseDuration
    }
    Invoke-DirectoryReadOnlySection -Name 'DHCPFailover' -Action {
        Get-DhcpServerv4Failover | Select-Object Name, PartnerServer, Mode, State, ScopeId
    }
}
$report.CollectionErrors = @($errors.ToArray())
$path = Join-Path $OutputPath 'DirectoryServicesBaseline.json'
$report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $path -Encoding UTF8
Write-Output "Report: $path"
Write-Output "Collection errors: $($errors.Count)"
if ($errors.Count -gt 0) { exit 2 }
exit 0
