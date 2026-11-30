#requires -Version 5.1
#requires -Modules Pester
Describe 'Test-NetworkConnectivity.ps1' {
    BeforeAll {
        $script:Source = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/Test-NetworkConnectivity.ps1'
        $script:Tokens = $null; $script:ParseErrors = $null
        $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:Source,[ref]$script:Tokens,[ref]$script:ParseErrors)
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
    It 'writes a valid localhost report without external connectivity' {
        $runtimePath = if ($PSVersionTable.PSEdition -eq 'Core') {(Get-Process -Id $PID).Path} else {Join-Path $PSHOME 'powershell.exe'}
        $output = Join-Path $TestDrive 'NetworkSmoke'
        $arguments = '-NoProfile -NonInteractive -File "{0}" -Target localhost -Port 1 -TimeoutMilliseconds 500 -OutputPath "{1}"' -f $script:Source,$output
        $process = Start-Process -FilePath $runtimePath -ArgumentList $arguments -Wait -PassThru -NoNewWindow
        $process.ExitCode | Should -Be 0
        $reportPath = Join-Path $output 'NetworkConnectivity.json'
        Test-Path -LiteralPath $reportPath | Should -BeTrue
        $report = Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
        $report.Metadata.ReadOnly | Should -BeTrue
        @($report.Results | Where-Object {$_.Check -eq 'DNS' -and $_.Success}).Count | Should -Be 1
        @($report.Results | Where-Object {$_.Check -eq 'TCP' -and $_.Port -eq 1}).Count | Should -Be 1
    }
}
