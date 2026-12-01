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

function Get-TcpErrorCode {
    param([Parameter(Mandatory=$true)][System.Exception]$Exception)
    $socketException = $Exception.GetBaseException() -as [System.Net.Sockets.SocketException]
    if ($socketException) {
        switch ($socketException.SocketErrorCode.ToString()) {
            'ConnectionRefused' { return 'ConnectionRefused' }
            'TimedOut'          { return 'Timeout' }
            'HostNotFound'      { return 'DnsResolutionFailed' }
            'NoData'            { return 'DnsResolutionFailed' }
            'TryAgain'          { return 'DnsResolutionFailed' }
            'NetworkUnreachable'{ return 'NetworkUnreachable' }
            'HostUnreachable'   { return 'HostUnreachable' }
            default             { return 'ConnectionFailed' }
        }
    }
    return 'ConnectionFailed'
}

function Test-TcpEndpoint {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][string]$ComputerName,
        [Parameter(Mandatory=$true)][ValidateRange(1,65535)][int]$PortNumber,
        [Parameter(Mandatory=$true)][ValidateRange(100,30000)][int]$TimeoutMs,
        [scriptblock]$Probe
    )
    if ($Probe) {
        $probeResult = & $Probe $ComputerName $PortNumber $TimeoutMs
        return [pscustomobject]@{
            ComputerName=$ComputerName; Port=$PortNumber
            Success=[bool]$probeResult.Success
            ElapsedMs=[long]$probeResult.ElapsedMs
            ErrorCode=$probeResult.ErrorCode
            Error=$probeResult.Error
        }
    }

    $client = New-Object System.Net.Sockets.TcpClient
    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    $waitHandle = $null
    try {
        $async = $client.BeginConnect($ComputerName, $PortNumber, $null, $null)
        $waitHandle = $async.AsyncWaitHandle
        if (-not $waitHandle.WaitOne($TimeoutMs, $false)) {
            return [pscustomobject]@{
                ComputerName=$ComputerName; Port=$PortNumber; Success=$false
                ElapsedMs=[long]$watch.ElapsedMilliseconds
                ErrorCode='Timeout'; Error="TCP connection timed out after $TimeoutMs ms."
            }
        }
        $client.EndConnect($async)
        return [pscustomobject]@{
            ComputerName=$ComputerName; Port=$PortNumber; Success=$true
            ElapsedMs=[long]$watch.ElapsedMilliseconds; ErrorCode=$null; Error=$null
        }
    }
    catch {
        $baseException = $_.Exception.GetBaseException()
        return [pscustomobject]@{
            ComputerName=$ComputerName; Port=$PortNumber; Success=$false
            ElapsedMs=[long]$watch.ElapsedMilliseconds
            ErrorCode=(Get-TcpErrorCode -Exception $baseException)
            Error=$baseException.Message
        }
    }
    finally {
        $watch.Stop()
        if ($waitHandle) { $waitHandle.Close() }
        $client.Close()
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    if ([string]::IsNullOrWhiteSpace($OutputPath)) { throw 'OutputPath cannot be empty.' }
    if (-not (Test-Path -LiteralPath $OutputPath)) { New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null }

    $results = New-Object System.Collections.Generic.List[object]
    foreach ($hostName in $Target) {
        $addresses = @()
        $dnsError = $null
        try {
            $addresses = @([System.Net.Dns]::GetHostAddresses($hostName) | ForEach-Object { $_.IPAddressToString })
            if ($addresses.Count -eq 0) { throw 'DNS returned no addresses.' }
        }
        catch {
            $dnsError = $_.Exception.GetBaseException().Message
        }

        $results.Add([pscustomobject]@{
            Target=$hostName; Check='DNS'; Success=($addresses.Count -gt 0)
            Address=($addresses -join ';'); Port=$null; ElapsedMs=$null
            ErrorCode=$(if ($dnsError) { 'DnsResolutionFailed' } else { $null })
            Error=$dnsError
        }) | Out-Null

        if ($addresses.Count -eq 0) {
            foreach ($portNumber in $Port) {
                $results.Add([pscustomobject]@{
                    Target=$hostName; Check='TCP'; Success=$false; Address=$null
                    Port=$portNumber; ElapsedMs=0
                    ErrorCode='DnsResolutionFailed'
                    Error='TCP check skipped because DNS resolution failed.'
                }) | Out-Null
            }
            continue
        }

        foreach ($address in $addresses) {
            foreach ($portNumber in $Port) {
                $tcp = Test-TcpEndpoint -ComputerName $address -PortNumber $portNumber -TimeoutMs $TimeoutMilliseconds
                $results.Add([pscustomobject]@{
                    Target=$hostName; Check='TCP'; Success=$tcp.Success; Address=$address
                    Port=$portNumber; ElapsedMs=$tcp.ElapsedMs
                    ErrorCode=$tcp.ErrorCode; Error=$tcp.Error
                }) | Out-Null
            }
        }
    }

    $report = [ordered]@{
        SchemaVersion='1.1'
        Metadata = [pscustomobject]@{
            ComputerName=[Environment]::MachineName
            CollectedAt=(Get-Date).ToString('o')
            PowerShellVersion=$PSVersionTable.PSVersion.ToString()
            PSEdition=$PSVersionTable.PSEdition
            Targets=$Target; Ports=$Port
            TimeoutMilliseconds=$TimeoutMilliseconds; ReadOnly=$true
        }
        Results = @($results.ToArray())
    }
    $reportFile = Join-Path $OutputPath 'NetworkConnectivity.json'
    $report | ConvertTo-Json -Depth 7 | Set-Content -LiteralPath $reportFile -Encoding UTF8
    Write-Output "Report: $reportFile"
    Write-Output "Checks: $($results.Count)"
    return
}
