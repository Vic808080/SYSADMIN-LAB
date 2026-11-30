#requires -Version 5.1
#requires -Modules Pester
Describe 'Get-WindowsBaseline' {
    BeforeAll {
        $script:Source = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/Get-WindowsBaseline.ps1'
        $script:Tokens = $null
        $script:Errors = $null
        $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:Source,[ref]$script:Tokens,[ref]$script:Errors)
    }
    It 'parses without AST errors' {
        $script:Errors | Should -BeNullOrEmpty
        $script:Ast | Should -Not -BeNullOrEmpty
    }
    It 'contains no known configuration-changing commands' {
        $forbidden = @('Set-Service','Start-Service','Stop-Service','Restart-Service','Set-NetFirewallProfile','Set-NetFirewallRule','Set-NetIPInterface','New-NetRoute','Remove-NetRoute','Set-ExecutionPolicy','Restart-Computer','Stop-Computer','Install-WindowsFeature','Uninstall-WindowsFeature')
        $commands = @($script:Ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true) | ForEach-Object {$_.GetCommandName()})
        foreach ($name in $forbidden) { $commands | Should -Not -Contain $name }
    }
    It 'exposes safe bounded parameters' {
        $names = @($script:Ast.ParamBlock.Parameters.Name.VariablePath.UserPath)
        $names | Should -Contain 'LookbackHours'
        $names | Should -Contain 'OutputPath'
    }
}
