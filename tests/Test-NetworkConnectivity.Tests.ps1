#requires -Version 5.1
#requires -Modules Pester
Describe 'Test-NetworkConnectivity.ps1' {
    BeforeAll {
        $script:Source = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/Test-NetworkConnectivity.ps1'
        $script:Tokens = $null; $script:ParseErrors = $null
        $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:Source,[ref]$script:Tokens,[ref]$script:ParseErrors)
        . $script:Source
    }
    It 'parses without AST errors' {
        $script:ParseErrors | Should -BeNullOrEmpty
        $script:Ast | Should -Not -BeNullOrEmpty
    }
    It 'contains no network or firewall configuration mutation commands' {
        $forbidden = @('Set-NetFirewallProfile','Set-NetFirewallRule','Enable-NetFirewallRule','Disable-NetFirewallRule','Set-NetIPInterface','New-NetRoute','Remove-NetRoute','Set-DnsClientServerAddress','Restart-Service','Set-Service')
        $commands = @($script:Ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true) | ForEach-Object {$_.GetCommandName()} | Where-Object {$_})
        foreach ($name in $forbidden) { $commands | Should -Not -Contain $name }
    }
    It 'classifies a reserved invalid DNS name and skips dependent TCP checks' {
        $output = Join-Path $TestDrive 'DnsFailure'
        & $script:Source -Target 'sysadmin-lab-negative.invalid' -Port 443 -OutputPath $output | Out-Null
        $report = Get-Content -LiteralPath (Join-Path $output 'NetworkConnectivity.json') -Raw | ConvertFrom-Json
        @($report.Results | Where-Object {$_.Check -eq 'DNS' -and -not $_.Success -and $_.ErrorCode -eq 'DnsResolutionFailed'}).Count | Should -Be 1
        @($report.Results | Where-Object {$_.Check -eq 'TCP' -and $_.ErrorCode -eq 'DnsResolutionFailed'}).Count | Should -Be 1
    }
    It 'classifies a locally refused TCP connection' {
        $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback,0)
        $listener.Start()
        $port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
        $listener.Stop()
        $output = Join-Path $TestDrive 'TcpRefused'
        & $script:Source -Target '127.0.0.1' -Port $port -OutputPath $output | Out-Null
        $report = Get-Content -LiteralPath (Join-Path $output 'NetworkConnectivity.json') -Raw | ConvertFrom-Json
        @($report.Results | Where-Object {$_.Check -eq 'TCP' -and $_.ErrorCode -eq 'ConnectionRefused' -and -not $_.Success}).Count | Should -Be 1
    }
    It 'detects a local TCP listener' {
        $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback,0)
        $listener.Start()
        try {
            $port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
            $output = Join-Path $TestDrive 'TcpOpen'
            & $script:Source -Target '127.0.0.1' -Port $port -OutputPath $output | Out-Null
            $report = Get-Content -LiteralPath (Join-Path $output 'NetworkConnectivity.json') -Raw | ConvertFrom-Json
            @($report.Results | Where-Object {$_.Check -eq 'TCP' -and $_.Success -and $_.Port -eq $port}).Count | Should -Be 1
            $accepted = $listener.AcceptTcpClient()
            $accepted.Close()
        }
        finally { $listener.Stop() }
    }
    It 'classifies a controlled timeout result consistently' {
        $probe = {
            param($ComputerName,$PortNumber,$TimeoutMs)
            [pscustomobject]@{Success=$false;ElapsedMs=$TimeoutMs;ErrorCode='Timeout';Error="TCP connection timed out after $TimeoutMs ms."}
        }
        $result = Test-TcpEndpoint -ComputerName '127.0.0.1' -PortNumber 65000 -TimeoutMs 250 -Probe $probe
        $result.Success | Should -BeFalse
        $result.ErrorCode | Should -Be 'Timeout'
        $result.ElapsedMs | Should -Be 250
    }
    It 'writes a versioned JSON report with ISO timestamp and explicit error fields' {
        $output = Join-Path $TestDrive 'Schema'
        & $script:Source -Target 'localhost' -Port 1 -TimeoutMilliseconds 500 -OutputPath $output | Out-Null
        $report = Get-Content -LiteralPath (Join-Path $output 'NetworkConnectivity.json') -Raw | ConvertFrom-Json
        $report.SchemaVersion | Should -Be '1.1'
        $report.Metadata.ReadOnly | Should -BeTrue
        { [datetime]::Parse($report.Metadata.CollectedAt) } | Should -Not -Throw
        $report.Results[0].PSObject.Properties.Name | Should -Contain 'ErrorCode'
        $report.Results[0].PSObject.Properties.Name | Should -Contain 'ElapsedMs'
    }
}
