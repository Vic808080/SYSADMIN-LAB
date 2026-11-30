#requires -Version 5.1
#requires -Modules Pester
Describe 'Get-WindowsSecurityBaseline.ps1' {
    BeforeAll {
        $script:Source = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/Get-WindowsSecurityBaseline.ps1'
        $script:Tokens = $null; $script:ParseErrors = $null
        $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:Source,[ref]$script:Tokens,[ref]$script:ParseErrors)
    }
    It 'parses without AST errors' {
        $script:ParseErrors | Should -BeNullOrEmpty
        $script:Ast | Should -Not -BeNullOrEmpty
    }
    It 'contains no known security configuration mutation commands' {
        $forbidden = @('Set-NetFirewallProfile','Set-NetFirewallRule','Enable-NetFirewallRule','Disable-NetFirewallRule','Set-MpPreference','Update-MpSignature','Start-MpScan','Enable-BitLocker','Disable-BitLocker','Suspend-BitLocker','Resume-BitLocker','Set-ItemProperty','New-ItemProperty','Remove-ItemProperty','Set-LocalUser','Add-LocalGroupMember','Remove-LocalGroupMember','Set-ExecutionPolicy')
        $commands = @($script:Ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true) | ForEach-Object {$_.GetCommandName()} | Where-Object {$_})
        foreach ($name in $forbidden) { $commands | Should -Not -Contain $name }
    }
    It 'writes a report marked read-only' {
        $runtimePath = if ($PSVersionTable.PSEdition -eq 'Core') {(Get-Process -Id $PID).Path} else {Join-Path $PSHOME 'powershell.exe'}
        $output = Join-Path $TestDrive 'SecuritySmoke'
        $arguments = '-NoProfile -NonInteractive -File "{0}" -OutputPath "{1}"' -f $script:Source,$output
        $process = Start-Process -FilePath $runtimePath -ArgumentList $arguments -Wait -PassThru -NoNewWindow
        $process.ExitCode | Should -BeIn @(0,2)
        $reportPath = Join-Path $output 'WindowsSecurityBaseline.json'
        Test-Path -LiteralPath $reportPath | Should -BeTrue
        $report = Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
        $report.Metadata.ReadOnly | Should -BeTrue
        $report.PSObject.Properties.Name | Should -Contain 'FirewallProfiles'
        $report.PSObject.Properties.Name | Should -Contain 'CollectionErrors'
    }
}
