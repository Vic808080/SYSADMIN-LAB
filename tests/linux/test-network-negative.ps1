#requires -Version 7.0
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$root=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$source=Join-Path $root 'src/Test-NetworkConnectivity.ps1'
. $source
function Assert-True { param([bool]$Condition,[string]$Message) if(-not $Condition){throw $Message} }
$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("SysAdminLab-NetworkNegative-"+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    $dnsOut=Join-Path $temp 'dns'
    & $source -Target 'sysadmin-lab-negative.invalid' -Port 443 -OutputPath $dnsOut | Out-Null
    $dns=Get-Content (Join-Path $dnsOut 'NetworkConnectivity.json') -Raw | ConvertFrom-Json
    Assert-True (@($dns.Results | Where-Object {$_.Check -eq 'DNS' -and $_.ErrorCode -eq 'DnsResolutionFailed'}).Count -eq 1) 'Reserved .invalid name was not classified as DNS failure.'
    Assert-True (@($dns.Results | Where-Object {$_.Check -eq 'TCP' -and $_.ErrorCode -eq 'DnsResolutionFailed'}).Count -eq 1) 'TCP check was not skipped after DNS failure.'

    $closed=[System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback,0)
    $closed.Start(); $closedPort=([System.Net.IPEndPoint]$closed.LocalEndpoint).Port; $closed.Stop()
    $refusedOut=Join-Path $temp 'refused'
    & $source -Target '127.0.0.1' -Port $closedPort -OutputPath $refusedOut | Out-Null
    $refused=Get-Content (Join-Path $refusedOut 'NetworkConnectivity.json') -Raw | ConvertFrom-Json
    Assert-True (@($refused.Results | Where-Object {$_.Check -eq 'TCP' -and $_.ErrorCode -in @('ConnectionRefused','Timeout') -and -not $_.Success}).Count -eq 1) 'Closed local TCP endpoint did not return a stable failure classification.'

    $open=[System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback,0)
    $open.Start()
    try {
        $openPort=([System.Net.IPEndPoint]$open.LocalEndpoint).Port
        $openOut=Join-Path $temp 'open'
        & $source -Target '127.0.0.1' -Port $openPort -OutputPath $openOut | Out-Null
        $opened=Get-Content (Join-Path $openOut 'NetworkConnectivity.json') -Raw | ConvertFrom-Json
        Assert-True (@($opened.Results | Where-Object {$_.Check -eq 'TCP' -and $_.Success -and $_.Port -eq $openPort}).Count -eq 1) 'Local TCP listener was not detected.'
        $accepted=$open.AcceptTcpClient(); $accepted.Close()
    } finally { $open.Stop() }

    $waiter={param($WaitHandle,$TimeoutMs) return $false}
    $timeoutResult=Test-TcpEndpoint -ComputerName '127.0.0.1' -PortNumber 65000 -TimeoutMs 250 -WaitOperation $waiter
    Assert-True (-not $timeoutResult.Success -and $timeoutResult.ErrorCode -eq 'Timeout' -and $timeoutResult.Error -match 'timed out') 'TCP wait timeout branch failed.'
    $refusedSocket=[System.Net.Sockets.SocketException]::new([int][System.Net.Sockets.SocketError]::ConnectionRefused)
    $timeoutSocket=[System.Net.Sockets.SocketException]::new([int][System.Net.Sockets.SocketError]::TimedOut)
    Assert-True ((Get-TcpErrorCode -Exception $refusedSocket) -eq 'ConnectionRefused') 'ConnectionRefused mapping failed.'
    Assert-True ((Get-TcpErrorCode -Exception $timeoutSocket) -eq 'Timeout') 'Timeout mapping failed.'
    Write-Output 'PASS: DNS failure, TCP refused, TCP listener, timeout classification and JSON smoke tests.'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
