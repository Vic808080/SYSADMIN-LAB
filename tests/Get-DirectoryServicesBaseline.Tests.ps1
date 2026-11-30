#requires -Version 5.1
#requires -Modules Pester
Describe 'Get-DirectoryServicesBaseline.ps1' {
    BeforeAll {
        $script:Source = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/Get-DirectoryServicesBaseline.ps1'
        $script:Tokens = $null; $script:ParseErrors = $null
        $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:Source,[ref]$script:Tokens,[ref]$script:ParseErrors)
    }
    It 'parses without AST errors' {
        $script:ParseErrors | Should -BeNullOrEmpty
        $script:Ast | Should -Not -BeNullOrEmpty
    }
    It 'contains no known AD, DNS or DHCP mutation commands' {
        $forbidden = @('New-ADUser','Set-ADUser','Remove-ADUser','New-ADGroup','Set-ADGroup','Remove-ADGroup','Add-ADGroupMember','Remove-ADGroupMember','Set-ADAccountPassword','Unlock-ADAccount','Enable-ADAccount','Disable-ADAccount','New-DnsServerZone','Set-DnsServerZone','Remove-DnsServerZone','Add-DnsServerResourceRecord','Set-DnsServerResourceRecord','Remove-DnsServerResourceRecord','Add-DhcpServerv4Scope','Set-DhcpServerv4Scope','Remove-DhcpServerv4Scope','Add-DhcpServerv4Reservation','Set-DhcpServerv4OptionValue','Restart-Service','Stop-Service','Set-Service')
        $commands = @($script:Ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true) | ForEach-Object {$_.GetCommandName()} | Where-Object {$_})
        foreach ($name in $forbidden) { $commands | Should -Not -Contain $name }
    }
    It 'writes a read-only report when role collection switches are omitted' {
        $runtimePath = if ($PSVersionTable.PSEdition -eq 'Core') {(Get-Process -Id $PID).Path} else {Join-Path $PSHOME 'powershell.exe'}
        $output = Join-Path $TestDrive 'DirectorySmoke'
        $arguments = '-NoProfile -NonInteractive -File "{0}" -OutputPath "{1}"' -f $script:Source,$output
        $process = Start-Process -FilePath $runtimePath -ArgumentList $arguments -Wait -PassThru -NoNewWindow
        $process.ExitCode | Should -Be 0
        $reportPath = Join-Path $output 'DirectoryServicesBaseline.json'
        Test-Path -LiteralPath $reportPath | Should -BeTrue
        $report = Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
        $report.Metadata.ReadOnly | Should -BeTrue
        $report.Metadata.IncludeADDS | Should -BeFalse
        $report.Metadata.IncludeDNS | Should -BeFalse
        $report.Metadata.IncludeDHCP | Should -BeFalse
    }
}
