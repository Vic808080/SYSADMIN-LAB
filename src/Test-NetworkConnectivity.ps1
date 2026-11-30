#requires -Version 5.1
<#
.SYNOPSIS
  Read-only DNS and TCP connectivity checks for Windows and PowerShell 7 on Linux.
.DESCRIPTION
  Tests name resolution and TCP connection attempts. It does not change firewall,
  routing, DNS, interfaces, services or host configuration. Reports may contain
  internal names and addresses; keep them private.
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()][string[]]$Target = @('localhost'),
    [ValidateRange(1, 65535)][int[]]$Port = @(443),
    [ValidateRange(100, 30000)][int]$TimeoutMilliseconds = 2000,
    [string]$OutputPath = (Join-Path ([System.IO.Path]::GetTempPath()) ("SysAdminAssistant-Network-" + (Get-Date -Format 'yyyyMMdd_HHmmss')))
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
function Test-TcpEndpoint {
    param(
        [Parameter(Mandatory = $true)][string]$ComputerName,
        [Parameter(Mandatory = $true)][ValidateRange(1, 65535)][int]$PortNumber,
        [Parameter(Mandatory = $true)][ValidateRange(100, 30000)][int]$TimeoutMs
    )
    $client = New-Object System.Net.Sockets.TcpClient
    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $async = $client.BeginConnect($ComputerName, $PortNumber, $null, $null)
        $connected = $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)
        if (-not $connected) {
            return [pscustomobject]@{ ComputerName=$ComputerName; Port=$PortNumber; Reachable=$false; ElapsedMs=$watch.ElapsedMilliseconds; Error='Timeout' }
        }
        $client.EndConnect($async)
        return [pscustomobject]@{ ComputerName=$ComputerName; Port=$PortNumber; Reachable=$true; ElapsedMs=$watch.ElapsedMilliseconds; Error=$null }
    }
    catch {
        return [pscustomobject]@{ ComputerName=$ComputerName; Port=$PortNumber; Reachable=$false; ElapsedMs=$watch.ElapsedMilliseconds; Error=$_.Exception.GetBaseException().Message }
    }
    finally { $watch.Stop(); $client.Close() }
}
if ([string]::IsNullOrWhiteSpace($OutputPath)) { throw 'OutputPath cannot be empty.' }
if (-not (Test-Path -LiteralPath $OutputPath)) { New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null }
$results = New-Object System.Collections.Generic.List[object]
foreach ($hostName in $Target) {
    $addresses = @(); $dnsError = $null
    try { $addresses = @([System.Net.Dns]::GetHostAddresses($hostName) | ForEach-Object { $_.IPAddressToString }) }
    catch { $dnsError = $_.Exception.GetBaseException().Message }
    $results.Add([pscustomobject]@{ Target=$hostName; Check='DNS'; Success=($addresses.Count -gt 0); Addresses=($addresses -join ';'); Port=$null; ElapsedMs=$null; Error=$dnsError }) | Out-Null
    foreach ($portNumber in $Port) {
        $tcp = Test-TcpEndpoint -ComputerName $hostName -PortNumber $portNumber -TimeoutMs $TimeoutMilliseconds
        $results.Add([pscustomobject]@{ Target=$hostName; Check='TCP'; Success=$tcp.Reachable; Addresses=$null; Port=$portNumber; ElapsedMs=$tcp.ElapsedMs; Error=$tcp.Error }) | Out-Null
    }
}
$report = [ordered]@{
    Metadata = [pscustomobject]@{
        ComputerName=[Environment]::MachineName; CollectedAt=Get-Date
        PowerShellVersion=$PSVersionTable.PSVersion.ToString(); PSEdition=$PSVersionTable.PSEdition
        Targets=$Target; Ports=$Port; TimeoutMilliseconds=$TimeoutMilliseconds; ReadOnly=$true
    }
    Results = @($results.ToArray())
}
$reportFile = Join-Path $OutputPath 'NetworkConnectivity.json'
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $reportFile -Encoding UTF8
Write-Output "Report: $reportFile"
Write-Output "Checks: $($results.Count)"
exit 0
