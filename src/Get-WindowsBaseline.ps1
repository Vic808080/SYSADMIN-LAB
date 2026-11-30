<#
.SYNOPSIS
    Read-only baseline collection for Windows Server / Windows client troubleshooting.

.DESCRIPTION
    Collects host identity, OS/build, PowerShell runtime, installed hotfix inventory,
    services, storage, network configuration, firewall profiles, selected event metadata,
    and pending-reboot indicators.

    The script does NOT change services, registry, firewall, updates, roles, accounts,
    network settings, or system configuration. It writes report files only to OutputPath.

    Event message text is intentionally excluded to reduce the chance of exporting
    sensitive data embedded in event messages. Review and protect the report folder.

.COMPATIBILITY
    Windows PowerShell 5.1 and PowerShell 7 on Windows.
    Designed for Windows Server 2016-2025 and Windows 10/11.
    Individual cmdlets/features vary by OS build and installed modules.

.EXAMPLE
    powershell.exe -NoProfile -File .\Get-WindowsBaseline.ps1

.EXAMPLE
    pwsh.exe -NoProfile -File .\Get-WindowsBaseline.ps1 -LookbackHours 72 -MaxEventsPerLog 500

.NOTES
    Version: 1.0.2
    Status: Runtime-tested on GitHub windows-2022 with Windows PowerShell 5.1 and PowerShell 7; optional platform-specific sections may report collection errors.
    Run elevated for fuller event/service/role visibility. Do not change execution policy
    globally just to run this script; follow the organization's script-control policy.
#>

[CmdletBinding()]
param(
    [ValidateRange(1, 720)]
    [int]$LookbackHours = 24,

    [ValidateRange(1, 2000)]
    [int]$MaxEventsPerLog = 200,

    [string]$OutputPath = (Join-Path -Path $env:ProgramData -ChildPath ("SysAdminAssistant\Audit\" + (Get-Date -Format 'yyyyMMdd_HHmmss')))
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$script:CollectionErrors = New-Object System.Collections.Generic.List[object]
$script:Report = [ordered]@{}

function Add-CollectionError {
    param(
        [Parameter(Mandatory = $true)][string]$Section,
        [Parameter(Mandatory = $true)][string]$Message
    )

    $script:CollectionErrors.Add([pscustomobject]@{
        Time    = Get-Date
        Section = $Section
        Message = $Message
    }) | Out-Null
}

function Invoke-ReadOnlySection {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][scriptblock]$Action
    )

    try {
        $items = @(& $Action)
        $script:Report[$Name] = $items
    }
    catch {
        Add-CollectionError -Section $Name -Message $_.Exception.Message
        $script:Report[$Name] = @()
    }
}

function Test-IsAdministrator {
    try {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($identity)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    }
    catch {
        return $false
    }
}

try {
    if ([string]::IsNullOrWhiteSpace($OutputPath)) {
        throw 'OutputPath is empty.'
    }

    if (-not (Test-Path -LiteralPath $OutputPath)) {
        New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
    }

    $startTime = (Get-Date).AddHours(-$LookbackHours)
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $computer = Get-CimInstance -ClassName Win32_ComputerSystem

    $script:Report['Metadata'] = [pscustomobject]@{
        ComputerName       = $env:COMPUTERNAME
        CollectedAt        = Get-Date
        CollectionUser     = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        IsAdministrator    = Test-IsAdministrator
        LookbackHours      = $LookbackHours
        MaxEventsPerLog    = $MaxEventsPerLog
        PowerShellVersion  = $PSVersionTable.PSVersion.ToString()
        PSEdition          = $PSVersionTable.PSEdition
        PSHome             = $PSHOME
        ProcessBitness     = [IntPtr]::Size * 8
        TimeZone           = (Get-TimeZone).Id
        OutputPath         = $OutputPath
        Scope              = 'Local computer; read-only system inventory; report files are written to OutputPath'
    }

    Invoke-ReadOnlySection -Name 'OperatingSystem' -Action {
        $item = Get-CimInstance -ClassName Win32_OperatingSystem
        [pscustomobject]@{
            Caption        = $item.Caption
            Version        = $item.Version
            BuildNumber    = $item.BuildNumber
            OSArchitecture = $item.OSArchitecture
            InstallDate    = $item.InstallDate
            LastBootUpTime = $item.LastBootUpTime
            LocalDateTime  = $item.LocalDateTime
            UptimeDays     = [math]::Round(((Get-Date) - $item.LastBootUpTime).TotalDays, 2)
            WindowsDirectory = $item.WindowsDirectory
            SystemDrive    = $item.SystemDrive
        }
    }

    Invoke-ReadOnlySection -Name 'ComputerSystem' -Action {
        Get-CimInstance -ClassName Win32_ComputerSystem |
            Select-Object Manufacturer, Model, Domain, PartOfDomain, DomainRole,
                NumberOfLogicalProcessors, TotalPhysicalMemory, SystemType
    }

    Invoke-ReadOnlySection -Name 'Processors' -Action {
        Get-CimInstance -ClassName Win32_Processor |
            Select-Object Name, Manufacturer, NumberOfCores, NumberOfLogicalProcessors,
                MaxClockSpeed, LoadPercentage
    }

    Invoke-ReadOnlySection -Name 'Memory' -Action {
        $memory = Get-CimInstance -ClassName Win32_OperatingSystem
        [pscustomobject]@{
            TotalVisibleMemoryGB = [math]::Round($memory.TotalVisibleMemorySize / 1MB, 2)
            FreePhysicalMemoryGB = [math]::Round($memory.FreePhysicalMemory / 1MB, 2)
            TotalVirtualMemoryGB = [math]::Round($memory.TotalVirtualMemorySize / 1MB, 2)
            FreeVirtualMemoryGB  = [math]::Round($memory.FreeVirtualMemory / 1MB, 2)
            FreePageFileGB       = [math]::Round($memory.FreeSpaceInPagingFiles / 1MB, 2)
        }
    }

    Invoke-ReadOnlySection -Name 'PowerShellRuntime' -Action {
        $PSVersionTable.GetEnumerator() |
            ForEach-Object {
                [pscustomobject]@{ Name = $_.Key; Value = [string]$_.Value }
            }
    }

    Invoke-ReadOnlySection -Name 'ExecutionPolicy' -Action {
        Get-ExecutionPolicy -List |
            Select-Object Scope, ExecutionPolicy
    }

    Invoke-ReadOnlySection -Name 'InstalledHotfixes' -Action {
        Get-HotFix |
            Sort-Object -Property InstalledOn -Descending |
            Select-Object -First 50 HotFixID, Description, InstalledBy, InstalledOn
    }

    Invoke-ReadOnlySection -Name 'Services' -Action {
        Get-CimInstance -ClassName Win32_Service |
            Sort-Object -Property Name |
            Select-Object Name, DisplayName, State, StartMode, StartName, ProcessId
    }

    Invoke-ReadOnlySection -Name 'AutomaticServicesNotRunning' -Action {
        Get-CimInstance -ClassName Win32_Service |
            Where-Object { $_.StartMode -eq 'Auto' -and $_.State -ne 'Running' } |
            Sort-Object -Property Name |
            Select-Object Name, DisplayName, State, StartMode, StartName
    }

    Invoke-ReadOnlySection -Name 'Volumes' -Action {
        if (Get-Command -Name Get-Volume -ErrorAction SilentlyContinue) {
            Get-Volume |
                Select-Object DriveLetter, FileSystemLabel, FileSystem, DriveType,
                    HealthStatus, OperationalStatus, Size, SizeRemaining
        }
        else {
            throw 'Get-Volume cmdlet is unavailable in this environment.'
        }
    }

    Invoke-ReadOnlySection -Name 'LogicalDisks' -Action {
        Get-CimInstance -ClassName Win32_LogicalDisk |
            Select-Object DeviceID, VolumeName, DriveType, FileSystem, Size, FreeSpace,
                @{Name='FreePercent';Expression={
                    if ($_.Size -gt 0) { [math]::Round(($_.FreeSpace / $_.Size) * 100, 2) } else { $null }
                }}
    }

    Invoke-ReadOnlySection -Name 'PhysicalDisks' -Action {
        if (Get-Command -Name Get-PhysicalDisk -ErrorAction SilentlyContinue) {
            Get-PhysicalDisk |
                Select-Object FriendlyName, MediaType, BusType, HealthStatus,
                    OperationalStatus, Size
        }
        else {
            throw 'Get-PhysicalDisk cmdlet is unavailable; storage provider may not expose physical disks.'
        }
    }

    Invoke-ReadOnlySection -Name 'NetworkAdapters' -Action {
        if (Get-Command -Name Get-NetAdapter -ErrorAction SilentlyContinue) {
            Get-NetAdapter |
                Select-Object Name, InterfaceDescription, Status, LinkSpeed, MacAddress,
                    InterfaceIndex
        }
        else {
            throw 'Get-NetAdapter cmdlet is unavailable.'
        }
    }

    Invoke-ReadOnlySection -Name 'NetworkConfiguration' -Action {
        if (Get-Command -Name Get-NetIPConfiguration -ErrorAction SilentlyContinue) {
            Get-NetIPConfiguration |
                ForEach-Object {
                    $configuration = $_
                    $ipv4Addresses = @()
                    $ipv6Addresses = @()
                    $ipv4Gateways = @()
                    $dnsServers = @()

                    if ($null -ne $configuration.IPv4Address) {
                        $ipv4Addresses = @($configuration.IPv4Address | ForEach-Object { $_.IPAddress })
                    }
                    if ($null -ne $configuration.IPv6Address) {
                        $ipv6Addresses = @($configuration.IPv6Address | ForEach-Object { $_.IPAddress })
                    }
                    if ($null -ne $configuration.IPv4DefaultGateway) {
                        $ipv4Gateways = @(
                            $configuration.IPv4DefaultGateway | ForEach-Object {
                                $nextHop = $_.PSObject.Properties['NextHop']
                                if ($null -ne $nextHop) { [string]$nextHop.Value }
                            }
                        )
                    }
                    if ($null -ne $configuration.DNSServer) {
                        foreach ($dnsServer in @($configuration.DNSServer)) {
                            $serverAddresses = $dnsServer.PSObject.Properties['ServerAddresses']
                            if ($null -ne $serverAddresses) {
                                $dnsServers += @($serverAddresses.Value)
                            }
                        }
                    }

                    [pscustomobject]@{
                        InterfaceAlias = $configuration.InterfaceAlias
                        InterfaceIndex = $configuration.InterfaceIndex
                        IPv4Address    = ($ipv4Addresses -join ';')
                        IPv6Address    = ($ipv6Addresses -join ';')
                        IPv4Gateway    = ($ipv4Gateways -join ';')
                        DNSServers     = ($dnsServers -join ';')
                    }
                }
        }
        else {
            throw 'Get-NetIPConfiguration cmdlet is unavailable.'
        }
    }

    Invoke-ReadOnlySection -Name 'IPv4Routes' -Action {
        if (Get-Command -Name Get-NetRoute -ErrorAction SilentlyContinue) {
            Get-NetRoute -AddressFamily IPv4 |
                Sort-Object -Property RouteMetric |
                Select-Object DestinationPrefix, NextHop, InterfaceAlias, RouteMetric, State
        }
        else {
            throw 'Get-NetRoute cmdlet is unavailable.'
        }
    }

    Invoke-ReadOnlySection -Name 'FirewallProfiles' -Action {
        if (Get-Command -Name Get-NetFirewallProfile -ErrorAction SilentlyContinue) {
            Get-NetFirewallProfile |
                Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction,
                    NotifyOnListen, LogAllowed, LogBlocked, LogFileName
        }
        else {
            throw 'Get-NetFirewallProfile cmdlet is unavailable.'
        }
    }

    Invoke-ReadOnlySection -Name 'WindowsFeatures' -Action {
        if (Get-Command -Name Get-WindowsFeature -ErrorAction SilentlyContinue) {
            Get-WindowsFeature |
                Where-Object { $_.InstallState -eq 'Installed' } |
                Select-Object Name, DisplayName, FeatureType, InstallState
        }
        else {
            throw 'Get-WindowsFeature is unavailable; this is expected on client editions or when ServerManager is not installed.'
        }
    }

    Invoke-ReadOnlySection -Name 'DefenderStatus' -Action {
        if (Get-Command -Name Get-MpComputerStatus -ErrorAction SilentlyContinue) {
            Get-MpComputerStatus |
                Select-Object AMServiceEnabled, AntivirusEnabled, AntispywareEnabled,
                    RealTimeProtectionEnabled, BehaviorMonitorEnabled, IoavProtectionEnabled,
                    AntivirusSignatureVersion, AntivirusSignatureLastUpdated,
                    QuickScanAge, FullScanAge
        }
        else {
            throw 'Get-MpComputerStatus unavailable; Defender module/provider may be absent or managed by another security product.'
        }
    }

    Invoke-ReadOnlySection -Name 'PendingRebootIndicators' -Action {
        $paths = @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
        )

        $signals = New-Object System.Collections.Generic.List[string]
        foreach ($path in $paths) {
            if (Test-Path -LiteralPath $path) {
                $signals.Add($path) | Out-Null
            }
        }

        $sessionManagerPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
        try {
            $sessionManager = Get-ItemProperty -LiteralPath $sessionManagerPath -ErrorAction Stop
            $pendingRenameProperty = $sessionManager.PSObject.Properties['PendingFileRenameOperations']
            if ($null -ne $pendingRenameProperty -and $pendingRenameProperty.Value) {
                $signals.Add(($sessionManagerPath + '\PendingFileRenameOperations')) | Out-Null
            }
        }
        catch {
            Add-CollectionError -Section 'PendingRebootIndicators' -Message ('Unable to query Session Manager reboot indicator: ' + $_.Exception.Message)
        }

        [pscustomobject]@{
            PendingRebootIndicator = ($signals.Count -gt 0)
            Signals                = ($signals -join ';')
            Note                   = 'Heuristic only. Validate with servicing state and change history; absence of these keys does not prove no restart is pending.'
        }
    }

    Invoke-ReadOnlySection -Name 'RemoteDesktopConfiguration' -Action {
        $path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
        $value = Get-ItemProperty -LiteralPath $path -Name fDenyTSConnections
        [pscustomobject]@{
            fDenyTSConnections = $value.fDenyTSConnections
            RdpEnabledByRegistry = ($value.fDenyTSConnections -eq 0)
            Note = 'Registry value only; firewall, policy, listener, NLA and network reachability are not tested.'
        }
    }

    Invoke-ReadOnlySection -Name 'RecentSystemEvents' -Action {
        try {
            Get-WinEvent -FilterHashtable @{
                LogName   = 'System'
                StartTime = $startTime
                Level     = @(1, 2, 3)
            } -MaxEvents $MaxEventsPerLog -ErrorAction Stop |
                Select-Object TimeCreated, Id, LevelDisplayName, ProviderName, LogName
        }
        catch {
            if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { return @() }
            throw
        }
    }

    Invoke-ReadOnlySection -Name 'RecentApplicationEvents' -Action {
        try {
            Get-WinEvent -FilterHashtable @{
                LogName   = 'Application'
                StartTime = $startTime
                Level     = @(1, 2, 3)
            } -MaxEvents $MaxEventsPerLog -ErrorAction Stop |
                Select-Object TimeCreated, Id, LevelDisplayName, ProviderName, LogName
        }
        catch {
            if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { return @() }
            throw
        }
    }

    $script:Report['CollectionErrors'] = @($script:CollectionErrors.ToArray())

    $jsonPath = Join-Path $OutputPath 'WindowsBaseline.json'
    $script:Report | ConvertTo-Json -Depth 7 |
        Set-Content -LiteralPath $jsonPath -Encoding UTF8

    foreach ($sectionName in @(
        'Services', 'AutomaticServicesNotRunning', 'Volumes', 'LogicalDisks',
        'PhysicalDisks', 'NetworkAdapters', 'NetworkConfiguration', 'IPv4Routes',
        'FirewallProfiles', 'WindowsFeatures', 'DefenderStatus',
        'RecentSystemEvents', 'RecentApplicationEvents', 'InstalledHotfixes',
        'CollectionErrors'
    )) {
        $sectionData = @($script:Report[$sectionName])
        if ($sectionData.Count -gt 0) {
            $csvPath = Join-Path $OutputPath ($sectionName + '.csv')
            $sectionData | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8
        }
    }

    $summary = @(
        'SYSTEM ADMINISTRATOR ASSISTANT - WINDOWS BASELINE'
        ('Computer: ' + $env:COMPUTERNAME)
        ('Collected: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'))
        ('PowerShell: ' + $PSVersionTable.PSVersion + ' (' + $PSVersionTable.PSEdition + ')')
        ('Administrator: ' + (Test-IsAdministrator))
        ('Lookback hours: ' + $LookbackHours)
        ('Collection errors/warnings: ' + $script:CollectionErrors.Count)
        ('JSON report: ' + $jsonPath)
        ''
        'IMPORTANT: collection is read-only except for writing report files.'
        'A collection error does not necessarily mean the target system is faulty.'
        'Review collection errors and correlate events with the incident timeline.'
    )
    $summaryPath = Join-Path $OutputPath 'Summary.txt'
    $summary | Set-Content -LiteralPath $summaryPath -Encoding UTF8

    Write-Host ''
    Write-Host 'Collection completed.' -ForegroundColor Green
    Write-Host ('Output: ' + $OutputPath)
    Write-Host ('Collection errors/warnings: ' + $script:CollectionErrors.Count)

    if ($script:CollectionErrors.Count -gt 0) {
        Write-Warning 'Some optional or privileged sections could not be collected. Review CollectionErrors.csv and WindowsBaseline.json.'
        exit 2
    }

    exit 0
}
catch {
    Write-Error ('Fatal collection error: ' + $_.Exception.Message)
    exit 1
}
