#requires -Version 5.1
#requires -Modules Pester

Describe 'Get-WindowsBaseline.ps1' {
    BeforeAll {
        $script:BaselineScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/Get-WindowsBaseline.ps1'
        if (-not (Test-Path -LiteralPath $script:BaselineScript -PathType Leaf)) {
            throw "Baseline script not found: $script:BaselineScript"
        }

        $script:Tokens = $null
        $script:ParseErrors = $null
        $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile(
            $script:BaselineScript,
            [ref]$script:Tokens,
            [ref]$script:ParseErrors
        )
    }

    It 'parses without PowerShell AST errors in the current runtime' {
        $script:ParseErrors | Should -BeNullOrEmpty
        $script:Ast | Should -Not -BeNullOrEmpty
    }

    It 'contains no known Windows configuration mutation cmdlets' {
        $forbidden = @(
            'Start-Service', 'Stop-Service', 'Restart-Service', 'Set-Service',
            'Set-ItemProperty', 'New-ItemProperty', 'Remove-ItemProperty',
            'Set-NetFirewallRule', 'Enable-NetFirewallRule', 'Disable-NetFirewallRule',
            'Set-NetIPInterface', 'New-NetRoute', 'Remove-NetRoute', 'Reset-NetAdapter',
            'Set-ExecutionPolicy', 'Install-WindowsFeature', 'Uninstall-WindowsFeature',
            'Restart-Computer', 'Stop-Computer', 'Clear-EventLog', 'Remove-EventLog'
        )

        $commands = @(
            $script:Ast.FindAll(
                { param($node) $node -is [System.Management.Automation.Language.CommandAst] },
                $true
            ) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ }
        )

        foreach ($name in $forbidden) {
            $commands | Should -Not -Contain $name
        }
    }

    It 'runs in a child process and writes a readable JSON report' {
        $runtimePath = if ($PSVersionTable.PSEdition -eq 'Core') {
            (Get-Process -Id $PID).Path
        }
        else {
            Join-Path $PSHOME 'powershell.exe'
        }

        if (-not (Test-Path -LiteralPath $runtimePath -PathType Leaf)) {
            throw "PowerShell executable not found: $runtimePath"
        }

        $output = Join-Path $TestDrive 'BaselineSmokeTest'
        $arguments = '-NoProfile -NonInteractive -File "{0}" -LookbackHours 1 -MaxEventsPerLog 10 -OutputPath "{1}"' -f $script:BaselineScript, $output
        $process = Start-Process -FilePath $runtimePath -ArgumentList $arguments -Wait -PassThru -NoNewWindow

        $process.ExitCode | Should -Be 0
        (Test-Path -LiteralPath (Join-Path $output 'WindowsBaseline.json')) | Should -BeTrue
        (Test-Path -LiteralPath (Join-Path $output 'Summary.txt')) | Should -BeTrue

        $report = Get-Content -LiteralPath (Join-Path $output 'WindowsBaseline.json') -Raw | ConvertFrom-Json
        $report.Metadata.ComputerName | Should -Not -BeNullOrEmpty
        $report.Metadata.PowerShellVersion | Should -Not -BeNullOrEmpty
        $report.PSObject.Properties.Name | Should -Contain 'CollectionErrors'
        @($report.CollectionErrors | Where-Object { $_.Section -eq 'NetworkConfiguration' }) | Should -BeNullOrEmpty

        if (@($report.CollectionErrors).Count -gt 0) {
            Write-Host 'Optional collection section errors (section names only):'
            foreach ($item in @($report.CollectionErrors)) {
                Write-Host (" - {0}: {1}" -f $item.Section, $item.Message)
            }
        }

        foreach ($section in @('RecentSystemEvents', 'RecentApplicationEvents')) {
            foreach ($event in @($report.$section)) {
                $event.PSObject.Properties.Name | Should -Not -Contain 'Message'
            }
        }
    }
}
