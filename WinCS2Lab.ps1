<#
.SYNOPSIS
    WinCS2Lab v3.0.2 - Universal Windows 11 CS2 Optimization, Privacy, Penalty Software Audit & Native NVIDIA Auto-OC Suite
    Run directly from PowerShell (Administrator recommended):
        irm https://raw.githubusercontent.com/WinOptimusPrime/WinCS2Lab/main/WinCS2Lab.ps1 | iex

.DESCRIPTION
    Single-file, zero-dependency, anti-cheat-safe Windows 11 fine-tuning suite built for
    Counter-Strike 2 & FACEIT enthusiasts on universal Intel, AMD, NVIDIA & Ethernet hardware.
    Launches a dark-mode WPF desktop dashboard by default.

    NOTE ON EXPECTATIONS: On a fresh, clean Windows 11 install, OS tweaks deliver subtle incremental
    consistency gains (~2-5%). However, most real gaming PCs are NOT clean - RGB suites, overlays,
    auto-clippers, sensor pollers, Edge/UWP background apps & telemetry tasks often steal 10-25% of
    1% low FPS. WinCS2Lab trims Windows bloat, flags third-party FPS-draining apps with estimated %
    impact (never auto-uninstalling your apps), and adds optional stock-voltage NVIDIA Auto-OC.

    Includes:
      - Auto-hardware & CS2 discovery (real P+E Intel Hybrid/Arrow Lake topology, AMD Ryzen/Dual-CCD X3D,
        GPU, RAM EXPO/XMP speed, NVMe, Steam/cs2.exe, Wired Ethernet vs Wi-Fi competitive check)
      - 1-Click Full CS2 Optimize:
          * CPU-intelligent Power Plan (native Balanced + Best Performance Overlay; Intel Thread Director
            HeteroPolicy/SchedPolicy tuning on hybrid CPUs; AMD 3D V-Cache service protection on Dual-CCD X3D)
          * NVMe / Disk / AHCI / Wake Timers / PCIe ASPM / USB Selective Suspend & Hub Power Saving OFF
          * Mouse Zero-Acceleration (Pointer Precision OFF), crisp Keyboard repeat & StickyKeys/FilterKeys OFF
          * Display Max Hz, MPO ON, HAGS ON, CS2 High DPI fix, DirectX Flip-Model + VRR merge & High-Perf GPU
          * Game Mode ON, Game Bar & DVR OFF, DWM Transparency OFF, Widgets/Bing/Copilot/AI/Recall & Edge Bg OFF
          * Steam Client WebView low-overhead tuning (GPUAccel/H264/SmoothScroll OFF; Shift+Tab intact)
          * Safe Windows 11 bloatware (29 apps) & Recall cleanup (keeps Store, Xbox, OneDrive, Outlook safe)
          * RAM & Kernel (powercfg /h off, DisablePagingExecutive, MMAgent, EnablePrefetcher=0, EnableSuperfetch=0, LongPaths)
          * GlobalTimerResolutionRequests=1, PowerThrottlingOff=1, MMCSS Games priority
          * Hardware-safe PCIe MSI Mode across GPU, USB xHCI, NIC & HD Audio (only where MSI key already exists)
          * 40+ safe non-essential services (smart physical-printer Spooler check + strict Wi-Fi guard)
            + 75 verified periodic telemetry/CPU-spike scheduled tasks + 120+ privacy/AI/telemetry policies
          * Targeted Windows Defender exclusions for CS2 & FACEIT (Real-Time Protection stays 100% ON)
          * NVIDIA DRS CS2 profile (Max Perf, Uncapped FPS, Unlimited Shader Cache, VSync Off, High-Perf Texture; Reflex-safe)
          * Vendor-agnostic Low-Jitter Ethernet NIC profile (Realtek, Intel I219/I225/I226, Killer, Marvell, Broadcom; TX/RX=512)
            + OS UDP URO/USO OFF + AFD 1500 + Safe BBRv2 with IPv4/IPv6 loopbacklargemtu=disable + 6 live stress tests
      - Live Penalty Software Scanner (shown only when installed) + CS2 cs2_video.txt optimal config & Reflex
      - 1-Click Intelligent Native NVIDIA Auto-OC via NVML (zero Afterburner; skips AMD/Intel GPUs cleanly)
      - Built-in Match-Day Utilities: Topology-aware Steam No-Core-0, CS2 Match Mode, Clean All GPU/CS2 Shader Caches
      - Automatic System Restore Point + Immutable Read-Only JSON baseline backup + 100% 1-Click Factory Revert

.NOTES
    License: MIT
    Compatibility: Windows 11 / Windows 10 (PowerShell 5.1 & PowerShell 7+)
    Anti-Cheat Safe: Preserves VBS, HVCI, Secure Boot, TPM 2.0, Defender RTP, FACEIT AC, VAC, Vanguard.
#>

[CmdletBinding()]
param(
    [switch]$AuditOnly,
    [switch]$ApplyAll,
    [switch]$ApplyGpuOC,
    [switch]$Revert,
    [switch]$TestGuiLoad
)

$ErrorActionPreference = 'Continue'
$script:Version           = '3.0.2'
$script:DataDir           = Join-Path $env:USERPROFILE 'WinCS2Lab'
$script:ProtectedDir      = Join-Path $env:ProgramFiles 'WinCS2Lab'
$script:ProtectedOcScript = Join-Path $script:ProtectedDir 'Apply_GPU_OC_AtLogon.ps1'
$script:BackupPath        = Join-Path $script:DataDir 'baseline_backup.json'
$script:DrsBakDir         = Join-Path $script:DataDir 'nvidia_drs_backup'
$script:LogPath           = Join-Path $script:DataDir 'wincs2lab.log'
$script:OcTaskName        = 'WinCS2Lab_Apply_GPU_OC_AtLogon'

if (-not (Test-Path $script:DataDir)) {
    New-Item -Path $script:DataDir -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null
}

#region --- Target Definitions (Services & Periodic CPU-Spike Scheduled Tasks) ---

function Get-PlatformPowerProfile {
    # Distinguishes laptops/mobile devices (with internal batteries) from desktops (including desktops with USB UPS)
    $isLaptop = $false
    $hasBattery = $false
    $onAcPower = $true
    try {
        $enc = @(Get-CimInstance Win32_SystemEnclosure -ErrorAction SilentlyContinue)
        $laptopChassis = @(8, 9, 10, 11, 14, 30, 31, 32)
        foreach ($e in $enc) {
            if ($e.ChassisTypes) {
                foreach ($ct in @($e.ChassisTypes)) {
                    if ($laptopChassis -contains [int]$ct) { $isLaptop = $true }
                }
            }
        }
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cs -and ($cs.PCSystemType -in @(2, 8))) { $isLaptop = $true }
        $bats = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
        if ($bats.Count -gt 0) {
            $nonUpsBats = @($bats | Where-Object { ([string]$_.Name + ' ' + [string]$_.Description + ' ' + [string]$_.Caption) -notmatch '\bUPS\b|Uninterruptible' })
            if ($nonUpsBats.Count -gt 0) {
                $hasBattery = $true
                if (-not $isLaptop) { $isLaptop = $true }
                $onBattery = [bool]($nonUpsBats | Where-Object { [int]$_.BatteryStatus -eq 1 })
                if ($onBattery) { $onAcPower = $false }
            }
        }
    } catch {}
    return [PSCustomObject]@{
        IsLaptop   = $isLaptop
        HasBattery = $hasBattery
        OnAcPower  = $onAcPower
    }
}

function Test-OsDriveIsSsd {
    # Checks ONLY the actual Windows OS drive (C:) so an external/secondary SSD never misclassifies an HDD boot drive
    try {
        $sysLetter = ([string]$env:SystemDrive).TrimEnd(':').Substring(0, 1)
        $part = Get-Partition -DriveLetter $sysLetter -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($part) {
            $disk = Get-Disk -Number $part.DiskNumber -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($disk) {
                $pd = Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { [string]$_.DeviceId -eq [string]$disk.Number } | Select-Object -First 1
                if ($pd) {
                    if ($pd.MediaType -match 'HDD' -or ($pd.SpindleSpeed -and [int]$pd.SpindleSpeed -gt 0)) { return $false }
                    if ($pd.MediaType -match 'SSD|SCM' -or $pd.BusType -eq 'NVMe' -or ($null -ne $pd.SpindleSpeed -and [int]$pd.SpindleSpeed -eq 0)) { return $true }
                    return $false
                }
                if ($disk.BusType -eq 'NVMe') { return $true }
            }
        }
    } catch {}
    return $false
}

function Test-HasPhysicalPrinter {
    # Inspects HKLM local printers, HKCU network/SMB printer connections (works even when Spooler is stopped) + Win32_Printer fallback
    $virtNameRx = '^(Microsoft Print to PDF|Microsoft XPS Document Writer|Microsoft Office Document Image Writer|OneNote.*|Fax|Send To OneNote.*|Adobe PDF|Foxit.*PDF|CutePDF.*|PDFCreator|PDF24.*|Bullzip.*|PrimoPDF.*|doPDF.*|Nitro PDF.*|Snagit.*|NovaPDF.*|WPS PDF.*|AnyDesk Printer|TeamViewer.*|Webex Document Loader)$'
    $virtPortRx = '^(PORTPROMPT:|SHRFAX:|NUL:|FILE:)'
    $regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Print\Printers'
    if (Test-Path $regPath) {
        foreach ($sub in @(Get-ChildItem -Path $regPath -ErrorAction SilentlyContinue)) {
            $props = Get-ItemProperty -Path $sub.PSPath -ErrorAction SilentlyContinue
            $pName = if ($props -and $props.Name) { [string]$props.Name } else { [string]$sub.PSChildName }
            $pPort = if ($props -and $props.Port) { [string]$props.Port } else { '' }
            if ($pName -and ($pName -notmatch $virtNameRx) -and (-not $pPort -or $pPort -notmatch $virtPortRx)) {
                return $true
            }
        }
    }
    $hkcuConn = 'HKCU:\Printers\Connections'
    if (Test-Path $hkcuConn) {
        $netPrn = @(Get-ChildItem -Path $hkcuConn -ErrorAction SilentlyContinue)
        if ($netPrn.Count -gt 0) { return $true }
    }
    try {
        foreach ($wp in @(Get-CimInstance Win32_Printer -ErrorAction SilentlyContinue)) {
            $pName = [string]$wp.Name
            $pPort = [string]$wp.PortName
            if ($pName -and ($pName -notmatch $virtNameRx) -and (-not $pPort -or $pPort -notmatch $virtPortRx)) {
                return $true
            }
        }
    } catch {}
    return $false
}

function Get-WinCS2ServiceTargets([bool]$WiredOnlyNoWifi, [bool]$HasPhysicalPrinter = $true, [bool]$OsDriveIsSsd = $true) {
    $targets = [ordered]@{
        'DiagTrack'                 = 'Disabled'
        'WerSvc'                    = 'Disabled'
        'WSAIFabricSvc'             = 'Disabled'
        'DusmSvc'                   = 'Disabled'
        'DPS'                       = 'Disabled'
        'WdiSystemHost'             = 'Disabled'
        'PcaSvc'                    = 'Disabled'
        'InventorySvc'              = 'Disabled'
        'TrkWks'                    = 'Disabled'
        'whesvc'                    = 'Disabled'
        'DisplayEnhancementService' = 'Disabled'
        'SSDPSRV'                   = 'Disabled'
        'lmhosts'                   = 'Disabled'
        'lfsvc'                     = 'Disabled'
        'RemoteRegistry'            = 'Disabled'
        'CscService'                = 'Disabled'
        'tzautoupdate'              = 'Disabled'
        'SEMgrSvc'                  = 'Disabled'
        'shpamsvc'                  = 'Disabled'
        'CDPSvc'                    = 'Disabled'
        'MapsBroker'                = 'Disabled'
        'RetailDemo'                = 'Disabled'
        'WMPNetworkSvc'             = 'Disabled'
        'wisvc'                     = 'Disabled'
        'RemoteAccess'              = 'Disabled'
        'NetTcpPortSharing'         = 'Disabled'
        'AppVClient'                = 'Disabled'
        'UevAgentService'           = 'Disabled'
        'logi_lamparray_service'    = 'Disabled'
        'WSearch'                   = 'Manual'
        'StiSvc'                    = 'Manual'
        'edgeupdate'                = 'Manual'
        'WpnService'                = 'Manual'
        'DsSvc'                     = 'Manual'
        'ShellHWDetection'          = 'Manual'
        'RasMan'                    = 'Manual'
        'SstpSvc'                   = 'Manual'
        'LanmanServer'              = 'Manual'
    }
    if ($OsDriveIsSsd) {
        $targets['SysMain'] = 'Disabled'
    }
    if (-not $HasPhysicalPrinter) {
        $targets['Spooler'] = 'Disabled'
    }
    if ($WiredOnlyNoWifi) {
        $targets['WlanSvc']       = 'Manual'
        $targets['RmSvc']         = 'Manual'
        $targets['WFDSConMgrSvc'] = 'Disabled'
    }
    return $targets
}

function Get-WinCS2PolicyTargets {
    # Universal, zero-breakage Windows 11 Telemetry, Privacy, AI/Recall, Search, GameDVR & Edge Background policies
    # (Deliberately preserves Clipboard History, Edge Passwords/Autofill/Sign-in, Printer Spooler & local File Search)
    return @(
        # Telemetry & Feedback
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'AllowTelemetry';                 Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'LimitDumpCollection';            Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'LimitDiagnosticLogCollection';   Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'DisableOneSettingsDownloads';    Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'AllowDeviceNameInTelemetry';     Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'DoNotShowFeedbackNotifications'; Val = 1 },
        # Cloud Consumer Content & Activity Upload
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';   Name = 'DisableWindowsConsumerFeatures';       Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';   Name = 'DisableCloudOptimizedContent';         Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';   Name = 'DisableConsumerAccountStateContent';   Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System';         Name = 'PublishUserActivities';                Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System';         Name = 'UploadUserActivities';                 Val = 0 },
        # Windows Search Web / Cortana / Cloud Spikes (local file search stays intact!)
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCortana';                Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'CortanaConsent';              Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowSearchToUseLocation';    Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableWebSearch';            Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCloudSearch';            Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCortanaAboveLock';       Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'EnableDynamicContentInWSB';   Val = 0 },
        # Windows 11 AI / Recall / Click-to-Do / AI Actions Background Overhead
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI';      Name = 'DisableClickToDo';            Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI';      Name = 'DisableAIDataAnalysis';       Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI';      Name = 'AllowRecallEnablement';       Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI';      Name = 'TurnOffSavingSnapshots';      Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI';      Name = 'DisableSettingsAgent';        Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer';       Name = 'HideAIActionsMenu';           Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer';       Name = 'DisableSearchBoxSuggestions'; Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer';       Name = 'DisableGraphRecentItems';     Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy';     Name = 'LetAppsAccessGenerativeAI';   Val = 2 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy';     Name = 'LetAppsAccessSystemAIModels'; Val = 2 },
        # Machine-level Game DVR Policy (Game Mode stays ON)
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR';        Name = 'AllowGameDVR';                Val = 0 },
        # Microsoft Edge Background & Startup Boost Killer (preserves Edge bookmarks, passwords, sync & autofill)
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'StartupBoostEnabled';                Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'BackgroundModeEnabled';              Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'DiagnosticData';                     Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'UserFeedbackAllowed';                Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'HubsSidebarEnabled';                 Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'EdgeShoppingAssistantEnabled';       Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'ShowRecommendationsEnabled';         Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'ShowMicrosoftRewards';               Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'NewTabPageBingChatEnabled';          Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'WebWidgetAllowed';                   Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'SearchbarAllowed';                   Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'EdgeCollectionsEnabled';             Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'Microsoft365CopilotChatIconEnabled'; Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'CopilotPageContext';                 Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'CopilotCDPPageContext';              Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'EdgeHistoryAISearchEnabled';         Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'AIGenThemesEnabled';                 Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge';                   Name = 'BuiltInAIAPIsEnabled';               Val = 0 },
        # Per-User Privacy, Footprint Reduction & Start/Explorer Cleanliness
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot';                                Name = 'TurnOffWindowsCopilot';                        Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI';                                     Name = 'DisableAIFeaturesInNotepad';                   Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI';                                     Name = 'SetMaximumStorageSpaceForSnapshots';           Val = 0 },
        @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI';                                     Name = 'DisableAIDataAnalysis';                        Val = 1 },
        @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI';                                     Name = 'TurnOffSavingSnapshots';                       Val = 1 },
        @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI';                                     Name = 'DisableClickToDo';                             Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';                                  Name = 'DisableSoftLanding';                           Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';                                  Name = 'DisableTailoredExperiencesWithDiagnosticData'; Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo';                               Name = 'DisabledByGroupPolicy';                        Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System';                                        Name = 'EnableActivityFeed';                           Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat';                                     Name = 'AITEnable';                                    Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat';                                     Name = 'DisableInventory';                             Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows';                                     Name = 'CEIPEnable';                                   Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting';                       Name = 'Disabled';                                     Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection';                 Name = 'AllowTelemetry';                               Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection';                 Name = 'MaxTelemetryAllowed';                          Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'TaskbarDa';                                    Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'Start_ShowRecommendations';                    Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'Start_TrackProgs';                             Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search';                                  Name = 'BingSearchEnabled';                            Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings';                          Name = 'IsDynamicSearchBoxEnabled';                    Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings';                          Name = 'IsDeviceSearchHistoryEnabled';                 Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'RotatingLockScreenEnabled';                    Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-338380Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-314563Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\InputPersonalization';                                           Name = 'RestrictImplicitInkCollection';                Val = 1 },
        @{ Path = 'HKCU:\Software\Microsoft\InputPersonalization';                                           Name = 'RestrictImplicitTextCollection';               Val = 1 },
        @{ Path = 'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore';                          Name = 'HarvestContacts';                              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Personalization\Settings';                                       Name = 'AcceptedPrivacyPolicy';                        Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy';                    Name = 'HasAccepted';                                  Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo';                         Name = 'Enabled';                                      Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy';                                 Name = 'TailoredExperiencesWithDiagnosticDataEnabled'; Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'ShowCopilotButton';                            Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'Start_IrisRecommendations';                    Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'ShowSyncProviderNotifications';                Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'Start_AccountNotifications';                   Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';                       Name = 'ShouldPrelaunchFileExplorer';                  Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications';            Name = 'GlobalUserDisabled';                           Val = 1 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search';                                  Name = 'BackgroundAppGlobalToggle';                    Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize';                      Name = 'Startupdelayinmsec';                           Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize';                      Name = 'WaitForIdleState';                             Val = 0 },
        @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power';                            Name = 'HiberbootEnabled';                             Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy';   Name = '01';                                           Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SilentInstalledAppsEnabled';                   Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SystemPaneSuggestionsEnabled';                 Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SoftLandingEnabled';                           Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'RotatingLockScreenOverlayEnabled';             Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-310093Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-338387Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-338388Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-338389Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-338393Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-353694Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-353696Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';                  Name = 'SubscribedContent-353698Enabled';              Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications';     Name = 'EnableAccountNotifications';                   Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement';                   Name = 'ScoobeSystemSettingEnabled';                   Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested';      Name = 'Enabled';          Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.BackupReminder'; Name = 'Enabled';          Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Mobility';                                Name = 'OptedIn';                                      Val = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP';                                     Name = 'EnablePromotionalAppsForShare';                Val = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';                                  Name = 'DisableCopilotPinScreen';                      Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';                                  Name = 'DisableGetStarted';                            Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer';                                      Name = 'HideRecommendedPersonalizedSites';             Val = 1 },
        # Built-in Notepad & Paint AI Bloat Off (preserves Chrome/Firefox/Edge user features)
        @{ Path = 'HKLM:\SOFTWARE\Policies\WindowsNotepad';                                                  Name = 'DisableAIFeatures';                            Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint';                          Name = 'DisableCocreator';                             Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint';                          Name = 'DisableGenerativeFill';                        Val = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint';                          Name = 'DisableImageCreator';                          Val = 1 }
    )
}

function Get-WinCS2TaskTargets {
    return @(
        @{ Path = '\Microsoft\Windows\Application Experience\'; Name = 'MareBackup' },
        @{ Path = '\Microsoft\Windows\Application Experience\'; Name = 'Microsoft Compatibility Appraiser Exp' },
        @{ Path = '\Microsoft\Windows\Application Experience\'; Name = 'PcaPatchDbTask' },
        @{ Path = '\Microsoft\Windows\Application Experience\'; Name = 'SdbinstMergeDbTask' },
        @{ Path = '\Microsoft\Windows\Application Experience\'; Name = 'StartupAppTask' },
        @{ Path = '\Microsoft\Windows\CloudExperienceHost\';    Name = 'CreateObjectTask' },
        @{ Path = '\Microsoft\Windows\Customer Experience Improvement Program\'; Name = 'Consolidator' },
        @{ Path = '\Microsoft\Windows\Customer Experience Improvement Program\'; Name = 'UsbCeip' },
        @{ Path = '\Microsoft\Windows\Diagnosis\';              Name = 'RecommendedTroubleshootingScanner' },
        @{ Path = '\Microsoft\Windows\Diagnosis\';              Name = 'Scheduled' },
        @{ Path = '\Microsoft\Windows\Diagnosis\';              Name = 'UnexpectedCodepath' },
        @{ Path = '\Microsoft\Windows\DiskDiagnostic\';         Name = 'Microsoft-Windows-DiskDiagnosticDataCollector' },
        @{ Path = '\Microsoft\Windows\Feedback\Siuf\';          Name = 'DmClient' },
        @{ Path = '\Microsoft\Windows\Feedback\Siuf\';          Name = 'DmClientOnScenarioDownload' },
        @{ Path = '\Microsoft\Windows\Maps\';                   Name = 'MapsToastTask' },
        @{ Path = '\Microsoft\Windows\Maps\';                   Name = 'MapsUpdateTask' },
        @{ Path = '\Microsoft\Windows\Windows Error Reporting\';Name = 'QueueReporting' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'BootstrapUsageDataReporting' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'GovernedFeatureUsageProcessing' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'ReconcileFeatures' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'SafeguardsReconciliation' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'UsageDataFlushing' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'UsageDataReceiver' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'UsageDataReporting' },
        @{ Path = '\Microsoft\Windows\Flighting\OneSettings\';   Name = 'RefreshCache' },
        @{ Path = '\Microsoft\Windows\Sustainability\';          Name = 'PowerGridForecastTask' },
        @{ Path = '\Microsoft\Windows\Sustainability\';          Name = 'SustainabilityTelemetry' },
        @{ Path = '\Microsoft\Windows\Maintenance\';             Name = 'WinSAT' },
        @{ Path = '\Microsoft\Windows\Power Efficiency Diagnostics\'; Name = 'AnalyzeSystem' },
        @{ Path = '\Microsoft\Windows\DiskFootprint\';           Name = 'Diagnostics' },
        @{ Path = '\Microsoft\Windows\DiskFootprint\';           Name = 'StorageSense' },
        @{ Path = '\Microsoft\Windows\Data Integrity Scan\';     Name = 'Data Integrity Check And Scan' },
        @{ Path = '\Microsoft\Windows\Data Integrity Scan\';     Name = 'Data Integrity Scan' },
        @{ Path = '\Microsoft\Windows\Chkdsk\';                  Name = 'ProactiveScan' },
        @{ Path = '\Microsoft\Windows\Device Information\';      Name = 'Device' },
        @{ Path = '\Microsoft\Windows\Device Information\';      Name = 'Device User' },
        @{ Path = '\Microsoft\Windows\ConsentUX\UnifiedConsent\'; Name = 'UnifiedConsentSyncTask' },
        @{ Path = '\Microsoft\Windows\AccountHealth\';           Name = 'RecoverabilityToastTask' },
        @{ Path = '\Microsoft\Windows\InstallService\';          Name = 'ScanForUpdates' },
        @{ Path = '\Microsoft\Windows\InstallService\';          Name = 'ScanForUpdatesAsUser' },
        @{ Path = '\Microsoft\Windows\ApplicationData\';         Name = 'appuriverifierdaily' },
        @{ Path = '\Microsoft\Windows\ApplicationData\';         Name = 'DsSvcCleanup' },
        @{ Path = '\Microsoft\Windows\MemoryDiagnostic\';        Name = 'ProcessMemoryDiagnosticEvents' },
        @{ Path = '\Microsoft\Windows\MemoryDiagnostic\';        Name = 'RunFullMemoryDiagnostic' },
        @{ Path = '\Microsoft\Windows\Offline Files\';           Name = 'Background Synchronization' },
        @{ Path = '\Microsoft\Windows\Offline Files\';           Name = 'Logon Synchronization' },
        @{ Path = '\Microsoft\Windows\Shell\';                   Name = 'IndexerAutomaticMaintenance' },
        @{ Path = '\Microsoft\Windows\AppListBackup\';           Name = 'Backup' },
        @{ Path = '\Microsoft\Windows\AppListBackup\';           Name = 'BackupNonMaintenance' },
        @{ Path = '\Microsoft\Windows\CloudRestore\';            Name = 'Backup' },
        @{ Path = '\Microsoft\Windows\Work Folders\';            Name = 'Work Folders Logon Synchronization' },
        @{ Path = '\Microsoft\Windows\Work Folders\';            Name = 'Work Folders Maintenance Work' },
        @{ Path = '\Microsoft\Windows\Workplace Join\';          Name = 'Automatic-Device-Join' },
        @{ Path = '\Microsoft\Windows\Autochk\';                 Name = 'Proxy' },
        @{ Path = '\Microsoft\Windows\Application Experience\';  Name = 'ProgramDataUpdater' },
        @{ Path = '\Microsoft\Windows\Application Experience\';  Name = 'Microsoft Compatibility Appraiser' },
        @{ Path = '\Microsoft\Windows\Customer Experience Improvement Program\'; Name = 'KernelCeipTask' },
        @{ Path = '\Microsoft\Windows\DiskDiagnostic\';          Name = 'Microsoft-Windows-DiskDiagnosticResolver' },
        @{ Path = '\Microsoft\Windows\Flighting\FeatureConfig\'; Name = 'ReconcileConfigs' },
        @{ Path = '\Microsoft\Windows\Location\';                Name = 'Notifications' },
        @{ Path = '\Microsoft\Windows\Location\';                Name = 'WindowsActionDialog' },
        @{ Path = '\Microsoft\Windows\PI\';                      Name = 'Sqm-Tasks' },
        @{ Path = '\Microsoft\Windows\NetTrace\';                Name = 'GatherNetworkInfo' },
        @{ Path = '\Microsoft\Windows\Shell\';                   Name = 'FamilySafetyMonitor' },
        @{ Path = '\Microsoft\Windows\Shell\';                   Name = 'FamilySafetyRefreshTask' },
        @{ Path = '\Microsoft\Windows\Shell\';                   Name = 'ThemesSyncedImageDownload' },
        @{ Path = '\Microsoft\Windows\Shell\';                   Name = 'CreateObjectTask' },
        @{ Path = '\Microsoft\Windows\SharedPC\';                Name = 'Account Cleanup' },
        @{ Path = '\Microsoft\Windows\Subscription\';            Name = 'LicenseAcquisition' },
        @{ Path = '\Microsoft\Windows\WDI\';                     Name = 'ResolutionHost' },
        @{ Path = '\Microsoft\Windows\MemoryDiagnostic\';        Name = 'AutomaticOfflineMemoryDiagnostic' },
        @{ Path = '\Microsoft\Windows\input\';                   Name = 'LocalUserSyncDataAvailable' },
        @{ Path = '\Microsoft\Windows\Speech\';                  Name = 'SpeechModelDownloadTask' },
        @{ Path = '\Microsoft\Windows\RetailDemo\';              Name = 'CleanupOfflineContent' }
    )
}

#endregion

#region --- Core Detection & Intelligent NVIDIA OC Database ---

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p  = New-Object Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Write-AppLog([string]$Message, [object]$LogQueue = $null) {
    $line = "[$(Get-Date -Format 'HH:mm:ss')] $Message"
    try { Add-Content -Path (Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'wincs2lab.log') -Value $line -ErrorAction SilentlyContinue } catch {}
    if ($null -ne $LogQueue) {
        $LogQueue.Enqueue($line)
    } else {
        Write-Host $line
    }
}

function Get-WinCS2LabPaths {
    $userDir = Join-Path $env:USERPROFILE 'WinCS2Lab'
    $protDir = Join-Path $env:ProgramFiles 'WinCS2Lab'
    return [PSCustomObject]@{
        DataDir           = $userDir
        ProtectedDir      = $protDir
        ProtectedOcScript = Join-Path $protDir 'Apply_GPU_OC_AtLogon.ps1'
        LegacyOcScript    = Join-Path $userDir 'Apply_GPU_OC_AtLogon.ps1'
    }
}

function Set-WinCS2LabAdminOnlyAcl {
    param(
        [Parameter(Mandatory)][string]$Path,
        [switch]$IsDirectory
    )
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return $false }
    # Never follow or trust symlinks / junctions / reparse points
    if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "Refusing to modify reparse point / symlink: $Path"
    }
    $sidSystem = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-18')      # NT AUTHORITY\SYSTEM
    $sidAdmins = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-32-544')  # BUILTIN\Administrators
    $sidUsers  = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-32-545')  # BUILTIN\Users

    $acl = if ($IsDirectory) {
        New-Object System.Security.AccessControl.DirectorySecurity
    } else {
        New-Object System.Security.AccessControl.FileSecurity
    }
    try { $acl.SetOwner($sidAdmins) } catch {}
    $acl.SetAccessRuleProtection($true, $false)

    $inheritFlags = if ($IsDirectory) {
        [System.Security.AccessControl.InheritanceFlags]::ContainerInherit -bor [System.Security.AccessControl.InheritanceFlags]::ObjectInherit
    } else {
        [System.Security.AccessControl.InheritanceFlags]::None
    }
    $propFlags = [System.Security.AccessControl.PropagationFlags]::None
    $allow     = [System.Security.AccessControl.AccessControlType]::Allow

    $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($sidSystem, [System.Security.AccessControl.FileSystemRights]::FullControl,    $inheritFlags, $propFlags, $allow)))
    $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($sidAdmins, [System.Security.AccessControl.FileSystemRights]::FullControl,    $inheritFlags, $propFlags, $allow)))
    $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($sidUsers,  [System.Security.AccessControl.FileSystemRights]::ReadAndExecute, $inheritFlags, $propFlags, $allow)))

    Set-Acl -LiteralPath $Path -AclObject $acl -ErrorAction Stop
    return $true
}

function Initialize-WinCS2LabProtectedDir {
    $paths = Get-WinCS2LabPaths
    $d = $paths.ProtectedDir
    if (Test-Path -LiteralPath $d) {
        $it = Get-Item -LiteralPath $d -Force -ErrorAction SilentlyContinue
        if ($it -and (($it.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)) {
            throw "Security abort: '$d' is a reparse point / symlink."
        }
    } else {
        New-Item -Path $d -ItemType Directory -Force -ErrorAction Stop | Out-Null
    }
    $null = Set-WinCS2LabAdminOnlyAcl -Path $d -IsDirectory
    return $true
}

function Write-WinCS2LabProtectedOcScript {
    param([Parameter(Mandatory)][string]$Content)
    $null = Initialize-WinCS2LabProtectedDir
    $logonPs1 = (Get-WinCS2LabPaths).ProtectedOcScript
    if (Test-Path -LiteralPath $logonPs1) {
        $oldIt = Get-Item -LiteralPath $logonPs1 -Force -ErrorAction SilentlyContinue
        if ($oldIt -and (($oldIt.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)) {
            throw "Security abort: '$logonPs1' is a reparse point / symlink."
        }
    }
    Set-Content -LiteralPath $logonPs1 -Value $Content -Encoding ASCII -Force
    $null = Set-WinCS2LabAdminOnlyAcl -Path $logonPs1
    return $logonPs1
}

function Invoke-RemediateLegacyUnsafeOcTasks {
    param([object]$LogQueue = $null)
    if (-not (Test-IsAdmin)) { return $false }
    $paths = Get-WinCS2LabPaths
    $remediated = $false
    $taskName = 'WinCS2Lab_Apply_GPU_OC_AtLogon'
    $t = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($t) {
        $argsJoined = (@($t.Actions | ForEach-Object { [string]$_.Arguments }) -join ' ')
        $isSafeProtected = ($argsJoined -match [regex]::Escape($paths.ProtectedOcScript)) -and ($argsJoined -notmatch '\\Users\\|%USERPROFILE%')
        if (-not $isSafeProtected) {
            try {
                Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
                $remediated = $true
                Write-AppLog "[SECURITY] Removed legacy user-writable scheduled task '$taskName' (migrated to admin-only $($paths.ProtectedDir)). Re-run Smart NVIDIA Auto-OC or 1-Click Optimize to restore boot persistence." $LogQueue
            } catch {}
        }
    }
    if (Test-Path -LiteralPath $paths.LegacyOcScript) {
        try {
            Remove-Item -LiteralPath $paths.LegacyOcScript -Force -ErrorAction SilentlyContinue
            $remediated = $true
            Write-AppLog "[SECURITY] Deleted legacy user-writable GPU OC script: $($paths.LegacyOcScript)" $LogQueue
        } catch {}
    }
    return $remediated
}

function Get-DisplayRefreshInfo {
    param([int]$TargetWidth = 0, [int]$TargetHeight = 0)
    if (-not ('WinCS2LabDisplay' -as [type])) {
        $dispCs = @'
using System;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
public struct WinCS2DevMode {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
    public ushort dmSpecVersion; public ushort dmDriverVersion; public ushort dmSize; public ushort dmDriverExtra;
    public uint dmFields;
    public int dmPositionX; public int dmPositionY; public uint dmDisplayOrientation; public uint dmDisplayFixedOutput;
    public short dmColor; public short dmDuplex; public short dmYResolution; public short dmTTOption; public short dmCollate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
    public ushort dmLogPixels; public uint dmBitsPerPel; public uint dmPelsWidth; public uint dmPelsHeight;
    public uint dmDisplayFlags; public uint dmDisplayFrequency;
    public uint dmICMMethod; public uint dmICMIntent; public uint dmMediaType; public uint dmDitherType;
    public uint dmReserved1; public uint dmReserved2; public uint dmPanningWidth; public uint dmPanningHeight;
}

public static class WinCS2LabDisplay {
    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    private static extern bool EnumDisplaySettings(string lpszDeviceName, int iModeNum, ref WinCS2DevMode lpDevMode);
    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    private static extern int ChangeDisplaySettingsEx(string lpszDeviceName, ref WinCS2DevMode lpDevMode, IntPtr hwnd, uint dwflags, IntPtr lParam);

    public static string Query(int wantW, int wantH) {
        var cur = new WinCS2DevMode { dmSize = (ushort)Marshal.SizeOf(typeof(WinCS2DevMode)) };
        if (!EnumDisplaySettings(null, -1, ref cur)) return "0|0|0|0";
        uint qW = (wantW > 0) ? (uint)wantW : cur.dmPelsWidth;
        uint qH = (wantH > 0) ? (uint)wantH : cur.dmPelsHeight;
        uint maxMatch = 0;
        uint maxCur = cur.dmDisplayFrequency;
        var m = new WinCS2DevMode { dmSize = (ushort)Marshal.SizeOf(typeof(WinCS2DevMode)) };
        for (int i = 0; EnumDisplaySettings(null, i, ref m); i++) {
            if (m.dmPelsWidth == cur.dmPelsWidth && m.dmPelsHeight == cur.dmPelsHeight && m.dmBitsPerPel == cur.dmBitsPerPel) {
                if (m.dmDisplayFrequency > maxCur) maxCur = m.dmDisplayFrequency;
            }
            if (m.dmPelsWidth == qW && m.dmPelsHeight == qH && m.dmBitsPerPel == cur.dmBitsPerPel) {
                if (m.dmDisplayFrequency > maxMatch) maxMatch = m.dmDisplayFrequency;
            }
        }
        uint bestMax = (maxMatch > 0) ? maxMatch : maxCur;
        return cur.dmPelsWidth + "|" + cur.dmPelsHeight + "|" + cur.dmDisplayFrequency + "|" + bestMax;
    }

    public static int SetHz(uint targetHz, bool useMax) {
        var cur = new WinCS2DevMode { dmSize = (ushort)Marshal.SizeOf(typeof(WinCS2DevMode)) };
        if (!EnumDisplaySettings(null, -1, ref cur)) return -1;
        WinCS2DevMode best = cur;
        bool found = false;
        uint bestHz = 0;
        var m = new WinCS2DevMode { dmSize = (ushort)Marshal.SizeOf(typeof(WinCS2DevMode)) };
        for (int i = 0; EnumDisplaySettings(null, i, ref m); i++) {
            if (m.dmPelsWidth == cur.dmPelsWidth && m.dmPelsHeight == cur.dmPelsHeight && m.dmBitsPerPel == cur.dmBitsPerPel) {
                if (useMax) {
                    if (m.dmDisplayFrequency > bestHz) { best = m; bestHz = m.dmDisplayFrequency; found = true; }
                } else if (m.dmDisplayFrequency == targetHz) {
                    best = m; bestHz = m.dmDisplayFrequency; found = true; break;
                }
            }
        }
        if (!found || bestHz == 0 || bestHz == cur.dmDisplayFrequency) return (int)cur.dmDisplayFrequency;
        best.dmFields = 0x400000u | 0x80000u | 0x100000u; // DM_DISPLAYFREQUENCY | DM_PELSWIDTH | DM_PELSHEIGHT
        if (ChangeDisplaySettingsEx(null, ref best, IntPtr.Zero, 0x02u, IntPtr.Zero) != 0) return -2; // CDS_TEST failed
        if (ChangeDisplaySettingsEx(null, ref best, IntPtr.Zero, 0x01u, IntPtr.Zero) != 0) return -3; // CDS_UPDATEREGISTRY failed
        return (int)bestHz;
    }
}
'@
        try { Add-Type -TypeDefinition $dispCs -ErrorAction SilentlyContinue } catch {}
    }
    if ('WinCS2LabDisplay' -as [type]) {
        $raw = [WinCS2LabDisplay]::Query($TargetWidth, $TargetHeight)
        $p = $raw -split '\|'
        if ($p.Count -ge 4 -and [int]$p[2] -gt 0) {
            $curH = [int]$p[2]; $maxH = [int]$p[3]
            return [PSCustomObject]@{ Width = [int]$p[0]; Height = [int]$p[1]; CurrentHz = $curH; MaxHz = $maxH; AtMax = ($curH -ge ($maxH - 1)) }
        }
    }
    return [PSCustomObject]@{ Width = 0; Height = 0; CurrentHz = 0; MaxHz = 0; AtMax = $true }
}

function Set-DisplayRefreshRate {
    param([uint32]$TargetHz = 0, [switch]$UseMax)
    $null = Get-DisplayRefreshInfo
    if (-not ('WinCS2LabDisplay' -as [type])) { return -1 }
    return [WinCS2LabDisplay]::SetHz($TargetHz, [bool]$UseMax)
}

function Get-SteamAndCs2Paths {
    $steamPath = $null
    foreach ($rp in @('HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')) {
        if (Test-Path $rp) {
            $val = (Get-ItemProperty $rp -ErrorAction SilentlyContinue).SteamPath
            if (-not $val) { $val = (Get-ItemProperty $rp -ErrorAction SilentlyContinue).InstallPath }
            if ($val) {
                $norm = $val.Replace('/', '\').TrimEnd('\')
                if (Test-Path $norm) { $steamPath = $norm; break }
            }
        }
    }
    if (-not $steamPath -and (Test-Path 'C:\Program Files (x86)\Steam')) {
        $steamPath = 'C:\Program Files (x86)\Steam'
    }

    $steamExe = if ($steamPath -and (Test-Path (Join-Path $steamPath 'steam.exe'))) { Join-Path $steamPath 'steam.exe' } else { $null }
    $cs2Dir   = $null
    $cs2Exe   = $null

    if ($steamPath) {
        $libs = New-Object System.Collections.Generic.List[string]
        $libs.Add($steamPath)
        $vdf = Join-Path $steamPath 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            $raw = Get-Content -Path $vdf -Raw -ErrorAction SilentlyContinue
            foreach ($m in [regex]::Matches($raw, '"path"\s+"([^"]+)"')) {
                $p = $m.Groups[1].Value.Replace('\\', '\').TrimEnd('\')
                if ((Test-Path $p) -and -not $libs.Contains($p)) { $libs.Add($p) }
            }
        }
        foreach ($lib in $libs) {
            $candDir = Join-Path $lib 'steamapps\common\Counter-Strike Global Offensive'
            $candExe = Join-Path $candDir 'game\bin\win64\cs2.exe'
            if (Test-Path $candExe) {
                $cs2Dir = $candDir
                $cs2Exe = $candExe
                break
            }
        }
    }

    return [PSCustomObject]@{
        SteamDir = $steamPath
        SteamExe = $steamExe
        Cs2Dir   = $cs2Dir
        Cs2Exe   = $cs2Exe
    }
}

function Get-ActiveEthernetAdapter {
    # Excludes Wi-Fi, VPN, and Virtual adapters FIRST; prefers the physical Ethernet NIC carrying the default IPv4 route
    $exclRx = 'Wi-Fi|Wireless|802\.11|AX2\d{2}|FastConnect|Bluetooth|Virtual|vEthernet|Hyper-V|VMware|VirtualBox|TAP|TUN|Wintun|Tailscale|WireGuard|NordLynx|Mullvad|WARP|ZeroTier|Radmin|VPN|Loopback'
    $upNics = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
    if ($upNics.Count -eq 0) {
        $upNics = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
    }
    $candidates = @($upNics | Where-Object {
        ($_.PhysicalMediaType -notmatch '802\.11|Wireless') -and
        ($_.NdisPhysicalMedium -notin @(1, 9)) -and
        ($_.InterfaceDescription -notmatch $exclRx) -and
        ($_.Name -notmatch 'Wi-Fi|Wireless|Bluetooth|Tailscale|WireGuard|ZeroTier|vEthernet|VPN')
    })
    if ($candidates.Count -eq 0) { return $null }
    if ($candidates.Count -gt 1) {
        try {
            $defRoute = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
                Sort-Object RouteMetric, InterfaceMetric | Select-Object -First 1
            if ($defRoute) {
                $byRoute = $candidates | Where-Object { $_.ifIndex -eq $defRoute.InterfaceIndex } | Select-Object -First 1
                if ($byRoute) { return $byRoute }
            }
        } catch {}
    }
    $exactWired = $candidates | Where-Object { $_.PhysicalMediaType -match '802\.3|Ethernet' } | Select-Object -First 1
    if ($exactWired) { return $exactWired }
    return ($candidates | Select-Object -First 1)
}

function Get-ActiveWifiAdapter {
    $wifi = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object {
        $_.Status -eq 'Up' -and ($_.PhysicalMediaType -match '802\.11|Wireless' -or $_.InterfaceDescription -match 'Wi-Fi|Wireless|802\.11')
    } | Select-Object -First 1
    if (-not $wifi) { return $null }
    $ls = [string]$wifi.LinkSpeed
    if (-not $ls -and $wifi.Speed -gt 0) {
        if ($wifi.Speed -ge 1000000000) { $ls = "$([math]::Round($wifi.Speed / 1000000000, 1)) Gbps" }
        else { $ls = "$([math]::Round($wifi.Speed / 1000000, 0)) Mbps" }
    }
    return [PSCustomObject]@{
        Name                 = [string]$wifi.Name
        InterfaceDescription = [string]$wifi.InterfaceDescription
        LinkSpeed            = $ls
    }
}

function Test-WifiIsActive {
    return ([bool](Get-ActiveWifiAdapter))
}

function Get-CpuTopologyInfo {
    param([string]$CpuName = '')
    # Real hardware P-core/E-core & Core-0 SMT/non-SMT topology via Win32 GetLogicalProcessorInformationEx
    if (-not ('WinCS2LabCpuTopo' -as [type])) {
        $topoCs = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class WinCS2LabCpuTopo {
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool GetLogicalProcessorInformationEx(int relationshipType, IntPtr buffer, ref uint returnLength);

    private static int PopCount(ulong v) {
        int c = 0;
        while (v != 0) { v &= (v - 1); c++; }
        return c;
    }

    public static string Query() {
        uint len = 0;
        GetLogicalProcessorInformationEx(0, IntPtr.Zero, ref len);
        if (len == 0) return "";
        IntPtr buf = Marshal.AllocHGlobal((int)len);
        try {
            if (!GetLogicalProcessorInformationEx(0, buf, ref len)) return "";
            var cores = new List<Tuple<byte, ulong>>();
            var effSet = new HashSet<byte>();
            byte maxEff = 0;
            int offset = 0;
            while (offset < (int)len) {
                int rel = Marshal.ReadInt32(buf, offset);
                int sz  = Marshal.ReadInt32(buf, offset + 4);
                if (sz <= 0) break;
                if (rel == 0 && offset + 32 + IntPtr.Size <= (int)len) {
                    byte eff = Marshal.ReadByte(buf, offset + 9);
                    ushort grpCnt = (ushort)Marshal.ReadInt16(buf, offset + 30);
                    ulong mask = 0;
                    if (grpCnt > 0) {
                        if (IntPtr.Size == 8) mask = (ulong)Marshal.ReadInt64(buf, offset + 32);
                        else mask = (uint)Marshal.ReadInt32(buf, offset + 32);
                    }
                    cores.Add(Tuple.Create(eff, mask));
                    effSet.Add(eff);
                    if (eff > maxEff) maxEff = eff;
                }
                offset += sz;
            }
            if (cores.Count == 0) return "";
            bool isHybrid = (effSet.Count > 1);
            int phys = cores.Count;
            int logical = 0;
            int pCount = 0;
            int eCount = 0;
            ulong core0Mask = 0;
            ulong pMask = 0;
            ulong eMask = 0;
            foreach (var c in cores) {
                logical += PopCount(c.Item2);
                if ((c.Item2 & 1UL) != 0UL) core0Mask = c.Item2;
                if (!isHybrid || c.Item1 == maxEff) {
                    pCount++;
                    pMask |= c.Item2;
                } else {
                    eCount++;
                    eMask |= c.Item2;
                }
            }
            if (core0Mask == 0) core0Mask = (cores[0].Item2 != 0UL) ? cores[0].Item2 : 1UL;
            return phys + "|" + logical + "|" + (isHybrid ? "1" : "0") + "|" + pCount + "|" + eCount + "|" + core0Mask + "|" + pMask + "|" + eMask + "|" + PopCount(core0Mask);
        } finally {
            Marshal.FreeHGlobal(buf);
        }
    }
}
'@
        try { Add-Type -TypeDefinition $topoCs -Language CSharp -ErrorAction SilentlyContinue } catch {}
    }

    if ('WinCS2LabCpuTopo' -as [type]) {
        try {
            $raw = [WinCS2LabCpuTopo]::Query()
            if ($raw) {
                $p = $raw -split '\|'
                if ($p.Count -ge 9 -and [int]$p[0] -gt 0) {
                    $phys = [int]$p[0]
                    $logi = [int]$p[1]
                    $hyb  = ($p[2] -eq '1')
                    $pCnt = [int]$p[3]
                    $eCnt = [int]$p[4]
                    $c0m  = [uint64]$p[5]
                    $pm   = [uint64]$p[6]
                    $em   = [uint64]$p[7]
                    $c0t  = [int]$p[8]
                    $defNoC0 = ((($hyb -and $pCnt -ge 8) -or (-not $hyb -and $phys -ge 8)) -and ($logi -ge 16) -and ($logi -le 63))
                    return [PSCustomObject]@{
                        PhysicalCores        = $phys
                        LogicalProcessors    = $logi
                        IsHybrid             = $hyb
                        PCoreCount           = $pCnt
                        ECoreCount           = $eCnt
                        Core0Mask            = $c0m
                        PCoreMask            = $pm
                        ECoreMask            = $em
                        Core0ThreadCount     = $c0t
                        ShouldDefaultNoCore0 = $defNoC0
                    }
                }
            }
        } catch {}
    }

    # Safe fallback if Win32 API unavailable
    $cpuObj = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $name   = if ($CpuName) { $CpuName } elseif ($cpuObj) { [string]$cpuObj.Name } else { '' }
    $physF  = if ($cpuObj -and $cpuObj.NumberOfCores) { [int]$cpuObj.NumberOfCores } else { [math]::Max(1, [int]([Environment]::ProcessorCount / 2)) }
    $logiF  = if ($cpuObj -and $cpuObj.NumberOfLogicalProcessors) { [int]$cpuObj.NumberOfLogicalProcessors } else { [Environment]::ProcessorCount }
    $hybF   = ($name -match 'Intel' -and $name -match '1[2-5]\d{3}|Core(\(TM\))?\s*Ultra')
    $hasSmt = ($logiF -gt $physF)
    $c0mF   = if ($hasSmt) { [uint64]3 } else { [uint64]1 }
    $c0tF   = if ($hasSmt) { 2 } else { 1 }
    $allM   = if ($logiF -ge 64) { [uint64]::MaxValue } else { ([uint64]1 -shl $logiF) - 1 }
    return [PSCustomObject]@{
        PhysicalCores        = $physF
        LogicalProcessors    = $logiF
        IsHybrid             = $hybF
        PCoreCount           = $physF
        ECoreCount           = 0
        Core0Mask            = $c0mF
        PCoreMask            = $allM
        ECoreMask            = [uint64]0
        Core0ThreadCount     = $c0tF
        ShouldDefaultNoCore0 = ($physF -ge 8 -and $logiF -ge 16 -and $logiF -le 63)
    }
}

function Get-AfterburnerExePath {
    foreach ($cand in @(
        'C:\Program Files (x86)\MSI Afterburner\MSIAfterburner.exe',
        'C:\Program Files\MSI Afterburner\MSIAfterburner.exe'
    )) {
        if (Test-Path $cand) { return $cand }
    }
    return $null
}

function Get-NvidiaSmartOcProfile([string]$GpuName, [bool]$IsLaptop = $false) {
    # Strictly modern consumer GeForce RTX/GTX 16+ only; returns $null for AMD/Intel and legacy/workstation/entry cards
    if (-not $GpuName -or $GpuName -notmatch 'NVIDIA|GeForce|RTX|GTX') { return $null }
    if ($GpuName -match 'GT\s+\d{3,4}\b|MX\d{3}|Quadro|Tesla|\bNVS\b|RTX\s*A\d{3,4}|GTX\s*[4-9]\d{2}\b') { return $null }

    $mobile = ($IsLaptop -or ($GpuName -match 'Laptop|Mobile|Max-Q'))
    if ($mobile) {
        if ($GpuName -match 'RTX\s*(50|40)') {
            return [PSCustomObject]@{ MatchedModel = 'NVIDIA RTX 40/50 Laptop'; CoreMHz = 100; MemMHz = 400; PowerLimit = 100; WingetId = $(if ($GpuName -match 'RTX\s*50') { 'Guru3D.Afterburner.Beta' } else { 'Guru3D.Afterburner' }); Note = 'Thermal-safe mobile curve (stock 100% power limit)' }
        }
        if ($GpuName -match 'GTX\s*16') {
            return [PSCustomObject]@{ MatchedModel = 'NVIDIA GTX 16 Laptop'; CoreMHz = 60; MemMHz = 250; PowerLimit = 100; WingetId = 'Guru3D.Afterburner'; Note = 'Thermal-safe mobile curve (stock 100% power limit)' }
        }
        return [PSCustomObject]@{ MatchedModel = 'NVIDIA RTX 20/30 Laptop'; CoreMHz = 75; MemMHz = 300; PowerLimit = 100; WingetId = 'Guru3D.Afterburner'; Note = 'Thermal-safe mobile curve (stock 100% power limit)' }
    }

    # Ordered from most specific model name to least specific (prevent partial match collisions)
    $profiles = @(
        # RTX 50 Series (Blackwell - GDDR7)
        @{ Pattern = 'RTX\s*5090';          Model = 'RTX 5090';          Core = 200; Mem = 1500; PL = 100; Wg = 'Guru3D.Afterburner.Beta'; Note = 'Blackwell GDDR7 (stock 100% PL for 12V-2x6 safety)' },
        @{ Pattern = 'RTX\s*5080';          Model = 'RTX 5080';          Core = 250; Mem = 1500; PL = 105; Wg = 'Guru3D.Afterburner.Beta'; Note = 'Blackwell GDDR7 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*5070\s*Ti';     Model = 'RTX 5070 Ti';       Core = 250; Mem = 1500; PL = 105; Wg = 'Guru3D.Afterburner.Beta'; Note = 'Blackwell GDDR7 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*5070';          Model = 'RTX 5070';          Core = 225; Mem = 1500; PL = 105; Wg = 'Guru3D.Afterburner.Beta'; Note = 'Blackwell GDDR7 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*5060\s*Ti';     Model = 'RTX 5060 Ti';       Core = 200; Mem = 1200; PL = 105; Wg = 'Guru3D.Afterburner.Beta'; Note = 'Blackwell GDDR7 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*5060';          Model = 'RTX 5060';          Core = 200; Mem = 1200; PL = 105; Wg = 'Guru3D.Afterburner.Beta'; Note = 'Blackwell GDDR7 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*5050';          Model = 'RTX 5050';          Core = 180; Mem = 1000; PL = 105; Wg = 'Guru3D.Afterburner.Beta'; Note = 'Blackwell safe stock-voltage curve' },

        # RTX 40 Series (Ada Lovelace)
        @{ Pattern = 'RTX\s*4090';          Model = 'RTX 4090';          Core = 150; Mem = 1000; PL = 100; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace (stock 100% PL for 12VHPWR safety)' },
        @{ Pattern = 'RTX\s*4080\s*SUPER';  Model = 'RTX 4080 SUPER';    Core = 165; Mem = 1100; PL = 103; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace GDDR6X safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*4080';          Model = 'RTX 4080';          Core = 165; Mem = 1100; PL = 103; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace GDDR6X safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*4070\s*Ti\s*SUPER'; Model = 'RTX 4070 Ti SUPER'; Core = 175; Mem = 1200; PL = 102; Wg = 'Guru3D.Afterburner';  Note = 'Ada Lovelace AD103 CS2-verified curve' },
        @{ Pattern = 'RTX\s*4070\s*Ti';     Model = 'RTX 4070 Ti';       Core = 150; Mem = 1000; PL = 102; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace GDDR6X safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*4070\s*SUPER';  Model = 'RTX 4070 SUPER';    Core = 165; Mem = 1100; PL = 103; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace GDDR6X safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*4070';          Model = 'RTX 4070';          Core = 160; Mem = 1000; PL = 103; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*4060\s*Ti';     Model = 'RTX 4060 Ti';       Core = 150; Mem = 900;  PL = 105; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*4060';          Model = 'RTX 4060';          Core = 150; Mem = 900;  PL = 105; Wg = 'Guru3D.Afterburner';      Note = 'Ada Lovelace GDDR6 safe stock-voltage curve' },

        # RTX 30 Series (Ampere)
        @{ Pattern = 'RTX\s*3090\s*Ti';     Model = 'RTX 3090 Ti';       Core = 90;  Mem = 600;  PL = 100; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6X (stock 100% PL for VRAM thermals)' },
        @{ Pattern = 'RTX\s*3090';          Model = 'RTX 3090';          Core = 90;  Mem = 600;  PL = 100; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6X (stock 100% PL for VRAM thermals)' },
        @{ Pattern = 'RTX\s*3080\s*Ti';     Model = 'RTX 3080 Ti';       Core = 100; Mem = 650;  PL = 102; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6X safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*3080';          Model = 'RTX 3080';          Core = 100; Mem = 650;  PL = 102; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6X safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*3070\s*Ti';     Model = 'RTX 3070 Ti';       Core = 105; Mem = 750;  PL = 102; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6X safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*3070';          Model = 'RTX 3070';          Core = 115; Mem = 850;  PL = 103; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*3060\s*Ti';     Model = 'RTX 3060 Ti';       Core = 120; Mem = 850;  PL = 103; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*3060';          Model = 'RTX 3060';          Core = 125; Mem = 800;  PL = 105; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*3050';          Model = 'RTX 3050';          Core = 125; Mem = 800;  PL = 105; Wg = 'Guru3D.Afterburner';      Note = 'Ampere GDDR6 safe stock-voltage curve' },

        # RTX 20 Series (Turing)
        @{ Pattern = 'RTX\s*2080\s*Ti';     Model = 'RTX 2080 Ti';       Core = 90;  Mem = 650;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*2080\s*SUPER';  Model = 'RTX 2080 SUPER';    Core = 90;  Mem = 650;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*2080';          Model = 'RTX 2080';          Core = 90;  Mem = 650;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*2070\s*SUPER';  Model = 'RTX 2070 SUPER';    Core = 100; Mem = 700;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*2070';          Model = 'RTX 2070';          Core = 100; Mem = 700;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*2060\s*SUPER';  Model = 'RTX 2060 SUPER';    Core = 105; Mem = 700;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'RTX\s*2060';          Model = 'RTX 2060';          Core = 105; Mem = 700;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },

        # GTX 16 Series (Turing)
        @{ Pattern = 'GTX\s*1660\s*Ti';     Model = 'GTX 1660 Ti';       Core = 100; Mem = 600;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'GTX\s*1660\s*SUPER';  Model = 'GTX 1660 SUPER';    Core = 100; Mem = 600;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'GTX\s*1660';          Model = 'GTX 1660';          Core = 100; Mem = 550;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing safe stock-voltage curve' },
        @{ Pattern = 'GTX\s*1650\s*SUPER';  Model = 'GTX 1650 SUPER';    Core = 100; Mem = 600;  PL = 104; Wg = 'Guru3D.Afterburner';      Note = 'Turing GDDR6 safe stock-voltage curve' },
        @{ Pattern = 'GTX\s*1650';          Model = 'GTX 1650';          Core = 95;  Mem = 500;  PL = 100; Wg = 'Guru3D.Afterburner';      Note = 'Turing 75W bus-powered safe curve' }
    )

    foreach ($p in $profiles) {
        if ($GpuName -match $p.Pattern) {
            return [PSCustomObject]@{
                MatchedModel = $p.Model
                CoreMHz      = $p.Core
                MemMHz       = $p.Mem
                PowerLimit   = $p.PL
                WingetId     = $p.Wg
                Note         = $p.Note
            }
        }
    }

    # Conservative fallback for any other modern desktop NVIDIA GPU
    return [PSCustomObject]@{
        MatchedModel = 'NVIDIA GeForce (Conservative)'
        CoreMHz      = 90
        MemMHz       = 500
        PowerLimit   = 100
        WingetId     = 'Guru3D.Afterburner'
        Note         = 'Safe universal NVIDIA stock-voltage curve'
    }
}

function Get-NvidiaGpuInfo {
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'Microsoft Basic' })
    $nvPnp = Get-PnpDevice -Class Display -Status OK -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceId -match 'VEN_10DE' } | Select-Object -First 1

    if (-not $nvPnp) {
        # Prefer discrete Radeon RX or Intel Arc over integrated GPU (e.g. AM5 Ryzen iGPU)
        $primary = $gpus | Where-Object { $_.Name -match 'Radeon.*RX\s*[5679]\d{3}|Arc\s*[AB]\d{3}' } | Select-Object -First 1
        if (-not $primary) { $primary = $gpus | Select-Object -First 1 }
        $vendor = if ($primary -and $primary.Name -match 'AMD|Radeon') { 'AMD' } elseif ($primary -and $primary.Name -match 'Intel') { 'Intel' } else { 'Other' }
        return [PSCustomObject]@{
            IsNvidia          = $false
            Vendor            = $vendor
            Name              = if ($primary) { $primary.Name } else { 'Unknown GPU' }
            DriverVersion     = if ($primary) { $primary.DriverVersion } else { '--' }
            ProfileFileName   = $null
            OcProfile         = $null
            LiveCoreMHz       = '--'
            LiveMaxCoreMHz    = '--'
            LiveMemMHz        = '--'
            LivePowerLimitW   = '--'
            LiveTempC         = '--'
            LiveCoreNum       = 0
            LiveMaxCoreNum    = 0
            LiveTempNum       = 0
            LiveUtilPct       = 0
            LivePowerDrawW    = 0.0
            LivePowerLimitNum = 0.0
            AfterburnerExe    = Get-AfterburnerExePath
            OcTaskRegistered  = [bool](Get-ScheduledTask -TaskName 'WinCS2Lab_Apply_GPU_OC_AtLogon' -ErrorAction SilentlyContinue)
        }
    }

    # Build exact MSI Afterburner PCI profile filename dynamically for ANY NVIDIA card
    $bus  = (Get-PnpDeviceProperty -InstanceId $nvPnp.InstanceId -KeyName 'DEVPKEY_Device_BusNumber' -ErrorAction SilentlyContinue).Data
    $addr = (Get-PnpDeviceProperty -InstanceId $nvPnp.InstanceId -KeyName 'DEVPKEY_Device_Address' -ErrorAction SilentlyContinue).Data
    $dev  = if ($null -ne $addr) { ($addr -shr 16) -band 0xFFFF } else { 0 }
    $fn   = if ($null -ne $addr) { $addr -band 0xFFFF } else { 0 }
    $pciPart = ($nvPnp.InstanceId -split '\\')[1]
    $profFileName = if ($pciPart -and $null -ne $bus) { "${pciPart}&BUS_${bus}&DEV_${dev}&FN_${fn}.cfg" } else { $null }

    $nvName = $nvPnp.FriendlyName
    $driver = '--'
    $curGr = '--'; $maxGr = '--'; $curMem = '--'; $plW = '--'; $tempC = '--'
    $curGrNum = 0; $maxGrNum = 0; $tempNum = 0; $utilPct = 0; $pwrDrawW = 0.0; $plNum = 0.0

    $smiExe = $null
    $smiCmd = Get-Command 'nvidia-smi' -ErrorAction SilentlyContinue
    if ($smiCmd) { $smiExe = $smiCmd.Source }
    elseif (Test-Path 'C:\Windows\System32\nvidia-smi.exe') { $smiExe = 'C:\Windows\System32\nvidia-smi.exe' }
    elseif (Test-Path 'C:\Program Files\NVIDIA Corporation\NVSMI\nvidia-smi.exe') { $smiExe = 'C:\Program Files\NVIDIA Corporation\NVSMI\nvidia-smi.exe' }
    if ($smiExe) {
        $smiOut = & $smiExe --query-gpu=name,driver_version,clocks.current.graphics,clocks.max.graphics,clocks.current.memory,power.limit,temperature.gpu,utilization.gpu,power.draw --format=csv,noheader,nounits 2>$null | Select-Object -First 1
        if ($smiOut) {
            $parts = $smiOut -split ',\s*'
            if ($parts.Count -ge 7) {
                $nvName = $parts[0].Trim()
                $driver = $parts[1].Trim()
                $curGr  = "$($parts[2].Trim()) MHz"
                $maxGr  = "$($parts[3].Trim()) MHz"
                $curMem = "$($parts[4].Trim()) MHz"
                $plW    = "$($parts[5].Trim()) W"
                $tempC  = "$($parts[6].Trim()) C"
                $dOut = 0.0
                if ([double]::TryParse($parts[2].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$dOut)) { $curGrNum = [int][math]::Round($dOut) }
                if ([double]::TryParse($parts[3].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$dOut)) { $maxGrNum = [int][math]::Round($dOut) }
                if ([double]::TryParse($parts[5].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$dOut)) { $plNum    = [math]::Round($dOut, 1) }
                if ([double]::TryParse($parts[6].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$dOut)) { $tempNum  = [int][math]::Round($dOut) }
                if ($parts.Count -ge 9) {
                    if ([double]::TryParse($parts[7].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$dOut)) { $utilPct  = [int][math]::Round($dOut) }
                    if ([double]::TryParse($parts[8].Trim(), [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$dOut)) { $pwrDrawW = [math]::Round($dOut, 1) }
                }
            }
        }
    }

    $platPwr = Get-PlatformPowerProfile
    $ocProf = Get-NvidiaSmartOcProfile -GpuName $nvName -IsLaptop $platPwr.IsLaptop

    return [PSCustomObject]@{
        IsNvidia          = ($null -ne $ocProf)
        HasNvidiaHardware = $true
        Vendor            = 'NVIDIA'
        Name              = $nvName
        DriverVersion     = $driver
        InstanceId        = $nvPnp.InstanceId
        ProfileFileName   = $profFileName
        OcProfile         = $ocProf
        LiveCoreMHz       = $curGr
        LiveMaxCoreMHz    = $maxGr
        LiveMemMHz        = $curMem
        LivePowerLimitW   = $plW
        LiveTempC         = $tempC
        LiveCoreNum       = $curGrNum
        LiveMaxCoreNum    = $maxGrNum
        LiveTempNum       = $tempNum
        LiveUtilPct       = $utilPct
        LivePowerDrawW    = $pwrDrawW
        LivePowerLimitNum = $plNum
        AfterburnerExe    = Get-AfterburnerExePath
        OcTaskRegistered  = [bool](Get-ScheduledTask -TaskName 'WinCS2Lab_Apply_GPU_OC_AtLogon' -ErrorAction SilentlyContinue)
    }
}

function Get-FpsDrainSoftwareAudit {
    # Scans installed third-party FPS-penalty software (RGB suites, overlays, auto-clippers, 3rd-party AV, animated wallpapers & active sensor pollers)
    # and assigns realistic estimated % FPS/P1 impact. Only shows software actually installed on this PC.
    # NEVER uninstalls user software automatically - strictly informs the user so they can decide what to remove.
    $runningProcs = @(Get-Process -ErrorAction SilentlyContinue | Select-Object -ExpandProperty ProcessName -Unique)
    $installedNames = New-Object System.Collections.Generic.HashSet[string] ([StringComparer]::OrdinalIgnoreCase)
    foreach ($uKey in @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )) {
        Get-ItemProperty $uKey -Name DisplayName -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.DisplayName) { [void]$installedNames.Add([string]$_.DisplayName) }
        }
    }

    $catalog = @(
        @{ Name = 'Overwolf / Outplayed';         Cat = 'Overlay/Clipper'; Procs = @('Overwolf','OverwolfBrowser','OverwolfHelper','Outplayed'); InstRx = 'Overwolf|Outplayed'; MinP = 5; MaxP = 15; OnlyRun = $false; Why = 'Chromium overlay + API hook causes heavy 1% low stutters'; Act = 'Close before match or uninstall if unused' },
        @{ Name = 'Medal.tv Clipper';             Cat = 'Overlay/Clipper'; Procs = @('Medal','MedalEncoder'); InstRx = '^Medal'; MinP = 4; MaxP = 12; OnlyRun = $false; Why = 'Continuous replay buffer + GPU encoder & disk writes'; Act = 'Exit Medal before matches or uninstall if unused' },
        @{ Name = 'OBS / Streamlabs';             Cat = 'Capture/Stream';  Procs = @('obs64','obs32','Streamlabs Desktop'); InstRx = 'OBS Studio|Streamlabs'; MinP = 5; MaxP = 15; OnlyRun = $false; Why = 'Active capture & NVENC/CPU encoding when open'; Act = 'Keep closed when not actively streaming/recording' },
        @{ Name = 'SteelSeries GG / Moments';     Cat = 'Overlay/Clipper'; Procs = @('SteelSeriesGG','SteelSeriesGGClient','SteelSeriesMoments'); InstRx = 'SteelSeries GG'; MinP = 3; MaxP = 8; OnlyRun = $false; Why = 'Auto-clipping Moments & Sonar audio background overhead'; Act = 'Disable Moments auto-clip or close GG in-game' },
        @{ Name = 'Discord';                      Cat = 'Voice/Overlay';   Procs = @('Discord'); InstRx = '^Discord'; MinP = 2; MaxP = 7; OnlyRun = $false; Why = 'Discord Overlay & HW Accel hurt P1 lows (voice-only minimized is ~1%)'; Act = 'Disable Discord In-Game Overlay & Hardware Acceleration' },
        @{ Name = 'NVIDIA App / GFE Overlay';     Cat = 'Overlay/Clipper'; Procs = @('NVIDIA Share','NVIDIA Overlay','nvsphelper64'); InstRx = 'GeForce Experience|NVIDIA App'; MinP = 2; MaxP = 6; OnlyRun = $false; Why = 'In-game overlay & Instant Replay hook into CS2 frame pipeline'; Act = 'Disable NVIDIA Overlay / Instant Replay for best 1% lows' },
        @{ Name = 'Razer Cortex';                 Cat = 'Game Booster';    Procs = @('RazerCortex','RazerCortexService'); InstRx = 'Razer Cortex'; MinP = 2; MaxP = 5; OnlyRun = $false; Why = 'Overlay & background booster hooks ironically add frametime jitter'; Act = 'Uninstall Razer Cortex (Windows Game Mode is cleaner)' },
        @{ Name = 'Insights / Powder Clipper';    Cat = 'Overlay/Clipper'; Procs = @('InsightsCapture','Powder'); InstRx = 'Insights Capture|Powder'; MinP = 4; MaxP = 10; OnlyRun = $false; Why = 'Background replay capture hooks GPU/disk continuously'; Act = 'Close or disable auto-recording during CS2' },
        @{ Name = 'ASUS Armoury Crate';           Cat = 'RGB/Mobo Bloat';  Procs = @('ArmouryCrate','ArmourySocketServer','AsusCertService','LightingService'); InstRx = 'Armoury Crate|AURA Service'; MinP = 3; MaxP = 8; OnlyRun = $false; Why = 'Notorious multi-service CPU & SMBus sensor polling drain'; Act = 'Use official ASUS Uninstall Tool if you do not need it' },
        @{ Name = 'Corsair iCUE';                 Cat = 'RGB/Peripheral';  Procs = @('iCUE','Corsair.Service','CorsairCpuIdService'); InstRx = 'Corsair iCUE'; MinP = 2; MaxP = 6; OnlyRun = $false; Why = 'Continuous USB/SMBus polling hurts 1% lows'; Act = 'Save Hardware Lighting to device memory & close/uninstall iCUE' },
        @{ Name = 'MSI Center / Dragon Center';   Cat = 'RGB/Mobo Bloat';  Procs = @('MSI.CentralServer','MSI.TerminalServer','DragonCenter'); InstRx = 'MSI Center|Dragon Center'; MinP = 2; MaxP = 6; OnlyRun = $false; Why = 'Heavy background telemetry, fan & RGB polling services'; Act = 'Set fan curves in BIOS & uninstall MSI Center' },
        @{ Name = 'Gigabyte Control Center (GCC)';Cat = 'RGB/Mobo Bloat';  Procs = @('GCC','GbtCloudService','RGBFusion'); InstRx = 'GIGABYTE Control Center|RGB Fusion'; MinP = 2; MaxP = 6; OnlyRun = $false; Why = 'Documented RGB/polling micro-stutter loops'; Act = 'Set fan curves in BIOS & uninstall GCC/RGB Fusion' },
        @{ Name = 'NZXT CAM';                     Cat = 'RGB/AIO Bloat';   Procs = @('NZXT CAM','cam_helper'); InstRx = 'NZXT CAM'; MinP = 2; MaxP = 5; OnlyRun = $false; Why = 'Continuous AIO/sensor polling & Electron UI overhead'; Act = 'Close NZXT CAM before matches if AIO keeps fan curve' },
        @{ Name = 'Lian Li L-Connect 3';          Cat = 'RGB/Fan Bloat';   Procs = @('L-Connect 3','LConnectService'); InstRx = 'L-Connect'; MinP = 2; MaxP = 5; OnlyRun = $false; Why = 'Continuous USB/RGB controller polling'; Act = 'Close UI before matches or use static BIOS fan control' },
        @{ Name = 'Razer Synapse';                Cat = 'Peripheral App';  Procs = @('Razer Synapse 3','RazerSynapse','RazerCentral'); InstRx = 'Razer Synapse'; MinP = 1; MaxP = 4; OnlyRun = $false; Why = 'Background Chromium/cloud sync & peripheral polling'; Act = 'Save DPI/profile to onboard mouse memory & close Synapse' },
        @{ Name = 'Logitech G HUB';               Cat = 'Peripheral App';  Procs = @('lghub','lghub_agent','lghub_updater'); InstRx = 'Logitech G HUB'; MinP = 1; MaxP = 3; OnlyRun = $false; Why = 'Background agent & telemetry polling'; Act = 'Use lightweight Logitech Onboard Memory Manager instead' },
        @{ Name = 'SignalRGB';                    Cat = 'RGB Engine';      Procs = @('SignalRgb','SignalRgbLauncher'); InstRx = 'SignalRGB'; MinP = 2; MaxP = 6; OnlyRun = $false; Why = 'Continuous 30-60 FPS lighting canvas & USB writes'; Act = 'Pause effects or exit SignalRGB before queueing' },
        @{ Name = 'HWiNFO64 / HWiNFO32';          Cat = 'Sensor Poller';   Procs = @('HWiNFO64','HWiNFO32'); InstRx = ''; MinP = 2; MaxP = 6; OnlyRun = $true;  Why = 'PCIe/SMBus sensor polling creates periodic 1% low spikes'; Act = 'Close during matches (use only when benchmarking)' },
        @{ Name = 'MSI Afterburner / RTSS';       Cat = 'Sensor/Overlay';  Procs = @('MSIAfterburner','RTSS'); InstRx = ''; MinP = 2; MaxP = 5; OnlyRun = $true;  Why = 'Active sensor polling & OSD hook add frametime spikes'; Act = 'Apply OC then close Afterburner/RTSS (driver holds OC)' },
        @{ Name = 'AIDA64 / OpenHWMonitor';       Cat = 'Sensor Poller';   Procs = @('aida64','OpenHardwareMonitor','LibreHardwareMonitor'); InstRx = ''; MinP = 2; MaxP = 5; OnlyRun = $true; Why = 'Continuous kernel/SMBus hardware sensor reads'; Act = 'Close before launching CS2' },
        @{ Name = 'Wallpaper Engine / Lively';    Cat = 'Live Wallpaper';  Procs = @('wallpaper32','wallpaper64','Lively'); InstRx = 'Wallpaper Engine|Lively Wallpaper'; MinP = 1; MaxP = 10; OnlyRun = $false; Why = 'Up to 10% GPU/VRAM loss if not paused in borderless/fullscreen'; Act = 'Set to "Stop (free memory)" on fullscreen or uninstall' },
        @{ Name = 'Rainmeter';                    Cat = 'Desktop Widget';  Procs = @('Rainmeter'); InstRx = 'Rainmeter'; MinP = 1; MaxP = 3; OnlyRun = $false; Why = 'Continuous desktop skin/CPU polling'; Act = 'Close before competitive matches or uninstall if unused' },
        @{ Name = 'Norton / McAfee Antivirus';    Cat = '3rd-Party AV';    Procs = @('NortonSecurity','nsWscSvc','McUICnt','mcshield','mfemms'); InstRx = 'Norton|McAfee'; MinP = 3; MaxP = 10; OnlyRun = $false; Why = 'Heavy real-time file/network hooks & background scans'; Act = 'Consider uninstalling (built-in Windows Defender is lighter)' },
        @{ Name = 'Avast / AVG Antivirus';        Cat = '3rd-Party AV';    Procs = @('AvastUI','AvastSvc','AVGUI','AVGSvc'); InstRx = 'Avast|AVG AntiVirus'; MinP = 3; MaxP = 9; OnlyRun = $false; Why = 'Heavy real-time scanning & popups hurt 1% lows'; Act = 'Consider uninstalling (built-in Windows Defender is lighter)' },
        @{ Name = 'Bitdefender / Kaspersky AV';   Cat = '3rd-Party AV';    Procs = @('bdagent','vsserv','avp','avpui'); InstRx = 'Bitdefender|Kaspersky'; MinP = 2; MaxP = 7; OnlyRun = $false; Why = 'Deep process/file hooking adds latency under load'; Act = 'Add CS2/FACEIT exclusions or switch to Windows Defender' },
        @{ Name = 'Killer Intelligence Center';   Cat = 'Network Bloat';   Procs = @('KillerNetworkService','KillerControlCenter','KAPSService'); InstRx = 'Killer (Performance|Intelligence|Control)'; MinP = 2; MaxP = 6; OnlyRun = $false; Why = 'Packet-shaping service & telemetry add CS2 ping/jitter spikes'; Act = 'Uninstall Killer Suite (keep raw Ethernet driver only)' }
    )

    $findings = New-Object System.Collections.Generic.List[object]
    $totMin = 0; $totMax = 0; $runCount = 0; $instCount = 0
    foreach ($c in $catalog) {
        $isRun = $false
        foreach ($pn in $c.Procs) { if ($runningProcs -contains $pn) { $isRun = $true; break } }
        $isInst = $false
        if (-not $isRun -and -not $c.OnlyRun -and $c.InstRx) {
            foreach ($inName in $installedNames) { if ($inName -match $c.InstRx) { $isInst = $true; break } }
        }
        if ($isRun -or $isInst) {
            $st = if ($isRun) { 'RUNNING' } else { 'INSTALLED' }
            if ($isRun) { $runCount++ } else { $instCount++ }
            $totMin += $c.MinP; $totMax += $c.MaxP
            $findings.Add([PSCustomObject]@{
                Name     = $c.Name
                Category = $c.Cat
                State    = $st
                MinPct   = $c.MinP
                MaxPct   = $c.MaxP
                Impact   = "-$($c.MinP)% to -$($c.MaxP)% P1/FPS"
                Why      = $c.Why
                Action   = $c.Act
            })
        }
    }
    $estMin = [int][Math]::Min(22, [Math]::Round($totMin * 0.65))
    $estMax = [int][Math]::Min(35, [Math]::Round($totMax * 0.65))
    if ($findings.Count -gt 0 -and $estMin -lt 1) { $estMin = 1 }
    if ($findings.Count -gt 0 -and $estMax -lt $estMin) { $estMax = $estMin + 2 }

    return [PSCustomObject]@{
        Items        = @($findings | Sort-Object @{ Expression = { if ($_.State -eq 'RUNNING') { 0 } else { 1 } } }, @{ Expression = { -$_.MaxPct } })
        TotalCount   = $findings.Count
        RunningCount = $runCount
        InstCount    = $instCount
        EstMinPct    = $estMin
        EstMaxPct    = $estMax
        SummaryText  = if ($findings.Count -gt 0) { "$($findings.Count) installed penalty app(s) detected ($runCount running) | Est. potential CS2 drain: ~${estMin}%-${estMax}% FPS/P1" }
                       else { "Clean! 0 installed FPS-penalty software detected." }
    }
}

function Get-SystemAuditSnapshot {
    $cpu  = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $os   = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $osBuild = if ($os -and $os.BuildNumber) { [int]$os.BuildNumber } else { 22621 }
    $supportsBbr2Uro = ($osBuild -ge 22621)
    $platPwr = Get-PlatformPowerProfile
    $isLaptop   = [bool]$platPwr.IsLaptop
    $hasBattery = [bool]$platPwr.HasBattery
    $gpu  = Get-NvidiaGpuInfo
    $cs2  = Get-SteamAndCs2Paths
    $nic  = Get-ActiveEthernetAdapter
    $wifiNic = Get-ActiveWifiAdapter
    $wifiUp  = [bool]$wifiNic
    $isGamingOnWifi = [bool]($wifiUp -and -not $nic)
    $connectionType = if ($nic -and $wifiUp) { 'Ethernet+WiFi' } elseif ($nic) { 'Ethernet' } elseif ($wifiUp) { 'WiFi' } else { 'Offline' }
    $hasPhysPrinter = Test-HasPhysicalPrinter
    $hasSsd = Test-OsDriveIsSsd
    $ramGb = if ($os) { [math]::Round($os.TotalVisibleMemorySize / 1MB, 1) } else { 16.0 }
    $freeGb = if ($os) { [math]::Round($os.FreePhysicalMemory / 1MB, 1) } else { 0.0 }
    $usedRamGb = [math]::Round([math]::Max(0.0, $ramGb - $freeGb), 1)
    $ramUsedPct = if ($ramGb -gt 0) { [int][math]::Round(($usedRamGb / $ramGb) * 100, 0) } else { 0 }
    $memDimms = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    $ramSpeed = if ($memDimms.Count -gt 0 -and $memDimms[0].ConfiguredClockSpeed) { [int]$memDimms[0].ConfiguredClockSpeed } else { 0 }
    $ramSmbios = if ($memDimms.Count -gt 0 -and $memDimms[0].SMBIOSMemoryType) { [int]$memDimms[0].SMBIOSMemoryType } else { 0 }
    $ramType = if ($ramSmbios -eq 34 -or $ramSpeed -ge 4400) { 'DDR5' } elseif ($ramSmbios -eq 26 -or $ramSpeed -ge 2000) { 'DDR4' } else { 'DDR' }
    $expoOk = if ($ramSpeed -eq 0) { $true } elseif ($ramType -eq 'DDR5') { $ramSpeed -ge 5600 } else { $ramSpeed -ge 3000 }

    # Detect background hardware sensor-polling / overlay tools that cause 1% low spikes
    $sensorTargets = @('HWiNFO64','HWiNFO32','MSIAfterburner','RTSS','OpenHardwareMonitor','LibreHardwareMonitor','aida64','iCUE','L-Connect 3','NZXT CAM','ArmouryCrate','Overwolf','PresentMon')
    $runningSensors = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -in $sensorTargets } | Select-Object -ExpandProperty ProcessName -Unique)

    # Mouse Raw Precision, StickyKeys, Widgets/Copilot/Bing, DWM Transparency
    $mouseReg  = Get-ItemProperty 'HKCU:\Control Panel\Mouse' -ErrorAction SilentlyContinue
    $stickyReg = Get-ItemProperty 'HKCU:\Control Panel\Accessibility\StickyKeys' -ErrorAction SilentlyContinue
    $dshReg    = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -ErrorAction SilentlyContinue
    $expPol    = Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' -ErrorAction SilentlyContinue
    $copPol    = Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -ErrorAction SilentlyContinue
    $persReg   = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction SilentlyContinue
    $mouseRawOk = ($mouseReg.MouseSpeed -eq '0' -and $mouseReg.MouseThreshold1 -eq '0' -and $mouseReg.MouseThreshold2 -eq '0')
    $stickyOff  = ($stickyReg.Flags -eq '10' -or $stickyReg.Flags -eq '506')
    $dcPol   = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -ErrorAction SilentlyContinue
    $aiPol   = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -ErrorAction SilentlyContinue
    $edgePol = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -ErrorAction SilentlyContinue
    $steamReg = Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
    $steamLowOk = if ($steamReg) { ($steamReg.GPUAccelWebViewsV3 -eq 0 -and $steamReg.SmoothScrollWebViews -eq 0) } else { $true }
    $polCleanOk = ($dcPol.AllowTelemetry -eq 0 -and $aiPol.AllowRecallEnablement -eq 0 -and $edgePol.StartupBoostEnabled -eq 0 -and $edgePol.BackgroundModeEnabled -eq 0 -and $steamLowOk)
    $shellCleanOk = ($dshReg.AllowNewsAndInterests -eq 0 -and $expPol.DisableSearchBoxSuggestions -eq 1 -and $copPol.TurnOffWindowsCopilot -eq 1 -and $persReg.EnableTransparency -eq 0 -and $polCleanOk)

    $cpuName = if ($cpu) { $cpu.Name.Trim() } else { 'Unknown CPU' }
    $topo    = Get-CpuTopologyInfo -CpuName $cpuName
    $cores   = if ($topo.PhysicalCores -gt 0) { $topo.PhysicalCores } elseif ($cpu) { [int]$cpu.NumberOfCores } else { 4 }
    $threads = if ($topo.LogicalProcessors -gt 0) { $topo.LogicalProcessors } elseif ($cpu) { [int]$cpu.NumberOfLogicalProcessors } else { 8 }
    $isAmd   = ($cpuName -match 'AMD|Ryzen')
    $isX3D   = ($cpuName -match 'X3D')
    $isDualCcdX3D  = ($isX3D -and ($cores -ge 12 -or $cpuName -match '(7900|7950|9900|9950|7945H|9955H)X3D'))
    $isHybridIntel = ([bool]$topo.IsHybrid -and -not $isAmd)
    $cpuArchTag = if ($isDualCcdX3D) { 'AMD Dual-CCD X3D' }
                  elseif ($isX3D) { 'AMD X3D V-Cache' }
                  elseif ($isAmd) { 'AMD Ryzen' }
                  elseif ($isHybridIntel) { "Intel Hybrid ($($topo.PCoreCount)P+$($topo.ECoreCount)E)" }
                  elseif ($cpuName -match 'Intel') { 'Intel Core' }
                  else { 'Desktop CPU' }

    # Power plan & NVMe/PCIe/USB idle (null-safe for S0ix laptops & SATA-only systems)
    $activePlanLine = (powercfg /getactivescheme 2>$null) -join ''
    $activePlanGuid = if ($activePlanLine -match '([0-9a-fA-F-]{36})') { $Matches[1].ToLower() } else { '' }
    $activePlanName = if ($activePlanLine -match '\(([^)]+)\)') { $Matches[1] } else { 'Balanced' }
    $nvmeAc = Get-PowerCfgAcIndex -SchemeGuid 'SCHEME_CURRENT' -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting 'd639518a-e56d-4345-8af2-b9f32fb26109'
    $aspmAc = Get-PowerCfgAcIndex -SchemeGuid 'SCHEME_CURRENT' -SubGroup 'SUB_PCIEXPRESS' -Setting 'ASPM'
    $nvmeZero = ($null -eq $nvmeAc -or $nvmeAc -eq 0)
    $aspmZero = ($null -eq $aspmAc -or $aspmAc -eq 0)
    $heteroOk = $true
    if ($isHybridIntel) {
        $hpCur = Get-PowerCfgAcIndex -SchemeGuid 'SCHEME_CURRENT' -SubGroup '54533251-82be-4824-96c1-47b60b740d00' -Setting '7f2f5cfa-f10c-4823-b5e1-e93ae85f46b5'
        $spCur = Get-PowerCfgAcIndex -SchemeGuid 'SCHEME_CURRENT' -SubGroup '54533251-82be-4824-96c1-47b60b740d00' -Setting '93b8b6dc-0698-4d1c-9ee4-0644e900c85d'
        if ($null -ne $hpCur -and $hpCur -ne 4) { $heteroOk = $false }
        if ($null -ne $spCur -and $spCur -ne 2) { $heteroOk = $false }
    }

    # USB power saving check (on laptops, restrict to HID peripherals so S0ix Modern Standby DRIPS stays intact)
    $usbFilterRx = if ($isLaptop) { 'HID\\VID_' } else { 'USB\\ROOT_HUB|HID\\VID_|USB\\VID_' }
    $usbDevs = @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceName -match $usbFilterRx })
    $usbStillOn = @($usbDevs | Where-Object { $_.Enable -eq $true }).Count

    # Display MPO, HAGS (Win11 default ON when absent or 2; 1 = explicitly disabled), DirectX Flip-Model + VRR, Game Mode
    $otm = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' -Name 'OverlayTestMode' -ErrorAction SilentlyContinue
    $mpoEnabled = ($null -eq $otm)
    $gfxDrv = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -ErrorAction SilentlyContinue
    $hagsOn = ($null -eq $gfxDrv -or $gfxDrv.HwSchMode -ne 1)
    $gb  = Get-ItemProperty 'HKCU:\Software\Microsoft\GameBar' -ErrorAction SilentlyContinue
    $dvr = Get-ItemProperty 'HKCU:\System\GameConfigStore' -ErrorAction SilentlyContinue
    $dx  = Get-ItemProperty 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' -ErrorAction SilentlyContinue
    $gameModeOk = ($gb.AllowAutoGameMode -eq 1 -and $gb.AutoGameModeEnabled -eq 1)
    $flipModelOk = ($dx.DirectXUserGlobalSettings -match 'SwapEffectUpgradeEnable=1')
    $vrrOptOk    = ($dx.DirectXUserGlobalSettings -match 'VRROptimizeEnable=1')
    $cs2GpuPrefOk = if ($cs2.Cs2Exe) { ($dx.($cs2.Cs2Exe) -match 'GpuPreference=2') } else { $true }

    # RAM, Kernel, Hibernate, Superfetch, MMCSS, PCIe MSI (GPU, USB xHCI, NIC & HD Audio)
    $mmReg   = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -ErrorAction SilentlyContinue
    $pfReg   = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' -ErrorAction SilentlyContinue
    $hibReg  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name 'HibernateEnabled' -ErrorAction SilentlyContinue
    $hibernateOff = ($null -ne $hibReg -and $hibReg.HibernateEnabled -eq 0)
    $hibernateOk  = ($isLaptop -or $hasBattery -or $hibernateOff)
    $superfetchOff = (-not $hasSsd -or ($null -ne $pfReg -and $pfReg.EnableSuperfetch -eq 0))
    $kernReg = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -ErrorAction SilentlyContinue
    $ptReg   = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -ErrorAction SilentlyContinue
    $ptOk    = ($isLaptop -or ($ptReg.PowerThrottlingOff -eq 1))
    $mmcss   = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -ErrorAction SilentlyContinue
    $netThrotOff = $false
    if ($null -ne $mmcss.NetworkThrottlingIndex) {
        try {
            $nti64 = [int64]$mmcss.NetworkThrottlingIndex
            $netThrotOff = ($nti64 -eq -1 -or $nti64 -eq 4294967295)
        } catch {}
    }
    $ramKernOk = ($kernReg.GlobalTimerResolutionRequests -eq 1 -and $ptOk -and $netThrotOff -and $hibernateOk -and $superfetchOff)

    $pciMsiTotal = 0; $pciMsiOn = 0
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Enum\PCI' -ErrorAction SilentlyContinue | ForEach-Object {
        foreach ($inst in (Get-ChildItem $_.PSPath -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty $inst.PSPath -ErrorAction SilentlyContinue
            $cg = [string]$p.ClassGUID; $sv = [string]$p.Service; $dd = [string]$p.DeviceDesc
            $isTarget = (
                $cg -ieq '{4d36e968-e325-11ce-bfc1-08002be10318}' -or
                $cg -ieq '{4d36e972-e325-11ce-bfc1-08002be10318}' -or
                $sv -match '^(nvlddmkm|amdkmdag|amdwddmg|igfx|igdkmdn64|xe|USBXHCI|HDAudBus|stornvme)$' -or
                $dd -match 'xHCI|High Definition Audio'
            )
            if ($isTarget) {
                $mp = Join-Path $inst.PSPath 'Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
                if (Test-Path $mp) {
                    $pciMsiTotal++
                    if ((Get-ItemProperty $mp -Name 'MSISupported' -ErrorAction SilentlyContinue).MSISupported -eq 1) { $pciMsiOn++ }
                }
            }
        }
    }
    $pciMsiOk = ($pciMsiTotal -eq 0 -or $pciMsiOn -eq $pciMsiTotal)
    $cs2Vid = Get-Cs2VideoAdvisory -SteamDir $cs2.SteamDir -Cores $cores -Threads $threads -IsNvidia $gpu.IsNvidia -HighCoreTier $topo.ShouldDefaultNoCore0

    # Check if Steam & CS2 shortcuts are configured to open with Core 0 disabled (topology-aware: CPU 0 on Arrow Lake/non-SMT, CPUs 0 & 1 on SMT/HT)
    $steamNoCore0Ok = $true
    $c0Lbl = if ($topo.Core0ThreadCount -eq 1) { 'CPU 0' } else { 'CPUs 0 & 1' }
    $steamNoCore0Detail = if ($isHybridIntel -and -not $topo.ShouldDefaultNoCore0) { "Opt-in on $($topo.PCoreCount)P+$($topo.ECoreCount)E Intel Hybrid (protects P-cores)" } else { 'Not required (<8 physical cores)' }
    if ($topo.ShouldDefaultNoCore0 -and $cs2.SteamExe) {
        $patchedLnks = 0; $totalLnks = 0
        $wshChk = New-Object -ComObject WScript.Shell
        foreach ($lp in (Get-SteamShortcutPaths)) {
            $totalLnks++
            try {
                $sc = $wshChk.CreateShortcut($lp)
                if ($sc.Arguments -match '/affinity\s+[0-9A-Fa-f]+') { $patchedLnks++ }
            } catch {}
        }
        $runVal = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Steam' -ErrorAction SilentlyContinue).Steam
        $runOk = (-not $runVal -or ($runVal -match '/affinity\s+[0-9A-Fa-f]+'))
        $helperExists = Test-Path (Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'Launch_Steam_NoCore0.ps1')
        $cs2Shortcuts = Get-Cs2ShortcutPaths
        $cs2Total = $cs2Shortcuts.Urls.Count + $cs2Shortcuts.Lnks.Count
        $cs2Patched = 0
        foreach ($cl in $cs2Shortcuts.Lnks) {
            try {
                $sc2 = $wshChk.CreateShortcut($cl)
                if ($sc2.Arguments -match 'Launch_Steam_NoCore0\.ps1') { $cs2Patched++ }
            } catch {}
        }
        $cs2Ok = ($helperExists -and $cs2Shortcuts.Urls.Count -eq 0 -and ($cs2Total -eq 0 -or $cs2Patched -eq $cs2Total))
        $steamNoCore0Ok = (($totalLnks -eq 0 -or $patchedLnks -eq $totalLnks) -and $runOk -and $cs2Ok)
        $cs2Tag = if ($cs2Total -gt 0) { " + $cs2Patched/$cs2Total CS2 icons" } else { '' }
        $steamNoCore0Detail = if ($steamNoCore0Ok) { "Active ($patchedLnks/$totalLnks Steam$cs2Tag patched; $c0Lbl disabled)" } else { "$patchedLnks/$totalLnks Steam$cs2Tag patched (Click 1-Click Optimize for default No-Core-0)" }
    }

    # Dynamic monitor max refresh rate audit (automatically detects 60/144/240/360/480/500/540 Hz max supported by primary screen!)
    $dispHz = Get-DisplayRefreshInfo
    $hzCur  = $dispHz.CurrentHz
    $hzMax  = $dispHz.MaxHz
    $hzAtMax = $dispHz.AtMax

    # Services & Tasks check (single batched CIM + Task Scheduler query for ~10x faster startup)
    $svcTargets = Get-WinCS2ServiceTargets -WiredOnlyNoWifi ([bool]$nic -and -not $wifiUp) -HasPhysicalPrinter $hasPhysPrinter -OsDriveIsSsd $hasSsd
    $svcMap = @{}
    $svcStateMap = @{}
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        $svcMap[$_.Name] = $_.StartMode
        $svcStateMap[$_.Name] = $_.State
    }
    $svcOkCount = 0
    foreach ($k in $svcTargets.Keys) {
        if (-not $svcMap.ContainsKey($k) -or $svcMap[$k] -eq $svcTargets[$k]) { $svcOkCount++ }
    }
    $taskTargets = Get-WinCS2TaskTargets
    $taskMap = @{}
    Get-ScheduledTask -ErrorAction SilentlyContinue | ForEach-Object { $taskMap[($_.TaskPath + $_.TaskName)] = $_.State.ToString() }
    $taskFound = 0; $taskDisabled = 0
    foreach ($t in $taskTargets) {
        $tk = $t.Path + $t.Name
        if ($taskMap.ContainsKey($tk)) {
            $taskFound++
            if ($taskMap[$tk] -eq 'Disabled') { $taskDisabled++ }
        }
    }

    # Network / BBRv2 / Loopback safety (multilingual disabled regex + Win10 build <22621 compatibility)
    $disRx = 'disabled|deaktiviert|d.sactiv|deshabilitado|uitgeschakeld|wy.{1,2}czony|desativado|disabilitato'
    $inet = Get-NetTCPSetting -SettingName 'Internet' -ErrorAction SilentlyContinue
    $cong = if ($inet) { [string]$inet.CongestionProvider } else { 'Unknown' }
    $udpLines = @(netsh int udp show global 2>$null | Where-Object { $_ -match ':' })
    $uroOff = if (-not $supportsBbr2Uro) { $true } else { ($udpLines.Count -ge 1 -and ($udpLines[0] -match $disRx)) }
    $usoOff = ($udpLines.Count -ge 2 -and ($udpLines[1] -match $disRx)) -or ($udpLines.Count -eq 1 -and -not $supportsBbr2Uro -and ($udpLines[0] -match $disRx))
    $v4LbLine = (netsh int ipv4 show global 2>$null | Select-String 'Loopback.*Mtu|Mtu.*Loopback' | Select-Object -First 1) -join ''
    $v6LbLine = (netsh int ipv6 show global 2>$null | Select-String 'Loopback.*Mtu|Mtu.*Loopback' | Select-Object -First 1) -join ''
    $v4Lb = ($v4LbLine -match $disRx)
    $v6Lb = if ([System.Net.Sockets.Socket]::OSSupportsIPv6) { ($v6LbLine -match $disRx) } else { $true }
    $pacerOff = $true
    if ($nic) {
        $pc = Get-NetAdapterBinding -Name $nic.Name -ComponentID 'ms_pacer' -ErrorAction SilentlyContinue
        if ($pc) { $pacerOff = (-not $pc.Enabled) }
    }
    $bbrAuditOk = if ($supportsBbr2Uro) { ($cong -eq 'BBR2' -and $v4Lb -and $v6Lb) } else { $true }

    # Anti-cheat & security
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    $vbsOn = ($dg -and $dg.VirtualizationBasedSecurityStatus -eq 2)
    $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
    $defOn = ($mp -and $mp.RealTimeProtectionEnabled)
    $faceit = ($svcMap.ContainsKey('FACEITService') -or $svcMap.ContainsKey('FACEIT'))
    $amdVcacheOk = (-not $isDualCcdX3D -or ($svcMap.ContainsKey('amd3dvcacheSvc') -and $svcMap['amd3dvcacheSvc'] -eq 'Auto' -and $svcStateMap['amd3dvcacheSvc'] -eq 'Running'))

    # CPU-architecture-aware power plan readiness check
    $planTargetOk = if ($isAmd -or $isHybridIntel) { $activePlanGuid -eq '381b4222-f694-41f0-9685-ff5bb260df2e' } else { $true }
    $powerOk = ($planTargetOk -and $nvmeZero -and $aspmZero -and $heteroOk)

    $nicSummary = if ($nic) {
        $ls = [string]$nic.LinkSpeed
        if (-not $ls -and $nic.Speed -gt 0) {
            if ($nic.Speed -ge 1000000000) { $ls = "$([math]::Round($nic.Speed / 1000000000, 1)) Gbps" }
            else { $ls = "$([math]::Round($nic.Speed / 1000000, 0)) Mbps" }
        }
        [PSCustomObject]@{
            Name                 = [string]$nic.Name
            LinkSpeed            = $ls
            Speed                = [int64]$nic.Speed
            InterfaceDescription = [string]$nic.InterfaceDescription
            InterfaceGuid        = [string]$nic.InterfaceGuid
            PnPDeviceID          = [string]$nic.PnPDeviceID
            ifIndex              = [int]$nic.ifIndex
        }
    } else { $null }

    $tdTag = if ($isHybridIntel) { " | ThreadDirector:$heteroOk" } else { '' }
    $spoolTag = if ($hasPhysPrinter) { ' (Spooler protected)' } else { ' (No phys printer -> Spooler off)' }
    $hibDet = if ($isLaptop -or $hasBattery) { 'Hib:Protected(Laptop)' } else { "HibOff:$hibernateOff" }
    $ptDet  = if ($isLaptop) { 'EcoQoS:Protected(Laptop)' } else { "PowerThrotOff:$($ptReg.PowerThrottlingOff)" }
    $bbrDet = if ($supportsBbr2Uro) { "TCP:$cong | IPv4/v6 LoopbackLargeMTU Off:$($v4Lb -and $v6Lb)" } else { "TCP:$cong (Win10 native CUBIC - BBRv2 requires Win11 22H2+)" }
    $uroDet = if ($supportsBbr2Uro) { "UDP URO Off:$uroOff | USO Off:$usoOff | ms_pacer Off:$pacerOff" } else { "UDP URO:N/A(Win10) | USO Off:$usoOff | ms_pacer Off:$pacerOff" }
    $connOk = [bool]$nic
    $connSev = if ($nic) { 'OK' } elseif ($isGamingOnWifi) { 'WARN' } else { 'TODO' }
    $connDet = if ($nic -and -not $wifiUp) {
        "Wired Ethernet active ($($nicSummary.Name) @ $($nicSummary.LinkSpeed)) - lowest CS2 jitter & packet loss"
    } elseif ($nic -and $wifiUp) {
        "Wired Ethernet active ($($nicSummary.Name) @ $($nicSummary.LinkSpeed)) | Wi-Fi also connected ($($wifiNic.Name) - WlanSvc protected)"
    } elseif ($isGamingOnWifi) {
        "Gaming on Wi-Fi ($($wifiNic.Name) @ $($wifiNic.LinkSpeed))! Switch to wired Ethernet for lowest CS2 jitter & packet loss (WlanSvc safely protected)"
    } else {
        "No active Ethernet or Wi-Fi adapter detected"
    }

    $checklist = @(
        [PSCustomObject]@{ Category = 'Power Plan, NVMe & PCIe ASPM';      Ok = $powerOk; Severity = $(if ($powerOk) { 'OK' } else { 'TODO' }); Detail = "$activePlanName | NVMeIdle=0:$nvmeZero | ASPM=0:$aspmZero$tdTag" },
        [PSCustomObject]@{ Category = 'USB Hubs & Peripheral Power';        Ok = ($usbStillOn -eq 0); Severity = $(if ($usbStillOn -eq 0) { 'OK' } else { 'TODO' }); Detail = "$($usbDevs.Count) devices checked, $usbStillOn still power-saving$(if ($isLaptop) { ' (HID-only for Laptop S0ix)' } else { '' })" },
        [PSCustomObject]@{ Category = 'Mouse Raw Input & StickyKeys';       Ok = ($mouseRawOk -and $stickyOff); Severity = $(if ($mouseRawOk -and $stickyOff) { 'OK' } else { 'TODO' }); Detail = "PointerAccelOff:$mouseRawOk | StickyKeysPopupOff:$stickyOff" },
        [PSCustomObject]@{ Category = 'Display MPO, HAGS & DX Flip';        Ok = ($mpoEnabled -and $hagsOn -and $flipModelOk -and $cs2GpuPrefOk); Severity = $(if ($mpoEnabled -and $hagsOn -and $flipModelOk -and $cs2GpuPrefOk) { 'OK' } else { 'TODO' }); Detail = "MPO:$mpoEnabled | HAGS:$hagsOn | Flip:$flipModelOk | VRR:$vrrOptOk | CS2 HighPerf:$cs2GpuPrefOk" },
        [PSCustomObject]@{ Category = 'Game Mode, Privacy, AI & Steam';     Ok = ($gameModeOk -and $dvr.GameDVR_Enabled -ne 1 -and $shellCleanOk); Severity = $(if ($gameModeOk -and $dvr.GameDVR_Enabled -ne 1 -and $shellCleanOk) { 'OK' } else { 'TODO' }); Detail = "GameMode:$gameModeOk | DVR:$($dvr.GameDVR_Enabled) | Telemetry/AI/EdgeBg Off:$polCleanOk | SteamWebGpuOff:$steamLowOk" },
        [PSCustomObject]@{ Category = 'Kernel Timer, MMCSS & RAM';          Ok = $ramKernOk; Severity = $(if ($ramKernOk) { 'OK' } else { 'TODO' }); Detail = "GlobalTimer:$($kernReg.GlobalTimerResolutionRequests) | $ptDet | $hibDet | SuperfetchOff:$superfetchOff" },
        [PSCustomObject]@{ Category = 'PCIe MSI (GPU/USB/NIC/Audio)';       Ok = $pciMsiOk; Severity = $(if ($pciMsiOk) { 'OK' } else { 'TODO' }); Detail = "$pciMsiOn / $pciMsiTotal PCIe devices (GPU/xHCI/NIC/Audio) using MSI Mode" },
        [PSCustomObject]@{ Category = 'Background Services Trimmed';        Ok = ($svcOkCount -ge ($svcTargets.Count - 1)); Severity = $(if ($svcOkCount -ge ($svcTargets.Count - 1)) { 'OK' } else { 'TODO' }); Detail = "$svcOkCount / $($svcTargets.Count) safe non-essential services tuned$spoolTag" },
        [PSCustomObject]@{ Category = 'Telemetry / CPU-Spike Tasks';        Ok = ($taskFound -eq 0 -or $taskDisabled -ge ($taskFound - 2)); Severity = $(if ($taskFound -eq 0 -or $taskDisabled -ge ($taskFound - 2)) { 'OK' } else { 'TODO' }); Detail = "$taskDisabled / $taskFound periodic background tasks disabled" },
        [PSCustomObject]@{ Category = 'Zero Sensor-Polling Overhead';       Ok = ($runningSensors.Count -eq 0); Severity = $(if ($runningSensors.Count -eq 0) { 'OK' } else { 'WARN' }); Detail = $(if ($runningSensors.Count -eq 0) { 'Clean (no HWiNFO/RTSS/Afterburner/iCUE polling)' } else { "Active polling: $($runningSensors -join ', ')" }) },
        [PSCustomObject]@{ Category = 'Connection Type (Ethernet vs Wi-Fi)'; Ok = $connOk; Severity = $connSev; Detail = $connDet },
        [PSCustomObject]@{ Category = 'Low-Jitter NIC & UDP URO/USO';       Ok = ($uroOff -and $usoOff -and $pacerOff); Severity = $(if ($uroOff -and $usoOff -and $pacerOff) { 'OK' } else { 'TODO' }); Detail = $uroDet },
        [PSCustomObject]@{ Category = 'Safe Win11 BBRv2 + Loopback';        Ok = $bbrAuditOk; Severity = $(if ($bbrAuditOk) { 'OK' } else { 'TODO' }); Detail = $bbrDet }
    )
    if ($isDualCcdX3D) {
        $vDet = if ($amdVcacheOk) { 'amd3dvcacheSvc Automatic & Running + Balanced + Game Mode ON (3D V-Cache CCD pinning active)' }
                else { 'amd3dvcacheSvc missing, stopped, or not Automatic! Install/repair AMD Chipset Drivers so CS2 pins to the 3D V-Cache CCD.' }
        $checklist += [PSCustomObject]@{ Category = 'AMD Dual-CCD X3D V-Cache Service'; Ok = $amdVcacheOk; Severity = $(if ($amdVcacheOk) { 'OK' } else { 'WARN' }); Detail = $vDet }
    }
    if ($hzMax -gt 0) {
        $hzDet = if ($hzAtMax) {
            "$hzCur Hz active (Max supported: $hzMax Hz @ $($dispHz.Width)x$($dispHz.Height))"
        } else {
            "$hzCur Hz active -> Screen supports $hzMax Hz! (Click 1-Click Optimize to switch to Max $hzMax Hz)"
        }
        $checklist += [PSCustomObject]@{ Category = 'Display Refresh Rate (Max Hz)'; Ok = $hzAtMax; Severity = $(if ($hzAtMax) { 'OK' } else { 'TODO' }); Detail = $hzDet }
    }
    if ($topo.ShouldDefaultNoCore0 -and $cs2.SteamExe) {
        $checklist += [PSCustomObject]@{ Category = "Steam Default No-Core-0 ($c0Lbl)"; Ok = $steamNoCore0Ok; Severity = $(if ($steamNoCore0Ok) { 'OK' } else { 'TODO' }); Detail = $steamNoCore0Detail }
    }
    if ($cs2Vid -and $cs2Vid.Found) {
        $checklist += [PSCustomObject]@{ Category = 'CS2 Optimal Video & Reflex'; Ok = $cs2Vid.Ok; Severity = $(if ($cs2Vid.Ok) { 'OK' } else { 'TODO' }); Detail = $cs2Vid.Detail }
    }

    # Unified Readiness Score = exact AuditPassedCount / AuditTotalCount so Ring % and PASS/TODO pill never conflict!
    $auditPassedCount = @($checklist | Where-Object { $_.Ok -eq $true }).Count
    $auditTotalCount  = $checklist.Count
    $auditTodoCount   = $auditTotalCount - $auditPassedCount
    $score            = if ($auditTotalCount -gt 0) { [int][math]::Round(($auditPassedCount / $auditTotalCount) * 100, 0) } else { 100 }

    return [PSCustomObject]@{
        CpuName            = $cpuName
        CpuArchTag         = $cpuArchTag
        CpuTopology        = $topo
        Cores              = $cores
        Threads            = $threads
        IsAmd              = $isAmd
        IsX3D              = $isX3D
        IsDualCcdX3D       = $isDualCcdX3D
        IsHybridIntel      = $isHybridIntel
        IsLaptop           = $isLaptop
        HasBattery         = $hasBattery
        OsBuild            = $osBuild
        PowerOk            = $powerOk
        RamGb              = $ramGb
        UsedRamGb          = $usedRamGb
        FreeRamGb          = $freeGb
        RamUsedPct         = $ramUsedPct
        RamSpeed           = $ramSpeed
        RamType            = $ramType
        ExpoOk             = $expoOk
        RunningSensors     = $runningSensors
        HasSsd             = $hasSsd
        HibernateOff       = $hibernateOff
        HasPhysicalPrinter = $hasPhysPrinter
        OsCaption          = if ($os) { "$($os.Caption) (Build $($os.BuildNumber))" } else { 'Windows' }
        Gpu                = $gpu
        Cs2                = $cs2
        Nic                = $nicSummary
        WifiAdapter        = $wifiNic
        WifiActive         = $wifiUp
        ConnectionType     = $connectionType
        IsGamingOnWifi     = $isGamingOnWifi
        ActivePlanName     = $activePlanName
        ActivePlanGuid     = $activePlanGuid
        Congestion         = $cong
        LoopbackSafe       = ($v4Lb -and $v6Lb)
        VbsOn              = $vbsOn
        DefenderOn         = $defOn
        FaceitPresent      = [bool]$faceit
        HasBackup          = (Test-Path (Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'baseline_backup.json'))
        FpsDrainAudit      = (Get-FpsDrainSoftwareAudit)
        Score              = $score
        AuditPassedCount   = $auditPassedCount
        AuditTodoCount     = $auditTodoCount
        AuditTotalCount    = $auditTotalCount
        ModuleCount        = (Get-DefaultOptimizeOptions).Count
        ServicesTunedCount = $svcOkCount
        ServicesTotalCount = $svcTargets.Count
        TasksDisabledCount = $taskDisabled
        TasksTotalCount    = $taskFound
        Checklist          = $checklist
    }
}

#endregion

#region --- Network Loopback Safety & NVAPI DRS Helpers ---

function Test-LoopbackTcp([System.Net.IPAddress]$Addr, [int]$SizeBytes) {
    $listener = $null; $client = $null; $server = $null
    try {
        $listener = [System.Net.Sockets.TcpListener]::new($Addr, 0)
        $listener.Start()
        $port = $listener.LocalEndpoint.Port
        $client = [System.Net.Sockets.TcpClient]::new($Addr.AddressFamily)
        $client.SendTimeout = 2000; $client.ReceiveTimeout = 2000; $client.NoDelay = $true
        if (-not $client.ConnectAsync($Addr, $port).Wait(2000)) { return $false }
        $server = $listener.AcceptTcpClient()
        $server.ReceiveTimeout = 2000; $server.SendTimeout = 2000
        $payload = New-Object byte[] $SizeBytes
        for ($i = 0; $i -lt $SizeBytes; $i++) { $payload[$i] = ($i % 251) }
        $cStream = $client.GetStream(); $sStream = $server.GetStream()
        $writeTask = $cStream.WriteAsync($payload, 0, $payload.Length)
        $buf = New-Object byte[] $SizeBytes; $read = 0
        while ($read -lt $SizeBytes) {
            $n = $sStream.Read($buf, $read, $SizeBytes - $read)
            if ($n -le 0) { break }
            $read += $n
        }
        if (-not $writeTask.Wait(2000)) { return $false }
        return ($read -eq $SizeBytes)
    } catch { return $false }
    finally {
        if ($server)   { $server.Close() }
        if ($client)   { $client.Close() }
        if ($listener) { $listener.Stop() }
    }
}

function Wait-NicUp([string]$NicName, [int]$TimeoutSeconds = 15) {
    for ($i = 0; $i -lt ($TimeoutSeconds * 2); $i++) {
        Start-Sleep -Milliseconds 500
        $a = Get-NetAdapter -Name $NicName -ErrorAction SilentlyContinue
        if ($a -and $a.Status -eq 'Up') { return $true }
    }
    return $false
}

function Get-PowerCfgAcIndex([string]$SchemeGuid, [string]$SubGroup, [string]$Setting) {
    # Locale-independent AC index parser: first 8-digit hex value in powercfg /qh is always Current AC Power Setting Index
    $q = (& powercfg.exe /qh $SchemeGuid $SubGroup $Setting 2>$null) -join "`n"
    $m = [regex]::Match($q, ':\s*0x([0-9a-fA-F]{8})')
    if ($m.Success) { return [Convert]::ToInt32($m.Groups[1].Value, 16) }
    return $null
}

function Resolve-NicEnumValue($Prop, [string]$DisplayPattern, [string]$FallbackRegVal = $null) {
    if ($Prop.ValidDisplayValues -and $Prop.ValidRegistryValues) {
        for ($i = 0; $i -lt $Prop.ValidDisplayValues.Count; $i++) {
            if ($Prop.ValidDisplayValues[$i] -match $DisplayPattern) { return [string]$Prop.ValidRegistryValues[$i] }
        }
        if ($null -ne $FallbackRegVal) {
            if ($Prop.ValidRegistryValues -contains $FallbackRegVal) { return [string]$FallbackRegVal }
            return $null
        }
    }
    return $FallbackRegVal
}

function Get-SteamShortcutPaths {
    $candidates = @(
        (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Steam.lnk'),
        (Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'Steam.lnk'),
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Steam\Steam.lnk'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Steam\Steam.lnk'),
        (Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Steam.lnk')
    )
    return @($candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique)
}

function Get-Cs2ShortcutPaths {
    $dirs = @(
        ([Environment]::GetFolderPath('Desktop')),
        ([Environment]::GetFolderPath('CommonDesktopDirectory')),
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Steam'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Steam')
    ) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique
    $urls = New-Object System.Collections.Generic.List[string]
    $lnks = New-Object System.Collections.Generic.List[string]
    foreach ($d in $dirs) {
        foreach ($f in @(Get-ChildItem -Path $d -File -ErrorAction SilentlyContinue)) {
            if ($f.Extension -ieq '.url') {
                $rawU = Get-Content -Path $f.FullName -Raw -ErrorAction SilentlyContinue
                if ($rawU -match 'steam://rungameid/730' -or $f.BaseName -imatch '^Counter-Strike\s*2$') {
                    $urls.Add($f.FullName)
                }
            } elseif ($f.Extension -ieq '.lnk' -and $f.BaseName -imatch '^Counter-Strike\s*2$') {
                $lnks.Add($f.FullName)
            }
        }
    }
    return [PSCustomObject]@{ Urls = @($urls | Select-Object -Unique); Lnks = @($lnks | Select-Object -Unique) }
}

function Get-Cs2VideoAdvisory {
    param(
        [string]$SteamDir,
        [int]$Cores = 0,
        [int]$Threads = 0,
        [bool]$IsNvidia = $false,
        [bool]$HighCoreTier = $false
    )
    # Inspects cs2_video.txt & localconfig.vdf for optimal CS2 FPS/latency video keys, MSAA <= 2x & unified topology Reflex/Priority rule
    if (-not $PSBoundParameters.ContainsKey('HighCoreTier')) {
        $HighCoreTier = (Get-CpuTopologyInfo).ShouldDefaultNoCore0
    }
    if (-not $SteamDir) { return [PSCustomObject]@{ Found = $false; Ok = $true; Detail = 'Not detected' } }
    $ud = Join-Path $SteamDir 'userdata'
    if (-not (Test-Path $ud)) { return [PSCustomObject]@{ Found = $false; Ok = $true; Detail = 'Not detected' } }
    $vidFile = Get-ChildItem -Path $ud -Filter 'cs2_video.txt' -Recurse -Depth 4 -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $vidFile) { return [PSCustomObject]@{ Found = $false; Ok = $true; Detail = 'Not detected' } }
    try {
        $raw = Get-Content -Path $vidFile.FullName -Raw -ErrorAction Stop
        $issues = @()
        $notes  = @()
        if ($raw -match '"setting\.mat_vsync"\s+"1"')                         { $issues += 'VSync ON' }
        if ($raw -match '"setting\.videocfg_ao_detail"\s+"([1-9]\d*)"')       { $issues += 'Ambient Occlusion ON (+15-35 P1 FPS when OFF)' }
        if ($raw -match '"setting\.videocfg_hdr_detail"\s+"-1"')              { $issues += 'HDR=Quality (set Performance)' }
        if ($raw -match '"setting\.videocfg_fsr_detail"\s+"([1-9]\d*)"')      { $issues += 'FSR Enabled (disable for clarity)' }
        if ($raw -match '"setting\.videocfg_particle_detail"\s+"([1-9]\d*)"') { $issues += 'Particles High (set Low)' }
        if ($raw -match '"setting\.shaderquality"\s+"([1-9]\d*)"')            { $issues += 'Shaders High (set Low)' }
        if ($raw -match '"setting\.videocfg_texture_detail"\s+"([1-9]\d*)"')  { $issues += 'Model/Texture High (set Low)' }
        if ($raw -match '"setting\.r_texturefilteringquality"\s+"([1-9]\d*)"'){ $issues += 'Texture Filtering > Bilinear' }
        if ($raw -match '"setting\.videocfg_dynamic_shadows"\s+"0"')          { $issues += 'Dynamic Shadows OFF (set All for competitive visibility)' }
        if ($raw -match '"setting\.msaa_samples"\s+"(\d+)"' -and [int]$Matches[1] -gt 2) {
            $issues += "MSAA $($Matches[1])x (cap at 2x MSAA or lower for higher 1% Lows)"
        }
        if ($IsNvidia) {
            $resW = if ($raw -match '"setting\.defaultres"\s+"(\d+)"') { [int]$Matches[1] } else { 0 }
            $resH = if ($raw -match '"setting\.defaultresheight"\s+"(\d+)"') { [int]$Matches[1] } else { 0 }
            $isProRes  = ($resW -gt 0 -and $resH -gt 0 -and ($resW * $resH) -le (1280 * 960))
            $is8C16T   = $HighCoreTier
            $hasLowLat = ($raw -match '"setting\.r_low_latency"\s+"(\d+)"')
            $lowLatVal = if ($hasLowLat) { [int]$Matches[1] } else { -1 }

            $sid = if ($vidFile.FullName -match '\\userdata\\(\d+)\\730\\') { $Matches[1] } else { '' }
            $lcPath = if ($sid) { Join-Path (Join-Path $ud $sid) 'config\localconfig.vdf' } else { '' }
            $hasNoRefOpt = $false
            if ($lcPath -and (Test-Path $lcPath)) {
                $lcRaw = [System.IO.File]::ReadAllText($lcPath, [System.Text.UTF8Encoding]::new($false))
                $mStart = [regex]::Match($lcRaw, '"730"\s*\{')
                if ($mStart.Success) {
                    $depth = 0; $bStart = $mStart.Index + $mStart.Length - 1; $bEnd = -1
                    for ($ci = $bStart; $ci -lt $lcRaw.Length; $ci++) {
                        $ch = $lcRaw[$ci]
                        if ($ch -eq '{') { $depth++ }
                        elseif ($ch -eq '}') { $depth--; if ($depth -eq 0) { $bEnd = $ci; break } }
                    }
                    if ($bEnd -gt $bStart) {
                        $blk730 = $lcRaw.Substring($bStart, $bEnd - $bStart + 1)
                        if ($blk730 -match '"LaunchOptions"\s*"([^"]*)"' -and ($Matches[1] -match '(^|\s)-noreflex(\s|$)')) { $hasNoRefOpt = $true }
                    }
                }
            }

            if ($is8C16T -and $isProRes) {
                if ($lowLatVal -eq 0 -and $hasNoRefOpt) {
                    $notes += "Reflex OFF + -noreflex (default on 8P+/16T+ @ ${resW}x${resH})"
                } else {
                    $issues += "Set Reflex OFF + -noreflex launch option (default on 8P+/16T+ @ ${resW}x${resH})"
                }
            } else {
                if ($lowLatVal -eq 0) {
                    $issues += 'NVIDIA Reflex OFF (enable Reflex default; -noreflex default is for 8P+/16T+ @ <=1280x960)'
                } elseif ($lowLatVal -gt 0) {
                    $notes += 'NVIDIA Reflex Enabled (recommended default)'
                }
            }
        }
        $ifeoPri = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\cs2.exe\PerfOptions' -Name 'CpuPriorityClass' -ErrorAction SilentlyContinue).CpuPriorityClass
        $wantPri = if ($HighCoreTier) { 3 } else { 6 }
        if ($ifeoPri -eq $wantPri) {
            $priTag = if ($wantPri -eq 3) { 'CS2 High Priority (FACEIT-safe IFEO=3 + -high; Core 0 reserved for Mouse/OS)' } else { 'CS2 Above Normal Priority (IFEO=6; protects Mouse/Audio on <8P/16T)' }
            $notes += $priTag
        } else {
            $issues += "CS2 CPU Priority Normal (Click 1-Click Optimize for FACEIT-safe $(if($wantPri -eq 3){'High'}else{'Above Normal'}) Priority)"
        }

        if ($issues.Count -eq 0) {
            $extra = if ($notes.Count -gt 0) { ' | ' + ($notes -join ' | ') } else { '' }
            return [PSCustomObject]@{ Found = $true; Ok = $true; Detail = "Optimal (MSAA<=2x, AO/VSync/FSR OFF, HDR Perf, DynShadows All, Low Details$extra)" }
        }
        $allMsg = $issues + $notes
        return [PSCustomObject]@{ Found = $true; Ok = $false; Detail = ($allMsg -join ' | ') }
    } catch {
        return [PSCustomObject]@{ Found = $false; Ok = $true; Detail = 'Unreadable' }
    }
}

function Invoke-OptimizeCs2VideoConfig {
    param(
        [string]$SteamDir,
        [int]$Cores,
        [int]$Threads,
        [bool]$IsNvidia,
        [bool]$HighCoreTier = $false,
        [object]$LogQueue = $null
    )
    # Applies ALL optimal CS2 FPS/latency video keys in 1 click (keeps resolution, monitor, fullscreen & aspect ratio intact)
    if (-not $PSBoundParameters.ContainsKey('HighCoreTier')) {
        $HighCoreTier = (Get-CpuTopologyInfo).ShouldDefaultNoCore0
    }
    if (-not $SteamDir) { return 0 }
    $ud = Join-Path $SteamDir 'userdata'
    if (-not (Test-Path $ud)) { return 0 }
    $vidFiles = @(Get-ChildItem -Path $ud -Filter 'cs2_video.txt' -Recurse -Depth 4 -ErrorAction SilentlyContinue)
    if ($vidFiles.Count -eq 0) {
        Write-AppLog "[INFO] No cs2_video.txt found yet (launch CS2 once to generate it)." $LogQueue
        return 0
    }
    $bakRoot = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'cs2_config_backup'
    if (-not (Test-Path $bakRoot)) { New-Item -Path $bakRoot -ItemType Directory -Force | Out-Null }

    $is8C16T = $HighCoreTier
    $updated = 0

    foreach ($vf in $vidFiles) {
        try {
            $steamId = if ($vf.FullName -match '\\userdata\\(\d+)\\730\\') { $Matches[1] } else { 'default' }
            $idBakDir = Join-Path $bakRoot $steamId
            if (-not (Test-Path $idBakDir)) { New-Item -Path $idBakDir -ItemType Directory -Force | Out-Null }
            $vfBak = Join-Path $idBakDir 'cs2_video.txt'
            if (-not (Test-Path $vfBak)) { Copy-Item -Path $vf.FullName -Destination $vfBak -Force -ErrorAction SilentlyContinue }

            $raw = [System.IO.File]::ReadAllText($vf.FullName, [System.Text.UTF8Encoding]::new($false))
            $resW = if ($raw -match '"setting\.defaultres"\s+"(\d+)"') { [int]$Matches[1] } else { 0 }
            $resH = if ($raw -match '"setting\.defaultresheight"\s+"(\d+)"') { [int]$Matches[1] } else { 0 }
            $isProRes    = ($resW -gt 0 -and $resH -gt 0 -and ($resW * $resH) -le (1280 * 960))
            $useNoReflex = ($IsNvidia -and $is8C16T -and $isProRes)

            $kvSet = [ordered]@{
                'setting.mat_vsync'                  = '0'
                'setting.videocfg_ao_detail'         = '0'
                'setting.videocfg_hdr_detail'        = '3'
                'setting.videocfg_fsr_detail'        = '0'
                'setting.videocfg_particle_detail'   = '0'
                'setting.shaderquality'              = '0'
                'setting.videocfg_texture_detail'    = '0'
                'setting.r_texturefilteringquality'  = '0'
                'setting.videocfg_dynamic_shadows'   = '1'
                'setting.r_player_visibility_mode'   = '1'
            }
            # Cap MSAA at 2x or lower (if 4x/8x -> drop to 2x; if already 0 or 2 -> keep user's choice)
            if ($raw -match '"setting\.msaa_samples"\s+"(\d+)"' -and [int]$Matches[1] -gt 2) {
                $kvSet['setting.msaa_samples'] = '2'
            }
            # Adapt CS2 refresh rate automatically to the monitor's exact max supported Hz (e.g. 240Hz, 360Hz, 500Hz!)
            $cs2Disp = Get-DisplayRefreshInfo -TargetWidth $resW -TargetHeight $resH
            if ($cs2Disp.MaxHz -gt 0) {
                $curNum = if ($raw -match '"setting\.refreshrate_numerator"\s+"(\d+)"')   { [int]$Matches[1] } else { 0 }
                $curDen = if ($raw -match '"setting\.refreshrate_denominator"\s+"(\d+)"') { [int]$Matches[1] } else { 1 }
                if ($curDen -le 0) { $curDen = 1 }
                $curCs2Hz = if ($curNum -gt 0) { [math]::Round($curNum / $curDen, 1) } else { 0 }
                if ($curCs2Hz -lt ($cs2Disp.MaxHz - 1)) {
                    $kvSet['setting.refreshrate_numerator']   = [string]$cs2Disp.MaxHz
                    $kvSet['setting.refreshrate_denominator'] = '1'
                }
            }
            if ($IsNvidia) {
                $kvSet['setting.r_low_latency'] = if ($useNoReflex) { '0' } else { '1' }
            }

            $newRaw = $raw
            foreach ($k in $kvSet.Keys) {
                $val = $kvSet[$k]
                $esc = [regex]::Escape($k)
                if ($newRaw -match "`"$esc`"\s+`"[^`"]*`"") {
                    $newRaw = [regex]::Replace($newRaw, "(`"$esc`"\s+)`"[^`"]*`"", "`${1}`"$val`"")
                } elseif ($newRaw -match '\}\s*$') {
                    $newRaw = [regex]::Replace($newRaw, '\}\s*$', "`t`"$k`"`t`t`"$val`"`r`n}`r`n")
                }
            }
            [System.IO.File]::WriteAllText($vf.FullName, $newRaw, [System.Text.UTF8Encoding]::new($false))
            $updated++

            # Anti-mouse-lag CPU Priority for cs2.exe (100% FACEIT AC / VAC / Vanguard safe - no Debugger, no hooks):
            # - On 8C/16T+ (Core 0 freed for csrss Raw Input, dwm, USB xHCI, Audio & FACEIT AC): High (CpuPriorityClass=3 + -high)
            # - On <8C/16T (shared cores): Above Normal (CpuPriorityClass=6, priority 10 < csrss/dwm 13) so mouse & Discord never stutter!
            $ifeoPerf = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\cs2.exe\PerfOptions'
            if (-not (Test-Path $ifeoPerf)) { New-Item -Path $ifeoPerf -Force -ErrorAction SilentlyContinue | Out-Null }
            $targetPri = if ($is8C16T) { 3 } else { 6 }
            Set-ItemProperty -Path $ifeoPerf -Name 'CpuPriorityClass' -Value $targetPri -Type DWord -Force -ErrorAction SilentlyContinue

            # Hardware-aware launch options in localconfig.vdf: adds -high on 8C/16T+ (+ -noreflex on 8C/16T+ @ <=1280x960)
            $lcPath = Join-Path (Join-Path $ud $steamId) 'config\localconfig.vdf'
            if (Test-Path $lcPath) {
                $lcBak = Join-Path $idBakDir 'localconfig.vdf'
                if (-not (Test-Path $lcBak)) { Copy-Item -Path $lcPath -Destination $lcBak -Force -ErrorAction SilentlyContinue }
                $lcRaw = [System.IO.File]::ReadAllText($lcPath, [System.Text.UTF8Encoding]::new($false))
                $mStart = [regex]::Match($lcRaw, '"730"\s*\{')
                if ($mStart.Success) {
                    $depth = 0; $bStart = $mStart.Index + $mStart.Length - 1; $bEnd = -1
                    for ($ci = $bStart; $ci -lt $lcRaw.Length; $ci++) {
                        $ch = $lcRaw[$ci]
                        if ($ch -eq '{') { $depth++ }
                        elseif ($ch -eq '}') { $depth--; if ($depth -eq 0) { $bEnd = $ci; break } }
                    }
                    if ($bEnd -gt $bStart) {
                        $wantFlags = @('-nojoy')
                        if ($is8C16T)     { $wantFlags += '-high' }
                        if ($useNoReflex) { $wantFlags += '-noreflex' }
                        else              { $wantFlags += '+engine_low_latency_sleep_after_client_tick true' }
                        if ($wantFlags.Count -gt 0) {
                            $blk = $lcRaw.Substring($bStart, $bEnd - $bStart + 1)
                            $mLo = [regex]::Match($blk, '("LaunchOptions"\s*")([^"]*)(")')
                            if ($mLo.Success) {
                                $curLo = $mLo.Groups[2].Value.Trim()
                                $newLo = $curLo
                                foreach ($flg in $wantFlags) {
                                    $ef = [regex]::Escape($flg)
                                    if ($newLo -notmatch "(^|\s)$ef(\s|$)") {
                                        $newLo = if ($newLo) { "$newLo $flg" } else { $flg }
                                    }
                                }
                                if ($newLo -ne $curLo) {
                                    $newBlk = $blk.Substring(0, $mLo.Index) + $mLo.Groups[1].Value + $newLo + $mLo.Groups[3].Value + $blk.Substring($mLo.Index + $mLo.Length)
                                    $lcRaw = $lcRaw.Substring(0, $bStart) + $newBlk + $lcRaw.Substring($bEnd + 1)
                                    [System.IO.File]::WriteAllText($lcPath, $lcRaw, [System.Text.UTF8Encoding]::new($false))
                                }
                            } else {
                                $flgStr = ($wantFlags -join ' ')
                                $ins = "`t`t`t`t`t`t`"LaunchOptions`"`t`t`"$flgStr`"`r`n"
                                $insertAt = $blk.LastIndexOf('}')
                                $newBlk = $blk.Substring(0, $insertAt) + $ins + $blk.Substring($insertAt)
                                $lcRaw = $lcRaw.Substring(0, $bStart) + $newBlk + $lcRaw.Substring($bEnd + 1)
                                [System.IO.File]::WriteAllText($lcPath, $lcRaw, [System.Text.UTF8Encoding]::new($false))
                            }
                        }
                    }
                }
            }

            $priLabel = if ($is8C16T) { 'High CPU Priority (FACEIT-safe IFEO=3 + -high)' } else { 'Above Normal CPU Priority (IFEO=6; zero mouse lag on <8C/16T)' }
            $refMsg = if (-not $IsNvidia) { 'Non-NVIDIA' } elseif ($useNoReflex) { "Reflex OFF + -noreflex (8C/16T+ @ ${resW}x${resH} default)" } else { 'NVIDIA Reflex Enabled (default)' }
            Write-AppLog "[OK] Optimized CS2 video & priority ($steamId): $priLabel, MSAA<=2x, VSync/AO/FSR OFF, HDR Perf, DynShadows All, Low Details, $refMsg (backed up)." $LogQueue
        } catch {
            Write-AppLog "[WARN] Could not update $($vf.FullName): $($_.Exception.Message)" $LogQueue
        }
    }
    return $updated
}

function Test-Is8Core16ThreadOrHigher {
    # Topology-aware default check: true on AMD/homogeneous CPUs with >=8 physical cores,
    # and on Intel Hybrid ONLY when PCoreCount >= 8 (never starves 6P hybrid CPUs like 12600K/13600K/14600K/Ultra 5 245K)
    $topo = Get-CpuTopologyInfo
    return [bool]$topo.ShouldDefaultNoCore0
}

function Invoke-ConfigureSteamNoCore0Default([string]$SteamExe, [int]$Cores, [int]$Threads, [bool]$WasSteamRunning, [object]$LogQueue = $null) {
    # Configures Windows auto-start Steam, default Steam icons & CS2 steam:// shortcut to launch with Core 0 disabled
    # Uses real CPU topology Core0Mask (0x1 on Arrow Lake/non-SMT, 0x3 on SMT/HT) while keeping E-cores in mask for Thread Director
    if (-not $SteamExe -or -not (Test-Path $SteamExe)) { return }
    if ($Threads -lt 4) {
        Write-AppLog "[SKIP] CPU has only $Threads threads - skipping Core 0 exclusion for safety." $LogQueue
        return
    }
    $topo = Get-CpuTopologyInfo
    $core0Mask = if ($topo.Core0Mask -gt 0) { [uint64]$topo.Core0Mask } else { [uint64]3 }
    $c0Lbl = if ($topo.Core0ThreadCount -eq 1) { 'CPU 0' } else { 'CPUs 0 & 1' }
    $allMask = if ($Threads -ge 64) { [uint64]::MaxValue } else { ([uint64]1 -shl $Threads) - 1 }
    $maskHex = ('{0:X}' -f ($allMask -band ([uint64]::MaxValue - $core0Mask)))
    $steamDir = Split-Path $SteamExe -Parent

    # 1. Patch all existing Steam.lnk shortcuts (Desktop, Public Desktop, Start Menu, Taskbar) with WindowStyle=7 (Minimized, zero flash) & native Steam icon
    $wsh = New-Object -ComObject WScript.Shell
    $patchedCount = 0
    foreach ($lp in (Get-SteamShortcutPaths)) {
        try {
            $sc = $wsh.CreateShortcut($lp)
            $sc.TargetPath       = "$env:SystemRoot\System32\cmd.exe"
            $sc.Arguments        = "/c start `"`" /affinity $maskHex `"$SteamExe`""
            $sc.WorkingDirectory = $steamDir
            $sc.IconLocation     = "$SteamExe,0"
            $sc.WindowStyle      = 7
            $sc.Save()
            $patchedCount++
        } catch {}
    }

    # 2. If Steam auto-starts with Windows (HKCU\...\Run\Steam), wrap it cleanly with hidden /affinity launch
    $runPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $curRun  = (Get-ItemProperty -Path $runPath -Name 'Steam' -ErrorAction SilentlyContinue).Steam
    $runPatched = $false
    if ($curRun -and $curRun -notmatch '/affinity\s+[0-9A-Fa-f]+') {
        $extraFlag = if ($curRun -match '-silent') { ' -silent' } else { '' }
        $newRun = "powershell.exe -NoProfile -WindowStyle Hidden -Command `"Start-Process cmd.exe -ArgumentList '/c start \`"\`" /affinity $maskHex \`"$SteamExe\`"$extraFlag' -WindowStyle Hidden`""
        Set-ItemProperty -Path $runPath -Name 'Steam' -Value $newRun -Type String -Force -ErrorAction SilentlyContinue
        $runPatched = $true
    }

    # 3. Create native zero-flash Steam/CS2 No-Core-0 helper & convert Counter-Strike 2.url -> Counter-Strike 2.lnk (immune to Steam resetting steam:// registry!)
    $dataDir   = Join-Path $env:USERPROFILE 'WinCS2Lab'
    if (-not (Test-Path $dataDir)) { New-Item -Path $dataDir -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null }
    $helperPs1 = Join-Path $dataDir 'Launch_Steam_NoCore0.ps1'
    $escSteam  = $SteamExe.Replace("'", "''")
    $helperBody = @'
param([string]$UrlArg = '')
$steamExe  = '__STEAM_EXE__'
$maskHex   = '__MASK_HEX__'
$core0Mask = [uint64]__CORE0_MASK__
$maskInt   = [Convert]::ToUInt64($maskHex, 16)
$running   = @(Get-Process -Name 'steam' -ErrorAction SilentlyContinue)
if ($running.Count -gt 0) {
    foreach ($sp in $running) {
        try {
            if (([uint64]$sp.ProcessorAffinity.ToInt64() -band $core0Mask) -ne 0) {
                $sp.ProcessorAffinity = [IntPtr]([int64]$maskInt)
            }
        } catch {}
    }
    if ($UrlArg) { Start-Process -FilePath $steamExe -ArgumentList @('--', $UrlArg) }
    else { Start-Process -FilePath $steamExe }
} else {
    $q = [char]34
    $argPart = if ($UrlArg) { " -- $q$UrlArg$q" } else { '' }
    $cmdLine = "/c start $q$q /affinity $maskHex $q$steamExe$q$argPart"
    Start-Process -FilePath 'cmd.exe' -ArgumentList $cmdLine -WindowStyle Hidden
}
'@
    $helperBody = $helperBody.Replace('__STEAM_EXE__', $escSteam).Replace('__MASK_HEX__', $maskHex).Replace('__CORE0_MASK__', [string]$core0Mask)
    Set-Content -Path $helperPs1 -Value $helperBody -Encoding ASCII -Force -ErrorAction SilentlyContinue

    $cs2Info = Get-SteamAndCs2Paths
    $psExe   = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $urlBakDir = Join-Path $dataDir 'cs2_url_backup'
    $manifestPath = Join-Path $urlBakDir 'manifest.json'
    $manifest = @()
    if (Test-Path $manifestPath) {
        try { $manifest = @(Get-Content -Path $manifestPath -Raw | ConvertFrom-Json) } catch { $manifest = @() }
    }
    $cs2Sc = Get-Cs2ShortcutPaths
    $cs2Patched = 0
    foreach ($uf in $cs2Sc.Urls) {
        try {
            if (-not (Test-Path $urlBakDir)) { New-Item -Path $urlBakDir -ItemType Directory -Force | Out-Null }
            $rawU = Get-Content -Path $uf -Raw -ErrorAction SilentlyContinue
            $icoPath = if ($rawU -match '(?m)^IconFile=(.+)$') { $Matches[1].Trim() } elseif ($cs2Info.Cs2Exe) { $cs2Info.Cs2Exe } else { $SteamExe }
            $bakFileName = ([Guid]::NewGuid().ToString('N') + '.url')
            $bakDst = Join-Path $urlBakDir $bakFileName
            $existingEntry = $manifest | Where-Object { $_.OrigUrl -ieq $uf } | Select-Object -First 1
            if (-not $existingEntry) {
                Copy-Item -Path $uf -Destination $bakDst -Force -ErrorAction SilentlyContinue
            } else {
                $bakDst = $existingEntry.BackupPath
            }
            $lnkPath = [System.IO.Path]::ChangeExtension($uf, '.lnk')
            $sc2 = $wsh.CreateShortcut($lnkPath)
            $sc2.TargetPath       = $psExe
            $sc2.Arguments        = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$helperPs1`" `"steam://rungameid/730`""
            $sc2.WorkingDirectory = $steamDir
            $sc2.IconLocation     = "$icoPath,0"
            $sc2.WindowStyle      = 7
            $sc2.Save()
            try { [System.IO.File]::SetAttributes($uf, [System.IO.FileAttributes]::Normal) } catch {}
            Remove-Item -LiteralPath $uf -Force -ErrorAction Stop
            if (-not $existingEntry) {
                $manifest += [PSCustomObject]@{ OrigUrl = $uf; NewLnk = $lnkPath; BackupPath = $bakDst }
            }
            $cs2Patched++
        } catch {
            Write-AppLog "[WARN] Could not convert CS2 shortcut '$uf' -> .lnk: $($_.Exception.Message)" $LogQueue
        }
    }
    foreach ($lf in $cs2Sc.Lnks) {
        try {
            $sc2 = $wsh.CreateShortcut($lf)
            if ($sc2.Arguments -notmatch 'Launch_Steam_NoCore0\.ps1') {
                $sc2.TargetPath       = $psExe
                $sc2.Arguments        = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$helperPs1`" `"steam://rungameid/730`""
                $sc2.WorkingDirectory = $steamDir
                if (-not $sc2.IconLocation -and $cs2Info.Cs2Exe) { $sc2.IconLocation = "$($cs2Info.Cs2Exe),0" }
                $sc2.WindowStyle      = 7
                $sc2.Save()
            }
            $cs2Patched++
        } catch {
            Write-AppLog "[WARN] Could not update CS2 shortcut '$lf': $($_.Exception.Message)" $LogQueue
        }
    }
    # Clean up legacy Desktop Launch_Steam_CS2_NoCore0.bat if present (replaced by zero-flash native shortcuts)
    $legacyBat = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Launch_Steam_CS2_NoCore0.bat'
    if (Test-Path $legacyBat) { Remove-Item -LiteralPath $legacyBat -Force -ErrorAction SilentlyContinue }
    if ($manifest.Count -gt 0 -and (Test-Path $urlBakDir)) {
        $manifest | ConvertTo-Json -Depth 4 | Set-Content -Path $manifestPath -Encoding UTF8 -Force
    }

    Write-AppLog "[OK] Steam auto-start, $patchedCount Steam icon(s) & $cs2Patched CS2 shortcut(s) configured to launch with Core 0 ($c0Lbl) disabled (${Cores}C/${Threads}T, affinity 0x$maskHex; immune to Steam updates)." $LogQueue

    # 4. If Steam was running before optimization (and CS2 is NOT running), relaunch Steam immediately with Core 0 disabled
    $cs2Active = [bool](Get-Process -Name 'cs2' -ErrorAction SilentlyContinue)
    if ($WasSteamRunning -and -not $cs2Active) {
        try {
            Start-Process -FilePath 'cmd.exe' -ArgumentList "/c start `"`" /affinity $maskHex `"$SteamExe`" -silent" -WindowStyle Hidden
            Write-AppLog "[OK] Relaunched Steam silently with Core 0 disabled (0x$maskHex)." $LogQueue
        } catch {}
    }
}

function Invoke-ApplyNvidiaDrsCs2Profile([object]$LogQueue = $null) {
    $drsBakDir = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'nvidia_drs_backup'
    if (-not (Test-Path $drsBakDir)) {
        New-Item -Path $drsBakDir -ItemType Directory -Force | Out-Null
        Copy-Item 'C:\ProgramData\NVIDIA Corporation\Drs\nvdrsdb*.bin' -Destination $drsBakDir -Force -ErrorAction SilentlyContinue
    }
    if (-not ('WinCS2LabNvDrs' -as [type])) {
        $code = @"
using System;
using System.Runtime.InteropServices;
public static class WinCS2LabNvDrs {
    [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr QueryInterface(uint id);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int Init_t();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int Create_t(out IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int Destroy_t(IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int Load_t(IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int Save_t(IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int FindApp_t(IntPtr s, [MarshalAs(UnmanagedType.LPWStr)] string app, out IntPtr p, ref APP_V1 a);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int FindProf_t(IntPtr s, [MarshalAs(UnmanagedType.LPWStr)] string name, out IntPtr p);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SetSet_t(IntPtr s, IntPtr p, ref SET st);
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct APP_V1 { public uint v, pre; [MarshalAs(UnmanagedType.ByValTStr, SizeConst=2048)] public string a, u, l; }
    [StructLayout(LayoutKind.Explicit, Size = 4100)]
    public struct U { [FieldOffset(0)] public uint dw; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct SET { public uint v; [MarshalAs(UnmanagedType.ByValTStr, SizeConst=2048)] public string n; public uint id, t, loc, curPre, preVal; public U pre, cur; }
    private static T G<T>(uint id) where T : class {
        IntPtr ptr = QueryInterface(id);
        if (ptr == IntPtr.Zero) throw new Exception("NVAPI missing 0x" + id.ToString("X"));
        return Marshal.GetDelegateForFunctionPointer(ptr, typeof(T)) as T;
    }
    public static string ApplyCs2() {
        var init = G<Init_t>(0x0150E828); if (init() != 0) return "NVAPI init failed";
        IntPtr s; if (G<Create_t>(0x0694D52E)(out s) != 0) return "DRS CreateSession failed";
        try {
            if (G<Load_t>(0x375DBD6B)(s) != 0) return "DRS LoadSettings failed";
            uint av = (uint)((1<<16)|Marshal.SizeOf(typeof(APP_V1)));
            uint sv = (uint)((1<<16)|Marshal.SizeOf(typeof(SET)));
            IntPtr p = IntPtr.Zero;
            var a = new APP_V1 { v = av };
            if (G<FindApp_t>(0xEEE566B2)(s, "cs2.exe", out p, ref a) != 0 || p == IntPtr.Zero) {
                G<FindProf_t>(0x7E4A9A0B)(s, "Counter-Strike 2", out p);
            }
            if (p == IntPtr.Zero) return "CS2 NVIDIA profile not found";
            var setFn = G<SetSet_t>(0x577DD202);
            // MaxFrameRate=0 (uncapped), PowerMgmtMode=1 (Max Perf), VSync=0x08416747 (Force Off),
            // ShaderCacheSize=0xFFFFFFFF (Unlimited), TextureFilteringQuality=20 (High Performance)
            // Deliberately omits LowLatencyMode=Ultra because CS2 uses native in-game NVIDIA Reflex!
            uint[] ids  = { 0x10835002, 0x1057EB71, 0x00A879CF, 0x00AC8497, 0x00CE2691 };
            uint[] vals = { 0,          1,          0x08416747, 0xFFFFFFFF, 0x00000014 };
            for (int i = 0; i < ids.Length; i++) {
                var st = new SET { v = sv, id = ids[i], t = 0 };
                st.cur.dw = vals[i];
                setFn(s, p, ref st);
            }
            int sr = G<Save_t>(0xFCBC7E14)(s);
            return sr == 0 ? "OK" : ("DRS Save failed: " + sr);
        } finally { G<Destroy_t>(0xDAD9CFF8)(s); }
    }
}
"@
        try { Add-Type -TypeDefinition $code -Language CSharp -ErrorAction Stop } catch { return "Skip ($($_.Exception.Message))" }
    }
    try {
        $res = [WinCS2LabNvDrs]::ApplyCs2()
        Write-AppLog "NVIDIA DRS (cs2.exe): $res (MaxPerf, Uncapped FPS, VSync Off, Unlimited Shader Cache, High-Perf Texture; Reflex-safe)" $LogQueue
        return $res
    } catch {
        Write-AppLog "NVIDIA DRS note: $($_.Exception.Message)" $LogQueue
        return "Skipped"
    }
}

#endregion

#region --- Baseline Backup, 1-Click Full Optimize & 1-Click Factory Revert ---

function Initialize-PowerOverlayApi {
    if (-not ('WinCS2LabPowerOverlay' -as [type])) {
        $pCode = @"
using System;
using System.Runtime.InteropServices;
public static class WinCS2LabPowerOverlay {
    [DllImport("powrprof.dll", EntryPoint = "PowerSetActiveOverlayScheme")]
    public static extern uint PowerSetActiveOverlayScheme(ref Guid OverlaySchemeGuid);
    [DllImport("powrprof.dll", EntryPoint = "PowerGetEffectiveOverlayScheme")]
    public static extern uint PowerGetEffectiveOverlayScheme(out Guid EffectiveOverlayGuid);
}
"@
        try { Add-Type -TypeDefinition $pCode -Language CSharp -ErrorAction SilentlyContinue } catch {}
    }
}

function Set-Win11PowerOverlay([string]$OverlayGuid) {
    # Official Windows 11 Power Mode Overlay API (powrprof.dll) + AC-only registry persistence
    # Best Performance = ded574b5-45a0-4f42-8737-46345c09c238 | Balanced = 00000000-0000-0000-0000-000000000000
    Initialize-PowerOverlayApi
    $plat = Get-PlatformPowerProfile
    # Only call live PowerSetActiveOverlayScheme when on AC power so DC battery overlay is never altered on laptops
    if ($plat.OnAcPower) {
        try {
            $g = [Guid]::Parse($OverlayGuid)
            if ('WinCS2LabPowerOverlay' -as [type]) {
                $null = [WinCS2LabPowerOverlay]::PowerSetActiveOverlayScheme([ref]$g)
            }
        } catch {}
    }
    $ovPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes'
    if (Test-Path $ovPath) {
        if ($OverlayGuid -eq '00000000-0000-0000-0000-000000000000') {
            Remove-ItemProperty -Path $ovPath -Name 'ActiveOverlayAcPowerScheme' -ErrorAction SilentlyContinue
        } else {
            Set-ItemProperty -Path $ovPath -Name 'ActiveOverlayAcPowerScheme' -Value $OverlayGuid -Type String -Force -ErrorAction SilentlyContinue
        }
    }
}

function Get-Win11PowerOverlay {
    Initialize-PowerOverlayApi
    if ('WinCS2LabPowerOverlay' -as [type]) {
        try {
            $g = [Guid]::Empty
            if ([WinCS2LabPowerOverlay]::PowerGetEffectiveOverlayScheme([ref]$g) -eq 0) {
                return $g.ToString().ToLower()
            }
        } catch {}
    }
    $val = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes' -Name 'ActiveOverlayAcPowerScheme' -ErrorAction SilentlyContinue).ActiveOverlayAcPowerScheme
    if ($val) { return ([string]$val).ToLower() }
    return '00000000-0000-0000-0000-000000000000'
}

function Save-BaselineOnce([object]$LogQueue = $null) {
    $dataDir = Join-Path $env:USERPROFILE 'WinCS2Lab'
    if (-not (Test-Path $dataDir)) { New-Item -Path $dataDir -ItemType Directory -Force | Out-Null }
    $bakPath = Join-Path $dataDir 'baseline_backup.json'
    if (Test-Path $bakPath) {
        Write-AppLog "Original baseline already preserved at $bakPath" $LogQueue
        return $bakPath
    }

    $cs2 = Get-SteamAndCs2Paths
    $nic = Get-ActiveEthernetAdapter
    $wifiUp = Test-WifiIsActive
    $hasPhysPrinter = Test-HasPhysicalPrinter
    $activePlanLine = (powercfg /getactivescheme 2>$null) -join ''
    $activeGuid = if ($activePlanLine -match '([0-9a-fA-F-]{36})') { $Matches[1] } else { '381b4222-f694-41f0-9685-ff5bb260df2e' }

    # Services (snapshot full superset including conditional Spooler/SysMain/WlanSvc/RmSvc/WFDSConMgrSvc so pre-tool state is always preserved)
    $svcTargets = Get-WinCS2ServiceTargets -WiredOnlyNoWifi $true -HasPhysicalPrinter $false -OsDriveIsSsd $true
    $allSvcs = @{}
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object { $allSvcs[$_.Name] = $_ }
    $svcBak = [ordered]@{}
    foreach ($sn in $svcTargets.Keys) {
        if ($allSvcs.ContainsKey($sn)) {
            $s = $allSvcs[$sn]
            $svcBak[$sn] = @{ StartMode = $s.StartMode; State = $s.State; DelayedAutoStart = [bool]$s.DelayedAutoStart }
        }
    }
    # Per-user service template snapshot (CDPUserSvc) + MMAgent snapshot + GoogleUpdater Run/Tasks snapshot
    $cdpTplStart = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\CDPUserSvc' -Name 'Start' -ErrorAction SilentlyContinue).Start
    $userSvcTplBak = [ordered]@{
        CDPUserSvc = $cdpTplStart
    }
    $mmaCur = $null
    try { $mmaCur = Get-MMAgent -ErrorAction SilentlyContinue } catch {}
    $mmAgentBak = if ($mmaCur) {
        [ordered]@{
            MemoryCompression    = [bool]$mmaCur.MemoryCompression
            PageCombining        = [bool]$mmaCur.PageCombining
            ApplicationPreLaunch = [bool]$mmaCur.ApplicationPreLaunch
        }
    } else { $null }
    $googleRunBak = [ordered]@{}
    $runCurProps = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue
    if ($runCurProps) {
        $runCurProps.PSObject.Properties | Where-Object { $_.Name -like 'GoogleUpdaterTaskUser*' } | ForEach-Object {
            $googleRunBak[$_.Name] = [string]$_.Value
        }
    }
    $googleTasksBak = @()
    foreach ($gt in @(Get-ScheduledTask -TaskPath '\GoogleUser\GoogleUpdater\' -ErrorAction SilentlyContinue)) {
        $googleTasksBak += @{ Path = $gt.TaskPath; Name = $gt.TaskName; State = $gt.State.ToString() }
    }

    # Tasks (single batched Task Scheduler call)
    $allTasks = @{}
    Get-ScheduledTask -ErrorAction SilentlyContinue | ForEach-Object { $allTasks[($_.TaskPath + $_.TaskName)] = $_.State.ToString() }
    $taskBak = @()
    foreach ($t in (Get-WinCS2TaskTargets)) {
        $tk = $t.Path + $t.Name
        if ($allTasks.ContainsKey($tk)) {
            $taskBak += @{ Path = $t.Path; Name = $t.Name; State = $allTasks[$tk] }
        }
    }

    # USB Power
    $usbBak = @()
    Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceName -match 'USB\\ROOT_HUB|HID\\VID_|USB\\VID_' } | ForEach-Object {
            $usbBak += @{ InstanceName = $_.InstanceName; Enable = [bool]$_.Enable }
        }

    # PCIe MSI Devices (GPU, USB xHCI Host Controllers, NIC, NVMe & HD Audio where MessageSignaledInterruptProperties already exists)
    $msiBak = @()
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Enum\PCI' -ErrorAction SilentlyContinue | ForEach-Object {
        foreach ($inst in (Get-ChildItem $_.PSPath -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty $inst.PSPath -ErrorAction SilentlyContinue
            $cg = [string]$p.ClassGUID; $sv = [string]$p.Service; $dd = [string]$p.DeviceDesc
            $isTarget = (
                $cg -ieq '{4d36e968-e325-11ce-bfc1-08002be10318}' -or
                $cg -ieq '{4d36e972-e325-11ce-bfc1-08002be10318}' -or
                $sv -match '^(nvlddmkm|amdkmdag|amdwddmg|igfx|igdkmdn64|xe|USBXHCI|HDAudBus|stornvme)$' -or
                $dd -match 'xHCI|High Definition Audio'
            )
            if ($isTarget) {
                $mp = Join-Path $inst.PSPath 'Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
                if (Test-Path $mp) {
                    $cur = (Get-ItemProperty $mp -Name 'MSISupported' -ErrorAction SilentlyContinue).MSISupported
                    $msiBak += @{ RegistryPath = $mp; MSISupported = $cur }
                }
            }
        }
    }

    # Power Plan AC Subsettings Snapshot (snapshots BOTH active scheme AND Balanced scheme for exact Factory Revert!)
    $balGuid = '381b4222-f694-41f0-9685-ff5bb260df2e'
    $readPwrScheme = {
        param([string]$sg)
        return [ordered]@{
            SchemeGuid         = $sg
            DiskIdleAc         = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting '6738e2c4-e8a5-4a42-b16a-e040e769756e'
            NvmePrimaryAc      = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting 'd639518a-e56d-4345-8af2-b9f32fb26109'
            NvmeSecondAc       = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting 'd3d55efd-c1ff-424e-9dc3-441be7833010'
            AhciLpmAc          = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting '0b2d69d7-a2a1-449c-9680-f91c70521c60'
            WakeTimersAc       = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '238c9fa8-0aad-41ed-83f4-97be242c8f20' -Setting 'bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d'
            PcieAspmAc         = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup 'SUB_PCIEXPRESS'                       -Setting 'ASPM'
            UsbSuspendAc       = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '2a737441-1930-4402-8d77-b2bebba308a3' -Setting '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'
            HeteroPolicyAc     = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '54533251-82be-4824-96c1-47b60b740d00' -Setting '7f2f5cfa-f10c-4823-b5e1-e93ae85f46b5'
            SchedPolicyAc      = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '54533251-82be-4824-96c1-47b60b740d00' -Setting '93b8b6dc-0698-4d1c-9ee4-0644e900c85d'
            ShortSchedPolicyAc = Get-PowerCfgAcIndex -SchemeGuid $sg -SubGroup '54533251-82be-4824-96c1-47b60b740d00' -Setting 'bae08b81-2d5e-4688-ad6a-13243356654b'
        }
    }
    $pwrAcBak = & $readPwrScheme $activeGuid
    $balAcBak = if ($activeGuid -ine $balGuid) { & $readPwrScheme $balGuid } else { $null }

    # User & Kernel Registry
    $gb     = Get-ItemProperty 'HKCU:\Software\Microsoft\GameBar' -ErrorAction SilentlyContinue
    $dvr    = Get-ItemProperty 'HKCU:\System\GameConfigStore' -ErrorAction SilentlyContinue
    $dx     = Get-ItemProperty 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' -ErrorAction SilentlyContinue
    $dsk    = Get-ItemProperty 'HKCU:\Control Panel\Desktop' -ErrorAction SilentlyContinue
    $mouse  = Get-ItemProperty 'HKCU:\Control Panel\Mouse' -ErrorAction SilentlyContinue
    $kbd    = Get-ItemProperty 'HKCU:\Control Panel\Keyboard' -ErrorAction SilentlyContinue
    $sticky = Get-ItemProperty 'HKCU:\Control Panel\Accessibility\StickyKeys' -ErrorAction SilentlyContinue
    $toggle = Get-ItemProperty 'HKCU:\Control Panel\Accessibility\ToggleKeys' -ErrorAction SilentlyContinue
    $kresp  = Get-ItemProperty 'HKCU:\Control Panel\Accessibility\Keyboard Response' -ErrorAction SilentlyContinue
    $cdm    = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -ErrorAction SilentlyContinue
    $pers   = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction SilentlyContinue
    $expPol = Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' -ErrorAction SilentlyContinue
    $copPol = Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -ErrorAction SilentlyContinue
    $dshPol = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -ErrorAction SilentlyContinue
    $commRg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Communications' -ErrorAction SilentlyContinue
    $fsReg  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -ErrorAction SilentlyContinue
    $dmReg  = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata' -ErrorAction SilentlyContinue
    $blReg  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker' -ErrorAction SilentlyContinue
    $dwm    = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' -Name 'OverlayTestMode' -ErrorAction SilentlyContinue
    $gfxReg = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -ErrorAction SilentlyContinue
    $mmReg  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -ErrorAction SilentlyContinue
    $pfReg  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' -ErrorAction SilentlyContinue
    $hibReg = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name 'HibernateEnabled' -ErrorAction SilentlyContinue
    $krReg  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -ErrorAction SilentlyContinue
    $ptReg  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -ErrorAction SilentlyContinue
    $mmcss  = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -ErrorAction SilentlyContinue
    $mmGame = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -ErrorAction SilentlyContinue
    $doReg  = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -ErrorAction SilentlyContinue
    $afd    = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' -ErrorAction SilentlyContinue
    $cs2Pri = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\cs2.exe\PerfOptions' -Name 'CpuPriorityClass' -ErrorAction SilentlyContinue
    $cs2LayersBak = $null
    if ($cs2.Cs2Exe) {
        $lpProp = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers' -ErrorAction SilentlyContinue).PSObject.Properties |
            Where-Object { $_.Name -ieq $cs2.Cs2Exe } | Select-Object -First 1
        if ($lpProp) { $cs2LayersBak = [string]$lpProp.Value }
    }

    # NIC & TCP/UDP
    $nicAdv = @{}
    $nicBindings = @{}
    $nicName = $null; $nicGuid = $null; $nicPnpId = $null; $pacerEn = $true; $dnsV4 = @(); $dnsV6 = @()
    $tcpAck = $null; $tcpNd = $null; $nbOpt = $null; $nicPnp = $null; $nicPll = $null; $nicClsPath = $null
    $nicMsiSupported = $null; $nicDevPriority = $null
    if ($nic) {
        $nicName = $nic.Name
        $nicGuid = $nic.InterfaceGuid
        $nicPnpId = $nic.PnPDeviceID
        if ($nicPnpId) {
            $nicMsiKey = "HKLM:\SYSTEM\CurrentControlSet\Enum\$nicPnpId\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
            $nicAffKey = "HKLM:\SYSTEM\CurrentControlSet\Enum\$nicPnpId\Device Parameters\Interrupt Management\Affinity Policy"
            if (Test-Path $nicMsiKey) { $nicMsiSupported = (Get-ItemProperty $nicMsiKey -Name 'MSISupported' -ErrorAction SilentlyContinue).MSISupported }
            if (Test-Path $nicAffKey) { $nicDevPriority  = (Get-ItemProperty $nicAffKey -Name 'DevicePriority' -ErrorAction SilentlyContinue).DevicePriority }
        }
        Get-NetAdapterAdvancedProperty -Name $nicName -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.RegistryKeyword) { $nicAdv[$_.RegistryKeyword] = ($_.RegistryValue -join ',') }
        }
        foreach ($cid in @('ms_pacer','ms_lldp','ms_lltdio','ms_rspndr')) {
            $b = Get-NetAdapterBinding -Name $nicName -ComponentID $cid -ErrorAction SilentlyContinue
            if ($b) { $nicBindings[$cid] = [bool]$b.Enabled }
        }
        if ($nicBindings.ContainsKey('ms_pacer')) { $pacerEn = $nicBindings['ms_pacer'] }
        # Only save static (non-DHCP) DNS servers so revert knows whether to restore static DNS or DHCP
        $ipIfaceV4 = Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$nicGuid" -ErrorAction SilentlyContinue
        $ipIfaceV6 = Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters\Interfaces\$nicGuid" -ErrorAction SilentlyContinue
        if ($ipIfaceV4 -and $ipIfaceV4.NameServer) { $dnsV4 = @($ipIfaceV4.NameServer -split '[,\s]+' | Where-Object { $_ }) }
        if ($ipIfaceV6 -and $ipIfaceV6.NameServer) { $dnsV6 = @($ipIfaceV6.NameServer -split '[,\s]+' | Where-Object { $_ }) }
        if ($ipIfaceV4) { $tcpAck = $ipIfaceV4.TcpAckFrequency; $tcpNd = $ipIfaceV4.TCPNoDelay }
        $nbReg = Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces\Tcpip_$nicGuid" -ErrorAction SilentlyContinue
        if ($nbReg) { $nbOpt = $nbReg.NetbiosOptions }
        Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue | ForEach-Object {
            $gp = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
            if ($gp.NetCfgInstanceId -ieq $nicGuid) {
                $nicClsPath = $_.PSPath
                $nicPnp = $gp.PnPCapabilities
                $nicPll = $gp.PowerDownPll
            }
        }
    }
    $inet  = Get-NetTCPSetting -SettingName 'Internet' -ErrorAction SilentlyContinue
    $inetC = Get-NetTCPSetting -SettingName 'InternetCustom' -ErrorAction SilentlyContinue
    $offGl = Get-NetOffloadGlobalSetting -ErrorAction SilentlyContinue
    $tcpGl = (netsh int tcp show global 2>$null) -join "`n"
    $udpGl = (netsh int udp show global 2>$null) -join "`n"
    $pacingMatch = [regex]::Match($tcpGl, 'Pacing\s+Profile\s*:\s*(\S+)')
    $rssMatch    = [regex]::Match($tcpGl, 'Receive-Side\s+Scaling\s+State\s*:\s*(\S+)')
    $rscMatch    = [regex]::Match($tcpGl, 'Receive\s+Segment\s+Coalescing\s+State\s*:\s*(\S+)')
    $uroMatch    = [regex]::Match($udpGl, 'Receive\s+Offload\s+State\s*:\s*(\S+)')
    $usoMatch    = [regex]::Match($udpGl, 'Send\s+Offload\s+State\s*:\s*(\S+)')

    # Policy Snapshot (Telemetry, AI/Recall, Search, GameDVR, Edge Background Boost & Privacy)
    $polBak = @()
    foreach ($pt in (Get-WinCS2PolicyTargets)) {
        $curVal = $null
        if (Test-Path $pt.Path) {
            $rp = Get-ItemProperty -Path $pt.Path -Name $pt.Name -ErrorAction SilentlyContinue
            if ($rp) { $curVal = $rp.($pt.Name) }
        }
        $polBak += @{ Path = $pt.Path; Name = $pt.Name; Value = $curVal }
    }

    $steamReg = Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
    $steamBak = if ($steamReg) {
        @{
            GPUAccelWebViewsV3    = $steamReg.GPUAccelWebViewsV3
            H264HWAccel           = $steamReg.H264HWAccel
            SmoothScrollWebViews  = $steamReg.SmoothScrollWebViews
            OverlayScaleInterface = $steamReg.OverlayScaleInterface
        }
    } else { $null }

    # Snapshot Steam Auto-Start, steam:// URL Protocol & Steam.lnk Shortcuts (for 100% exact Factory Revert of No-Core-0 default)
    $steamRunVal = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Steam' -ErrorAction SilentlyContinue).Steam
    $steamProtoHklm = if (Test-Path 'HKLM:\SOFTWARE\Classes\steam\shell\open\command') { (Get-ItemProperty 'HKLM:\SOFTWARE\Classes\steam\shell\open\command' -ErrorAction SilentlyContinue).'(default)' } else { $null }
    $steamProtoHkcu = if (Test-Path 'HKCU:\Software\Classes\steam\shell\open\command') { (Get-ItemProperty 'HKCU:\Software\Classes\steam\shell\open\command' -ErrorAction SilentlyContinue).'(default)' } else { $null }
    $steamLnksBak = @()
    $wshBak = New-Object -ComObject WScript.Shell
    foreach ($lp in (Get-SteamShortcutPaths)) {
        try {
            $sc = $wshBak.CreateShortcut($lp)
            $steamLnksBak += @{
                Path             = $lp
                TargetPath       = $sc.TargetPath
                Arguments        = $sc.Arguments
                WorkingDirectory = $sc.WorkingDirectory
                IconLocation     = $sc.IconLocation
                WindowStyle      = $sc.WindowStyle
            }
        } catch {}
    }

    # Backup original cs2_video.txt & localconfig.vdf files before any CS2 config edit
    $cs2CfgBakList = @()
    if ($cs2.SteamDir) {
        $udDir = Join-Path $cs2.SteamDir 'userdata'
        $cfgBakRoot = Join-Path $dataDir 'cs2_config_backup'
        if (Test-Path $udDir) {
            if (-not (Test-Path $cfgBakRoot)) { New-Item -Path $cfgBakRoot -ItemType Directory -Force | Out-Null }
            foreach ($vf in @(Get-ChildItem -Path $udDir -Filter 'cs2_video.txt' -Recurse -Depth 4 -ErrorAction SilentlyContinue)) {
                $sid = if ($vf.FullName -match '\\userdata\\(\d+)\\730\\') { $Matches[1] } else { 'default' }
                $sDir = Join-Path $cfgBakRoot $sid
                if (-not (Test-Path $sDir)) { New-Item -Path $sDir -ItemType Directory -Force | Out-Null }
                $vfDst = Join-Path $sDir 'cs2_video.txt'
                if (-not (Test-Path $vfDst)) { Copy-Item -Path $vf.FullName -Destination $vfDst -Force -ErrorAction SilentlyContinue }
                $cs2CfgBakList += @{ OrigPath = $vf.FullName; BackupPath = $vfDst }
                $lcSrc = Join-Path (Join-Path $udDir $sid) 'config\localconfig.vdf'
                if (Test-Path $lcSrc) {
                    $lcDst = Join-Path $sDir 'localconfig.vdf'
                    if (-not (Test-Path $lcDst)) { Copy-Item -Path $lcSrc -Destination $lcDst -Force -ErrorAction SilentlyContinue }
                    $cs2CfgBakList += @{ OrigPath = $lcSrc; BackupPath = $lcDst }
                }
            }
        }
    }

    $backup = [ordered]@{
        SavedAt                   = (Get-Date).ToString('o')
        PreviousPowerPlanGuid     = $activeGuid
        PreviousPowerOverlayGuid  = (Get-Win11PowerOverlay)
        PowerAcSettings           = $pwrAcBak
        BalancedAcSettings        = $balAcBak
        Services                  = $svcBak
        UserServiceTemplates      = $userSvcTplBak
        MmAgent                   = $mmAgentBak
        GoogleUpdaterRun          = $googleRunBak
        GoogleUpdaterTasks        = $googleTasksBak
        ScheduledTasks            = $taskBak
        UsbPower                  = $usbBak
        PciMsiDevices             = $msiBak
        HdAudioMsi                = $msiBak
        PolicySnapshot            = $polBak
        SteamSettings             = $steamBak
        SteamRunValue             = $steamRunVal
        SteamProtoHklm            = $steamProtoHklm
        SteamProtoHkcu            = $steamProtoHkcu
        SteamShortcuts            = $steamLnksBak
        Cs2ConfigFiles            = $cs2CfgBakList
        AddedDefenderPaths        = @()
        AddedDefenderProcesses    = @()
        UserSettings              = @{
            AllowAutoGameMode           = $gb.AllowAutoGameMode
            AutoGameModeEnabled         = $gb.AutoGameModeEnabled
            UseNexusForGameBarEnabled   = $gb.UseNexusForGameBarEnabled
            GameDVR_Enabled             = $dvr.GameDVR_Enabled
            DirectXUserGlobalSettings   = $dx.DirectXUserGlobalSettings
            DisplayRefreshHz            = (Get-DisplayRefreshInfo).CurrentHz
            Cs2Exe                      = $cs2.Cs2Exe
            Cs2GpuPreference            = if ($cs2.Cs2Exe) { $dx.($cs2.Cs2Exe) } else { $null }
            MenuShowDelay               = $dsk.MenuShowDelay
            MouseSpeed                  = $mouse.MouseSpeed
            MouseThreshold1             = $mouse.MouseThreshold1
            MouseThreshold2             = $mouse.MouseThreshold2
            MouseSensitivity            = $mouse.MouseSensitivity
            MouseTrails                 = $mouse.MouseTrails
            KeyboardDelay               = $kbd.KeyboardDelay
            KeyboardSpeed               = $kbd.KeyboardSpeed
            StickyKeysFlags             = $sticky.Flags
            ToggleKeysFlags             = $toggle.Flags
            KeyboardResponseFlags       = $kresp.Flags
            EnableTransparency          = $pers.EnableTransparency
            DisableSearchBoxSuggestions = $expPol.DisableSearchBoxSuggestions
            TurnOffWindowsCopilot       = $copPol.TurnOffWindowsCopilot
            ContentDeliveryAllowed      = $cdm.ContentDeliveryAllowed
            OemPreInstalledAppsEnabled  = $cdm.OemPreInstalledAppsEnabled
            PreInstalledAppsEnabled     = $cdm.PreInstalledAppsEnabled
        }
        KernelAndSystem           = @{
            OverlayTestMode                  = if ($dwm) { $dwm.OverlayTestMode } else { $null }
            HwSchMode                        = if ($gfxReg) { $gfxReg.HwSchMode } else { $null }
            AllowNewsAndInterests            = $dshPol.AllowNewsAndInterests
            ConfigureChatAutoInstall         = $commRg.ConfigureChatAutoInstall
            LongPathsEnabled                 = $fsReg.LongPathsEnabled
            PreventDeviceMetadataFromNetwork = $dmReg.PreventDeviceMetadataFromNetwork
            PreventDeviceEncryption          = $blReg.PreventDeviceEncryption
            DisablePagingExecutive           = $mmReg.DisablePagingExecutive
            EnablePrefetcher                 = $pfReg.EnablePrefetcher
            EnableSuperfetch                 = $pfReg.EnableSuperfetch
            HibernateEnabled                 = if ($hibReg) { $hibReg.HibernateEnabled } else { $null }
            GlobalTimerResolutionRequests    = $krReg.GlobalTimerResolutionRequests
            PowerThrottlingOff               = $ptReg.PowerThrottlingOff
            NetworkThrottlingIndex           = $mmcss.NetworkThrottlingIndex
            SystemResponsiveness             = $mmcss.SystemResponsiveness
            GamesGpuPriority                 = $mmGame.'GPU Priority'
            GamesPriority                    = $mmGame.Priority
            GamesSchedulingCategory          = $mmGame.'Scheduling Category'
            GamesSfioPriority                = $mmGame.'SFIO Priority'
            DODownloadMode                   = $doReg.DODownloadMode
            AfdFastSend                      = $afd.FastSendDatagramThreshold
            AfdFastCopy                      = $afd.FastCopyReceiveThreshold
            Cs2CpuPriorityClass              = if ($cs2Pri) { $cs2Pri.CpuPriorityClass } else { $null }
            Cs2AppCompatLayers               = $cs2LayersBak
        }
        Network                   = @{
            NicName                  = $nicName
            NicGuid                  = $nicGuid
            NicPnpId                 = $nicPnpId
            NicMsiSupported          = $nicMsiSupported
            NicDevicePriority        = $nicDevPriority
            NicClassPath             = $nicClsPath
            PnPCapabilities          = $nicPnp
            PowerDownPll             = $nicPll
            TcpAckFrequency          = $tcpAck
            TCPNoDelay               = $tcpNd
            NetbiosOptions           = $nbOpt
            Bindings                 = $nicBindings
            AdvancedProperties       = $nicAdv
            MsPacerEnabled           = $pacerEn
            DnsIPv4                  = $dnsV4
            DnsIPv6                  = $dnsV6
            InternetCongestion       = if ($inet)  { [string]$inet.CongestionProvider } else { 'CUBIC' }
            InternetCustomCongestion = if ($inetC) { [string]$inetC.CongestionProvider } else { 'CUBIC' }
            AutoTuningLevel          = if ($inet)  { [string]$inet.AutoTuningLevelLocal } else { 'Normal' }
            EcnCapability            = if ($inet)  { [string]$inet.EcnCapability } else { 'Disabled' }
            PacingProfile            = if ($pacingMatch.Success) { $pacingMatch.Groups[1].Value } else { 'off' }
            TcpRss                   = if ($rssMatch.Success)    { $rssMatch.Groups[1].Value } else { 'enabled' }
            TcpRsc                   = if ($rscMatch.Success)    { $rscMatch.Groups[1].Value } else { 'enabled' }
            UdpUro                   = if ($uroMatch.Success)    { $uroMatch.Groups[1].Value } else { 'enabled' }
            UdpUso                   = if ($usoMatch.Success)    { $usoMatch.Groups[1].Value } else { 'enabled' }
            PacketCoalescingFilter   = if ($offGl) { [string]$offGl.PacketCoalescingFilter } else { 'Enabled' }
        }
    }

    # Backup original NVIDIA DRS profile database once (before any cs2.exe DRS edit)
    $drsBakDir = Join-Path $dataDir 'nvidia_drs_backup'
    if (-not (Test-Path $drsBakDir) -and (Test-Path 'C:\ProgramData\NVIDIA Corporation\Drs')) {
        New-Item -Path $drsBakDir -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null
        Copy-Item 'C:\ProgramData\NVIDIA Corporation\Drs\nvdrsdb*.bin' -Destination $drsBakDir -Force -ErrorAction SilentlyContinue
    }

    $backup | ConvertTo-Json -Depth 6 | Set-Content -Path $bakPath -Encoding UTF8
    # Lock as Read-Only so repeated 1-Click Optimize or Factory Revert clicks can NEVER overwrite the user's true pre-tool baseline
    try { [System.IO.File]::SetAttributes($bakPath, [System.IO.FileAttributes]::ReadOnly) } catch {}
    Write-AppLog "[LOCKED] Saved immutable original pre-tool baseline snapshot to $bakPath (never overwritten)." $LogQueue
    return $bakPath
}

function Get-DefaultOptimizeOptions {
    $is8C16T = Test-Is8Core16ThreadOrHigher
    return [ordered]@{
        PowerAndUsb       = $true
        MouseAndKeys      = $true
        DisplayAndGame    = $true
        Cs2VideoOptimal   = $true
        CleanShell        = $true
        SafeDebloat       = $true
        RamKernelMsi      = $true
        ServicesAndTasks  = $true
        NvidiaDrs         = $true
        SmartGpuOc        = $true
        NetworkBbr2       = $true
        CloudflareDns     = $true
        CleanShaderCaches = $true
        Core0Shortcut     = $is8C16T
        LockLink1Gbps     = $true
    }
}

function Invoke-FullCs2OptimizeAction {
    param(
        [hashtable]$Options = $null,
        [object]$LogQueue = $null
    )
    if (-not (Test-IsAdmin)) {
        Write-AppLog "[ADMIN REQUIRED] Reopen PowerShell as Administrator to apply optimizations." $LogQueue
        return "[ADMIN REQUIRED] Run PowerShell as Administrator."
    }

    $opt = Get-DefaultOptimizeOptions
    if ($Options) {
        foreach ($k in @($opt.Keys)) {
            if ($Options.ContainsKey($k)) { $opt[$k] = [bool]$Options[$k] }
        }
    }
    $enabledCount = @($opt.Values | Where-Object { $_ -eq $true }).Count
    if ($enabledCount -eq 0) {
        Write-AppLog "[INFO] No optimization modules selected in Customize." $LogQueue
        return "[INFO] No modules selected. Open Customize to enable options."
    }

    Write-AppLog "=== Starting 1-Click Windows 11 CS2 Optimization ($enabledCount/$($opt.Count) modules selected) ===" $LogQueue

    # 0. System Restore Point & Baseline Backup
    $bakPath = Save-BaselineOnce -LogQueue $LogQueue
    try {
        Enable-ComputerRestore -Drive 'C:\' -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'Before WinCS2Lab Optimization' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        Write-AppLog "[OK] Created Windows System Restore Point." $LogQueue
    } catch {
        Write-AppLog "[NOTE] System Restore Point skipped (Windows limits to 1 per 24h or disabled)." $LogQueue
    }

    $snap = Get-SystemAuditSnapshot
    $cs2  = $snap.Cs2

    # If modifying Steam/CS2 configs or Steam No-Core-0 default, close Steam cleanly first (ONLY if CS2 is NOT running!)
    $wasSteamRunning = [bool](Get-Process -Name 'steam' -ErrorAction SilentlyContinue)
    $cs2IsRunning    = [bool](Get-Process -Name 'cs2'   -ErrorAction SilentlyContinue)
    if (($opt.Cs2VideoOptimal -or $opt.Core0Shortcut -or $opt.CleanShell) -and $wasSteamRunning -and -not $cs2IsRunning) {
        Write-AppLog "Closing Steam cleanly before updating Steam/CS2 configs (will relaunch with Core 0 disabled)..." $LogQueue
        Get-Process -Name 'steam','steamwebhelper' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 1200
    }

    # 1. CPU-Intelligent Power Plan + NVMe/Disk/PCIe/USB Idle Fixes
    if ($opt.PowerAndUsb) {
        Write-AppLog "--- [1/6] Power Plan, NVMe, PCIe ASPM & USB Idle Latency ---" $LogQueue
        $planGuid = '381b4222-f694-41f0-9685-ff5bb260df2e'
        if ($snap.IsAmd -or $snap.IsHybridIntel) {
            powercfg /setactive $planGuid 2>$null | Out-Null
            Write-AppLog "[OK] Activated native Balanced plan (optimal for AMD PPM / Intel Thread Director)." $LogQueue
        } else {
            $activeL = (powercfg /getactivescheme 2>$null) -join ''
            if ($activeL -match '([0-9a-fA-F-]{36})') { $planGuid = $Matches[1] }
            Write-AppLog "[OK] Keeping active power plan ($planGuid) and applying idle-latency fixes." $LogQueue
        }
        powercfg /setacvalueindex $planGuid 0012ee47-9041-4b5d-9b77-535fba8b1442 6738e2c4-e8a5-4a42-b16a-e040e769756e 0 2>$null
        powercfg /setacvalueindex $planGuid 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 0 2>$null
        powercfg /setacvalueindex $planGuid 0012ee47-9041-4b5d-9b77-535fba8b1442 d3d55efd-c1ff-424e-9dc3-441be7833010 0 2>$null
        powercfg /setacvalueindex $planGuid 0012ee47-9041-4b5d-9b77-535fba8b1442 0b2d69d7-a2a1-449c-9680-f91c70521c60 0 2>$null
        powercfg /setacvalueindex $planGuid 238c9fa8-0aad-41ed-83f4-97be242c8f20 bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 0 2>$null
        powercfg /setacvalueindex $planGuid SUB_PCIEXPRESS ASPM 0 2>$null
        powercfg /setacvalueindex $planGuid 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>$null
        if ($snap.IsHybridIntel) {
            # Intel Thread Director optimal gaming scheduling on 12th/13th/14th Gen & Core Ultra Arrow Lake hybrid CPUs
            powercfg /setacvalueindex $planGuid 54533251-82be-4824-96c1-47b60b740d00 7f2f5cfa-f10c-4823-b5e1-e93ae85f46b5 4 2>$null
            powercfg /setacvalueindex $planGuid 54533251-82be-4824-96c1-47b60b740d00 93b8b6dc-0698-4d1c-9ee4-0644e900c85d 2 2>$null
            powercfg /setacvalueindex $planGuid 54533251-82be-4824-96c1-47b60b740d00 bae08b81-2d5e-4688-ad6a-13243356654b 2 2>$null
            Write-AppLog "[OK] Intel Thread Director tuned (HeteroPolicy=4, SchedPolicy=2, ShortSchedPolicy=2)." $LogQueue
        }
        powercfg /setactive $planGuid 2>$null
        # Set Windows 11 Power Mode Overlay to Best Performance (works seamlessly with Native Balanced)
        Set-Win11PowerOverlay 'ded574b5-45a0-4f42-8737-46345c09c238'

        $usbOffCount = 0
        $usbApplyRx = if ($snap.IsLaptop) { 'HID\\VID_' } else { 'USB\\ROOT_HUB|HID\\VID_|USB\\VID_' }
        Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue |
            Where-Object { $_.InstanceName -match $usbApplyRx -and $_.Enable -eq $true } | ForEach-Object {
                try { Set-CimInstance -InputObject $_ -Property @{ Enable = $false } -ErrorAction Stop; $usbOffCount++ } catch {}
            }
        Write-AppLog "[OK] Best Performance Power Overlay active, Disk/NVMe/AHCI/Wake/PCIe-ASPM/USB-Suspend=0 & USB power saving off ($usbOffCount devices$(if ($snap.IsLaptop) { '; Laptop S0ix Root Hubs protected' } else { '' }))." $LogQueue
    } else {
        Write-AppLog "--- [1/6] Power Plan, NVMe & USB Idle (skipped by Customize) ---" $LogQueue
    }

    # 2. Display MPO, DirectX Flip-Model, Mouse/Keys, Clean Shell & Safe Debloat
    Write-AppLog "--- [2/6] Display MPO, Input, Clean Shell & Debloat ---" $LogQueue
    if ($opt.DisplayAndGame) {
        $dwmPath = 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm'
        if (Get-ItemProperty -Path $dwmPath -Name 'OverlayTestMode' -ErrorAction SilentlyContinue) {
            Remove-ItemProperty -Path $dwmPath -Name 'OverlayTestMode' -Force -ErrorAction SilentlyContinue
        }
        if ($cs2.Cs2Exe) {
            # High DPI Scaling Override (Application) + Program DPI (I signed in to Windows) - eliminates stretched-res/125% scaling mouse offset
            # Deliberately removes DISABLEDXMAXIMIZEDWINDOWEDMODE so Windows 11 MPO & Flip-Model stay 100% intact
            $layersPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
            if (-not (Test-Path $layersPath)) { New-Item -Path $layersPath -Force -ErrorAction SilentlyContinue | Out-Null }
            $curFlags = (Get-ItemProperty -Path $layersPath -ErrorAction SilentlyContinue).PSObject.Properties |
                Where-Object { $_.Name -ieq $cs2.Cs2Exe } | Select-Object -First 1
            $keyName = if ($curFlags) { $curFlags.Name } else { $cs2.Cs2Exe }
            $tokens = @()
            if ($curFlags -and $curFlags.Value) {
                $tokens = @(($curFlags.Value -split '\s+') | Where-Object { $_ -and $_ -ne '~' -and $_ -ine 'DISABLEDXMAXIMIZEDWINDOWEDMODE' })
            }
            foreach ($reqTok in @('PERPROCESSSYSTEMDPIFORCEOFF', 'HIGHDPIAWARE')) {
                if ($tokens -notcontains $reqTok) { $tokens += $reqTok }
            }
            $finalFlags = '~ ' + ($tokens -join ' ')
            Set-ItemProperty -Path $layersPath -Name $keyName -Value $finalFlags -Type String -Force -ErrorAction SilentlyContinue
        }
        if (-not (Test-Path 'HKCU:\Software\Microsoft\GameBar')) { New-Item -Path 'HKCU:\Software\Microsoft\GameBar' -Force | Out-Null }
        Set-ItemProperty -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 1 -Type DWord -Force
        Set-ItemProperty -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1 -Type DWord -Force
        Set-ItemProperty -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'UseNexusForGameBarEnabled' -Value 0 -Type DWord -Force
        if (-not (Test-Path 'HKCU:\System\GameConfigStore')) { New-Item -Path 'HKCU:\System\GameConfigStore' -Force | Out-Null }
        Set-ItemProperty -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0 -Type DWord -Force

        # Ensure Hardware-Accelerated GPU Scheduling (HAGS) is enabled on Windows 11 (WDDM 3.x / Reflex path)
        $gfxPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
        if (Test-Path $gfxPath) {
            Set-ItemProperty -Path $gfxPath -Name 'HwSchMode' -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
        }

        # Preserve any existing DirectXUserGlobalSettings tokens (e.g., AutoHDREnable) while enabling Flip-Model + VRR Optimization
        $dxPath = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
        if (-not (Test-Path $dxPath)) { New-Item -Path $dxPath -Force | Out-Null }
        $curDxStr = [string]((Get-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -ErrorAction SilentlyContinue).DirectXUserGlobalSettings)
        $dxMap = [ordered]@{}
        foreach ($tok in ($curDxStr -split ';')) {
            if ($tok -match '^([^=]+)=(.*)$') { $dxMap[$Matches[1].Trim()] = $Matches[2].Trim() }
        }
        $dxMap['SwapEffectUpgradeEnable'] = '1'
        $dxMap['VRROptimizeEnable']       = '1'
        $mergedDx = (($dxMap.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ';') + ';'
        Set-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -Value $mergedDx -Type String -Force
        if ($cs2.Cs2Exe) {
            Set-ItemProperty -Path $dxPath -Name $cs2.Cs2Exe -Value 'GpuPreference=2;' -Type String -Force
        }
        # Auto-adapt primary monitor to its EXACT maximum supported refresh rate (e.g. 144Hz, 240Hz, 360Hz, 500Hz+)
        $dispNow = Get-DisplayRefreshInfo
        $hzMsg = ''
        if ($dispNow.MaxHz -gt 0 -and -not $dispNow.AtMax) {
            $appliedHz = Set-DisplayRefreshRate -UseMax
            if ($appliedHz -gt 0) {
                $hzMsg = ", Monitor unlocked $($dispNow.CurrentHz)Hz -> ${appliedHz}Hz (Max)"
            }
        } elseif ($dispNow.MaxHz -gt 0) {
            $hzMsg = ", Monitor already at Max $($dispNow.CurrentHz)Hz"
        }
        Write-AppLog "[OK] MPO ON, HAGS ON, Flip-Model + VRR merged cleanly, Game Mode ON / DVR OFF, CS2 High-Perf GPU set$hzMsg." $LogQueue
    } else {
        Write-AppLog "[SKIP] Display MPO, HAGS, Flip-Model & Game Mode (unchecked)." $LogQueue
    }

    if ($opt.MouseAndKeys) {
        if (Test-Path 'HKCU:\Control Panel\Mouse') {
            Set-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseSpeed'       -Value '0'  -Type String -Force
            Set-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseThreshold1'  -Value '0'  -Type String -Force
            Set-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseThreshold2'  -Value '0'  -Type String -Force
            Set-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseSensitivity' -Value '10' -Type String -Force
            Set-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseTrails'      -Value '0'  -Type String -Force
        }
        # Apply Pointer Precision OFF & 6/11 (10) 1:1 mouse speed immediately via Win32 SystemParametersInfo (no reboot needed)
        if (-not ('WinCS2LabMouseApi' -as [type])) {
            try {
                Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class WinCS2LabMouseApi {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, int[] pvParam, uint fWinIni);
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
}
"@ -Language CSharp -ErrorAction SilentlyContinue
            } catch {}
        }
        if ('WinCS2LabMouseApi' -as [type]) {
            try {
                $null = [WinCS2LabMouseApi]::SystemParametersInfo(4, 0, [int[]]@(0, 0, 0), 3)
                $null = [WinCS2LabMouseApi]::SystemParametersInfo(113, 0, [IntPtr]10, 3)
            } catch {}
        }
        if (Test-Path 'HKCU:\Control Panel\Keyboard') {
            Set-ItemProperty -Path 'HKCU:\Control Panel\Keyboard' -Name 'KeyboardDelay' -Value '0'  -Type String -Force
            Set-ItemProperty -Path 'HKCU:\Control Panel\Keyboard' -Name 'KeyboardSpeed' -Value '31' -Type String -Force
        }
        if (Test-Path 'HKCU:\Control Panel\Accessibility\StickyKeys') {
            Set-ItemProperty -Path 'HKCU:\Control Panel\Accessibility\StickyKeys' -Name 'Flags' -Value '10' -Type String -Force
        }
        if (Test-Path 'HKCU:\Control Panel\Accessibility\ToggleKeys') {
            Set-ItemProperty -Path 'HKCU:\Control Panel\Accessibility\ToggleKeys' -Name 'Flags' -Value '58' -Type String -Force
        }
        if (Test-Path 'HKCU:\Control Panel\Accessibility\Keyboard Response') {
            Set-ItemProperty -Path 'HKCU:\Control Panel\Accessibility\Keyboard Response' -Name 'Flags' -Value '122' -Type String -Force
        }
        Write-AppLog "[OK] Mouse Pointer Acceleration OFF, 6/11 (1:1) speed live-applied, crisp Keyboard repeat (0/31) & StickyKeys popups OFF (MouseDataQueueSize untouched for 4K/8KHz mice)." $LogQueue
    } else {
        Write-AppLog "[SKIP] Mouse Raw Precision & StickyKeys (unchecked)." $LogQueue
    }

    if ($opt.CleanShell) {
        Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'MenuShowDelay' -Value '0' -Type String -Force
        $dshPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'
        if (-not (Test-Path $dshPath)) { New-Item -Path $dshPath -Force | Out-Null }
        Set-ItemProperty -Path $dshPath -Name 'AllowNewsAndInterests' -Value 0 -Type DWord -Force
        $expPolPath = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'
        if (-not (Test-Path $expPolPath)) { New-Item -Path $expPolPath -Force | Out-Null }
        Set-ItemProperty -Path $expPolPath -Name 'DisableSearchBoxSuggestions' -Value 1 -Type DWord -Force
        $copPolPath = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot'
        if (-not (Test-Path $copPolPath)) { New-Item -Path $copPolPath -Force | Out-Null }
        Set-ItemProperty -Path $copPolPath -Name 'TurnOffWindowsCopilot' -Value 1 -Type DWord -Force
        $commPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Communications'
        if (-not (Test-Path $commPath)) { New-Item -Path $commPath -Force | Out-Null }
        Set-ItemProperty -Path $commPath -Name 'ConfigureChatAutoInstall' -Value 0 -Type DWord -Force
        $persPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
        if (Test-Path $persPath) {
            Set-ItemProperty -Path $persPath -Name 'EnableTransparency' -Value 0 -Type DWord -Force
        }
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name 'LongPathsEnabled' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        $dmPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata'
        if (-not (Test-Path $dmPath)) { New-Item -Path $dmPath -Force | Out-Null }
        Set-ItemProperty -Path $dmPath -Name 'PreventDeviceMetadataFromNetwork' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        $blPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker'
        if (-not (Test-Path $blPath)) { New-Item -Path $blPath -Force | Out-Null }
        Set-ItemProperty -Path $blPath -Name 'PreventDeviceEncryption' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        $cdmPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
        if (Test-Path $cdmPath) {
            Set-ItemProperty -Path $cdmPath -Name 'ContentDeliveryAllowed' -Value 0 -Type DWord -Force
            Set-ItemProperty -Path $cdmPath -Name 'OemPreInstalledAppsEnabled' -Value 0 -Type DWord -Force
            Set-ItemProperty -Path $cdmPath -Name 'PreInstalledAppsEnabled' -Value 0 -Type DWord -Force
        }
        $runPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
        (Get-ItemProperty $runPath -ErrorAction SilentlyContinue).PSObject.Properties |
            Where-Object { $_.Name -like 'GoogleUpdaterTaskUser*' } | ForEach-Object {
                Remove-ItemProperty -Path $runPath -Name $_.Name -ErrorAction SilentlyContinue
            }
        Get-ScheduledTask -TaskPath '\GoogleUser\GoogleUpdater\' -ErrorAction SilentlyContinue | ForEach-Object {
            Disable-ScheduledTask -TaskPath $_.TaskPath -TaskName $_.TaskName -ErrorAction SilentlyContinue | Out-Null
        }
        $polApplied = 0
        foreach ($pt in (Get-WinCS2PolicyTargets)) {
            # On AMD Dual-CCD X3D, keep BackgroundAccessApplications\GlobalUserDisabled untouched so Xbox Game Bar KGL CCD1 parking works 100%
            if ($snap.IsDualCcdX3D -and $pt.Name -eq 'GlobalUserDisabled') { continue }
            if (-not (Test-Path $pt.Path)) { New-Item -Path $pt.Path -Force -ErrorAction SilentlyContinue | Out-Null }
            Set-ItemProperty -Path $pt.Path -Name $pt.Name -Value ([int]$pt.Val) -Type DWord -Force -ErrorAction SilentlyContinue
            $polApplied++
        }
        # Steam Client Low-Overhead Optimization (stops steamwebhelper.exe from stealing GPU/DWM cycles while keeping Shift+Tab & invites intact)
        $steamRegPath = 'HKCU:\Software\Valve\Steam'
        if (Test-Path $steamRegPath) {
            Set-ItemProperty -Path $steamRegPath -Name 'GPUAccelWebViewsV3'    -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $steamRegPath -Name 'H264HWAccel'           -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $steamRegPath -Name 'SmoothScrollWebViews'  -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $steamRegPath -Name 'OverlayScaleInterface' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            Write-AppLog "[OK] Steam Client tuned (GPUAccelWebViewsV3=0, H264HWAccel=0, SmoothScrollWebViews=0 - restart Steam to apply)." $LogQueue
        }
        Write-AppLog "[OK] Clean Shell, Telemetry, AI/Recall, Edge Bg Boost & Steam low-overhead applied ($polApplied policies; Clipboard/Edge Passwords preserved)." $LogQueue
    } else {
        Write-AppLog "[SKIP] Clean Windows 11 Shell (unchecked)." $LogQueue
    }

    if ($opt.SafeDebloat) {
        $safeBloat = @(
            'Microsoft.BingSearch','Microsoft.BingNews','Microsoft.BingWeather','Microsoft.BingFinance','Microsoft.BingSports',
            'Microsoft.Copilot','Microsoft.Windows.Ai.Copilot.Provider','Microsoft.Edge.GameAssist','Microsoft.WindowsFeedbackHub',
            'Microsoft.GetHelp','Microsoft.Getstarted','Clipchamp.Clipchamp','Microsoft.MicrosoftSolitaireCollection',
            'Microsoft.People','Microsoft.MixedReality.Portal','Microsoft.Microsoft3DViewer','Microsoft.WindowsMaps','Microsoft.SkypeApp',
            'Microsoft.549981C3F5F10','Microsoft.MicrosoftOfficeHub','Microsoft.PowerAutomateDesktop',
            'Microsoft.Todos','MicrosoftCorporationII.QuickAssist','Microsoft.DevHome','Microsoft.MicrosoftJournal',
            'Microsoft.Messaging','Microsoft.OneConnect','Microsoft.Print3D','Microsoft.Wallet'
        )
        $removedApps = 0
        foreach ($pkg in $safeBloat) {
            $apx = Get-AppxPackage -Name $pkg -ErrorAction SilentlyContinue
            if ($apx) {
                $apx | Remove-AppxPackage -ErrorAction SilentlyContinue
                $removedApps++
            }
            $prov = Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $pkg }
            if ($prov) {
                $prov | Remove-AppxProvisionedPackage -AllUsers -Online -ErrorAction SilentlyContinue | Out-Null
            }
        }
        $recall = Get-WindowsOptionalFeature -Online -FeatureName 'Recall' -ErrorAction SilentlyContinue
        if ($recall -and $recall.State -notin @('Disabled','DisabledWithPayloadRemoved')) {
            Disable-WindowsOptionalFeature -Online -FeatureName 'Recall' -NoRestart -ErrorAction SilentlyContinue | Out-Null
        }
        Write-AppLog "[OK] Safe debloat cleaned $removedApps non-essential bloat apps & ensured Windows Recall is off." $LogQueue
    } else {
        Write-AppLog "[SKIP] Safe Bloatware & Recall Cleanup (unchecked)." $LogQueue
    }

    # 3. RAM, Kernel, Hibernate, Superfetch, Timer, MMCSS, PCIe MSI & Defender Exclusions
    if ($opt.RamKernelMsi) {
        Write-AppLog "--- [3/6] RAM, Kernel Timer, Hibernate, MMCSS, PCIe MSI & Defender Exclusions ---" $LogQueue
        # Disable Hibernation ONLY on desktops (NEVER on laptops/batteries!)
        if (-not $snap.IsLaptop -and -not $snap.HasBattery) {
            powercfg /h off 2>$null | Out-Null
        } else {
            Write-AppLog "[SAFEGUARD] Laptop/Battery detected - Hibernation (S4) strictly protected." $LogQueue
        }
        # Low/minimal impact, PC-dependent: keeps kernel drivers resident in RAM (>=16GB); modern Win11 already does this mostly automatically
        if ($snap.RamGb -ge 15.5) {
            Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisablePagingExecutive' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        }
        # Low/minimal impact, PC-dependent: disables RAM compression when >=24GB RAM is installed to avoid minor background compression CPU cycles
        if ($snap.RamGb -ge 23.5) {
            try { Disable-MMAgent -MemoryCompression -PageCombining -ApplicationPreLaunch -ErrorAction SilentlyContinue } catch {}
        }
        # Low/minimal impact, PC-dependent: disables legacy disk Prefetch & Superfetch ONLY when OS drive (C:) is SSD/NVMe
        if ($snap.HasSsd) {
            $pfPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters'
            if (Test-Path $pfPath) {
                Set-ItemProperty -Path $pfPath -Name 'EnablePrefetcher' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
                Set-ItemProperty -Path $pfPath -Name 'EnableSuperfetch' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            }
        }
        # Low/minimal impact, PC-dependent: global timer resolution consistency & EcoQoS throttling safeguard (skip PowerThrottlingOff on laptops to protect battery life)
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -Name 'GlobalTimerResolutionRequests' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        if (-not $snap.IsLaptop) {
            $ptPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling'
            if (-not (Test-Path $ptPath)) { New-Item -Path $ptPath -Force | Out-Null }
            Set-ItemProperty -Path $ptPath -Name 'PowerThrottlingOff' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        }
        $doPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'
        if (-not (Test-Path $doPath)) { New-Item -Path $doPath -Force | Out-Null }
        Set-ItemProperty -Path $doPath -Name 'DODownloadMode' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue

        # Low/minimal impact, PC-dependent: MMCSS multimedia network throttling safeguard & legacy Games task priority
        $mmcssPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
        Set-ItemProperty -Path $mmcssPath -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Type DWord -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $mmcssPath -Name 'SystemResponsiveness'   -Value 10 -Type DWord -Force -ErrorAction SilentlyContinue
        $gamesKey = "$mmcssPath\Tasks\Games"
        if (Test-Path $gamesKey) {
            Set-ItemProperty -Path $gamesKey -Name 'GPU Priority'        -Value 8      -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gamesKey -Name 'Priority'            -Value 6      -Type DWord  -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gamesKey -Name 'Scheduling Category' -Value 'High' -Type String -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $gamesKey -Name 'SFIO Priority'       -Value 'High' -Type String -Force -ErrorAction SilentlyContinue
        }

        # Hardware-safe PCIe MSI Mode across GPU, USB xHCI Host Controllers, NIC, NVMe & HD Audio
        # ONLY touches devices whose driver already exposes MessageSignaledInterruptProperties (never forces MSI on legacy hardware)
        $msiUpdated = 0
        Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Enum\PCI' -ErrorAction SilentlyContinue | ForEach-Object {
            foreach ($inst in (Get-ChildItem $_.PSPath -ErrorAction SilentlyContinue)) {
                $p = Get-ItemProperty $inst.PSPath -ErrorAction SilentlyContinue
                $cg = [string]$p.ClassGUID; $sv = [string]$p.Service; $dd = [string]$p.DeviceDesc
                $isTarget = (
                    $cg -ieq '{4d36e968-e325-11ce-bfc1-08002be10318}' -or
                    $cg -ieq '{4d36e972-e325-11ce-bfc1-08002be10318}' -or
                    $sv -match '^(nvlddmkm|amdkmdag|amdwddmg|igfx|igdkmdn64|xe|USBXHCI|HDAudBus|stornvme)$' -or
                    $dd -match 'xHCI|High Definition Audio'
                )
                if ($isTarget) {
                    $mp = Join-Path $inst.PSPath 'Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
                    if (Test-Path $mp) {
                        if ((Get-ItemProperty $mp -Name 'MSISupported' -ErrorAction SilentlyContinue).MSISupported -ne 1) {
                            try { Set-ItemProperty -Path $mp -Name 'MSISupported' -Value 1 -Type DWord -ErrorAction Stop; $msiUpdated++ } catch {}
                        }
                    }
                }
            }
        }

        # Targeted Defender Exclusions (Real-Time Protection remains 100% ON; tracked in separate writable defender_added.json so baseline_backup.json stays immutable ReadOnly)
        $defTrackPath = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'defender_added.json'
        $addedPaths = @()
        $addedProcs = @()
        if (Test-Path $defTrackPath) {
            try {
                $dt = Get-Content -Path $defTrackPath -Raw | ConvertFrom-Json
                if ($dt.AddedDefenderPaths)     { $addedPaths += @($dt.AddedDefenderPaths) }
                if ($dt.AddedDefenderProcesses) { $addedProcs += @($dt.AddedDefenderProcesses) }
            } catch {}
        }
        $curPref = Get-MpPreference -ErrorAction SilentlyContinue
        $defPaths = @()
        if ($cs2.Cs2Dir -and (Test-Path $cs2.Cs2Dir)) { $defPaths += $cs2.Cs2Dir }
        if (Test-Path 'C:\Program Files\FACEIT AC')   { $defPaths += 'C:\Program Files\FACEIT AC' }
        foreach ($dp in $defPaths) {
            if ($curPref -and ($curPref.ExclusionPath -notcontains $dp)) {
                try { Add-MpPreference -ExclusionPath $dp -ErrorAction Stop; $addedPaths += $dp } catch {}
            }
        }
        if ($curPref -and ($curPref.ExclusionProcess -notcontains 'cs2.exe')) {
            try { Add-MpPreference -ExclusionProcess 'cs2.exe' -ErrorAction Stop; $addedProcs += 'cs2.exe' } catch {}
        }
        $defRecord = [ordered]@{
            AddedDefenderPaths     = @($addedPaths | Select-Object -Unique)
            AddedDefenderProcesses = @($addedProcs | Select-Object -Unique)
        }
        try { $defRecord | ConvertTo-Json -Depth 4 | Set-Content -Path $defTrackPath -Encoding UTF8 -Force } catch {}
        Write-AppLog "[OK] Hibernate OFF, EnableSuperfetch=0, RAM/Kernel/MMCSS tuned, PCIe MSI Mode (GPU/USB/NIC/Audio) updated ($msiUpdated), CS2 Defender exclusions verified (RTP stays ON)." $LogQueue
    } else {
        Write-AppLog "--- [3/6] RAM, Kernel, MMCSS & Audio MSI (skipped by Customize) ---" $LogQueue
    }

    # 4. Safe Services & CPU-Spike Scheduled Tasks
    if ($opt.ServicesAndTasks) {
        Write-AppLog "--- [4/6] Safe Background Services & CPU-Spike Scheduled Tasks ---" $LogQueue
        $wiredOnlyNoWifi = ([bool]$snap.Nic -and -not $snap.WifiActive)
        if (-not $wiredOnlyNoWifi) {
            Write-AppLog "[SAFEGUARD] Wi-Fi active or no wired Ethernet - WlanSvc, RmSvc & WFDSConMgrSvc strictly protected." $LogQueue
        }
        if ($snap.HasPhysicalPrinter) {
            Write-AppLog "[SAFEGUARD] Physical printer detected - Print Spooler (Spooler) strictly protected." $LogQueue
        } else {
            Write-AppLog "[INFO] No physical printers detected (virtual PDF/XPS only) - Print Spooler (Spooler) safely disabled to save RAM." $LogQueue
        }
        $svcTargets = Get-WinCS2ServiceTargets -WiredOnlyNoWifi $wiredOnlyNoWifi -HasPhysicalPrinter $snap.HasPhysicalPrinter -OsDriveIsSsd $snap.HasSsd
        $svcChanged = 0
        foreach ($sn in $svcTargets.Keys) {
            $mode = $svcTargets[$sn]
            $svc  = Get-Service -Name $sn -ErrorAction SilentlyContinue
            if (-not $svc) { continue }
            try {
                if ($svc.Status -eq 'Running') { Stop-Service -Name $sn -Force -ErrorAction SilentlyContinue }
                Set-Service -Name $sn -StartupType $mode -ErrorAction Stop
                $svcChanged++
            } catch {
                $scMode = if ($mode -eq 'Disabled') { 'disabled' } else { 'demand' }
                sc.exe config $sn start= $scMode 2>$null | Out-Null
                $svcChanged++
            }
        }
        # Disable per-user Connected Devices Platform template (CDPUserSvc) + active per-user instances (reverted via UserServiceTemplates.CDPUserSvc)
        $cdpTplPath = 'HKLM:\SYSTEM\CurrentControlSet\Services\CDPUserSvc'
        if (Test-Path $cdpTplPath) {
            Set-ItemProperty -Path $cdpTplPath -Name 'Start' -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue
            foreach ($cdpInst in @(Get-Service -Name 'CDPUserSvc_*' -ErrorAction SilentlyContinue)) {
                try { if ($cdpInst.Status -eq 'Running') { Stop-Service -Name $cdpInst.Name -Force -ErrorAction SilentlyContinue } } catch {}
                $instReg = "HKLM:\SYSTEM\CurrentControlSet\Services\$($cdpInst.Name)"
                if (Test-Path $instReg) { Set-ItemProperty -Path $instReg -Name 'Start' -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue }
            }
            $svcChanged++
        }
        $taskDisabled = 0
        foreach ($t in (Get-WinCS2TaskTargets)) {
            $gt = Get-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction SilentlyContinue
            if ($gt -and $gt.State -ne 'Disabled') {
                try { Disable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null; $taskDisabled++ } catch {}
            }
        }
        Write-AppLog "[OK] Configured $svcChanged services (+ CDPUserSvc) & disabled $taskDisabled periodic CPU-spike tasks." $LogQueue
    } else {
        Write-AppLog "--- [4/6] Background Services & Scheduled Tasks (skipped by Customize) ---" $LogQueue
    }

    # 5. NVIDIA DRS CS2 Profile
    if ($opt.NvidiaDrs) {
        Write-AppLog "--- [5/6] NVIDIA Driver Profile (NVAPI DRS) ---" $LogQueue
        if ($snap.Gpu.IsNvidia) {
            $null = Invoke-ApplyNvidiaDrsCs2Profile -LogQueue $LogQueue
        } else {
            Write-AppLog "[INFO] Non-NVIDIA GPU ($($snap.Gpu.Name)) - skipped NVIDIA DRS tweaks." $LogQueue
        }
    } else {
        Write-AppLog "--- [5/6] NVIDIA DRS Profile (skipped by Customize) ---" $LogQueue
    }

    # 6. Low-Jitter Ethernet + OS UDP/AFD + Safe Windows 11 BBRv2 + Cloudflare DNS + Optional 1.0 Gbps BNG-Bypass
    if ($opt.NetworkBbr2 -or $opt.CloudflareDns -or $opt.LockLink1Gbps) {
        Write-AppLog "--- [6/6] Low-Jitter Ethernet, Cloudflare DNS & Safe BBRv2 ---" $LogQueue
        $nic = Get-ActiveEthernetAdapter
        $supportsBbr2Uro = ($snap.OsBuild -ge 22621)
        $nicNeedsRestart = $false
        if ($opt.NetworkBbr2) {
            netsh int tcp set global rss=enabled 2>$null | Out-Null
            netsh int tcp set heuristics disabled 2>$null | Out-Null
            if ($supportsBbr2Uro) { netsh int udp set global uro=disabled 2>$null | Out-Null }
            netsh int udp set global uso=disabled 2>$null | Out-Null
            netsh int tcp set global rsc=disabled 2>$null | Out-Null
            netsh int teredo set state disabled 2>$null | Out-Null
            netsh int isatap set state disabled 2>$null | Out-Null
            netsh int 6to4 set state disabled 2>$null | Out-Null
            Set-NetOffloadGlobalSetting -PacketCoalescingFilter Disabled -ErrorAction SilentlyContinue

            # Ensure Windows Update P2P & MMCSS network throttling safeguard also apply if RamKernelMsi was unchecked
            $doPathN = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'
            if (-not (Test-Path $doPathN)) { New-Item -Path $doPathN -Force -ErrorAction SilentlyContinue | Out-Null }
            Set-ItemProperty -Path $doPathN -Name 'DODownloadMode' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            $mmPathN = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
            if (Test-Path $mmPathN) { Set-ItemProperty -Path $mmPathN -Name 'NetworkThrottlingIndex' -Value ([uint32]0xFFFFFFFF) -Type DWord -Force -ErrorAction SilentlyContinue }

            # Low/minimal impact, PC-dependent: raises AFD fast-I/O datagram threshold to 1500B (most CS2 UDP packets are already <1024B)
            $afdPath = 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters'
            if (-not (Test-Path $afdPath)) { New-Item -Path $afdPath -Force | Out-Null }
            Set-ItemProperty -Path $afdPath -Name 'FastSendDatagramThreshold' -Value 1500 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $afdPath -Name 'FastCopyReceiveThreshold'  -Value 1500 -Type DWord -Force -ErrorAction SilentlyContinue

            if ($nic) {
                # Vendor-agnostic NIC tuning (works across Realtek 1G/2.5G/5G, Intel I219/I225/I226, Killer, Marvell/Aquantia 5G/10G & Broadcom)
                $disableKeywords = @(
                    '*InterruptModeration','ITR','InterruptModerationRate','*FlowControl','*EEE','EEE','EEELinkAdvertisement','AdvancedEEE',
                    'EnableGreenEthernet','GreenEthernet','GigaLite','PowerSavingMode','UltraLowPowerMode','ULPMode',
                    'SipsEnabled','EnableModernStandby','*SelectiveSuspend','WakeUpModeCap','WakeOnMagicPacketFromS5',
                    'ReduceSpeedOnPowerDown','PowerDownPll','DMACoalescing','AdaptiveIFS','AutoDisableGigabit',
                    'EnableConnectedPowerGating','EnableDynamicPowerGating','*LsoV2IPv4','*LsoV2IPv6','*RscIPv4','*RscIPv6',
                    '*PMARPOffload','*PMNSOffload','*WakeOnMagicPacket','WakeOnMagicPacket','*WakeOnPattern','WakeOnPattern',
                    'S5WakeOnLan','WakeFromS5','ModernStandbyWoLMagicPacket','EnablePME','WakeOnLink'
                )
                $disableNameRegex = 'Interrupt Moderation|Flow Control|Energy.?Efficient|Advanced EEE|Green Ethernet|Gigabit Lite|Power Saving|Ultra Low Power|System Idle Power Saver|Modern Standby|Selective Suspend|Recv Segment Coalescing|Wake Up Mode|Reduce Speed On Power|DMA Coalescing|Adaptive Inter-Frame|Connected Power Gating|Dynamic Power Gating|Auto Disable Gigabit|Large Send Offload|Segment Coalescing|ARP Offload|NS Offload|Wake on Magic|Wake on Pattern|Shutdown Wake|Wake on Link'
                $checksumKeywords = @('*IPChecksumOffloadIPv4','*TCPChecksumOffloadIPv4','*TCPChecksumOffloadIPv6','*UDPChecksumOffloadIPv4','*UDPChecksumOffloadIPv6')

                $existing = Get-NetAdapterAdvancedProperty -Name $nic.Name -ErrorAction SilentlyContinue
                $vlanProp = $existing | Where-Object { $_.RegistryKeyword -match '^\*?VlanID$' -or $_.DisplayName -match '^VLAN ID$' } | Select-Object -First 1
                $hasVlan  = (($null -ne $nic.VlanID -and [int]$nic.VlanID -gt 0) -or ($vlanProp -and (($vlanProp.DisplayValue -match '^[1-9]\d*$') -or (($vlanProp.RegistryValue -join ',') -match '^[1-9]\d*$'))))
                $nicChanged = 0
                $disEnumRx = '^(Disabled|Off|Deshabilitado|Desactivado|Deaktiviert|D.sactiv.|Disabilitato|Uitgeschakeld)$'

                foreach ($prop in $existing) {
                    $kw = [string]$prop.RegistryKeyword; $dn = [string]$prop.DisplayName; $curReg = ($prop.RegistryValue -join ',')

                    if ($kw -in '*TransmitBuffers','*ReceiveBuffers','TransmitBuffers','ReceiveBuffers' -or $dn -match '^(Transmit|Receive)\s+Buffers$') {
                        if ($null -ne $prop.NumericParameterMinValue -and $null -ne $prop.NumericParameterMaxValue) {
                            $minV = [int]$prop.NumericParameterMinValue; $maxV = [int]$prop.NumericParameterMaxValue
                            $stepV = if ($prop.NumericParameterStepValue -and [int]$prop.NumericParameterStepValue -gt 0) { [int]$prop.NumericParameterStepValue } else { 1 }
                            $clamped = [Math]::Max($minV, [Math]::Min($maxV, 512))
                            $snapped = $minV + ([int][Math]::Round(($clamped - $minV) / $stepV) * $stepV)
                            $snapped = [Math]::Max($minV, [Math]::Min($maxV, $snapped))
                            if ($curReg -ne [string]$snapped) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $snapped -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                        } elseif ($prop.ValidRegistryValues -contains '512' -and $curReg -ne '512') {
                            Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue 512 -NoRestart -ErrorAction SilentlyContinue; $nicChanged++
                        }
                        continue
                    }
                    if ($kw -in $checksumKeywords -or $dn -match '(IPv4|TCP|UDP)\s+Checksum\s+Offload') {
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern 'Rx\s*(&|and|y|und|et)\s*Tx' -FallbackRegVal '3'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                        continue
                    }
                    if ($kw -eq 'WolShutdownLinkSpeed' -or $dn -match 'WOL\s*&\s*Shutdown\s*Link\s*Speed') {
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern 'Not\s*Speed\s*Down|No\s*reducir|Nicht\s*herunter'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                        continue
                    }
                    if (-not $hasVlan -and ($kw -eq '*PriorityVLANTag' -or $dn -match 'Priority\s*&\s*VLAN')) {
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern $disEnumRx -FallbackRegVal '0'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                        continue
                    }
                    if ($kw -in $disableKeywords -or $dn -match $disableNameRegex) {
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern $disEnumRx -FallbackRegVal '0'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                    }
                }
                Disable-NetAdapterPowerManagement -Name $nic.Name -NoRestart -ErrorAction SilentlyContinue
                # Only configure PCI Interrupt Management for true PCI/PCIe NICs (skip USB-Ethernet adapters!)
                if ($nic.PnPDeviceID -and ($nic.PnPDeviceID -match '^PCI\\')) {
                    $nicMsiPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($nic.PnPDeviceID)\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
                    if (Test-Path $nicMsiPath) {
                        Set-ItemProperty -Path $nicMsiPath -Name 'MSISupported' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
                    }
                    $nicAffPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($nic.PnPDeviceID)\Device Parameters\Interrupt Management\Affinity Policy"
                    if (-not (Test-Path $nicAffPath)) { New-Item -Path $nicAffPath -Force -ErrorAction SilentlyContinue | Out-Null }
                    Set-ItemProperty -Path $nicAffPath -Name 'DevicePriority' -Value 3 -Type DWord -Force -ErrorAction SilentlyContinue
                }
                foreach ($comp in @('ms_lldp', 'ms_lltdio', 'ms_rspndr', 'ms_pacer')) {
                    $b = Get-NetAdapterBinding -Name $nic.Name -ComponentID $comp -ErrorAction SilentlyContinue
                    if ($b -and $b.Enabled) {
                        Disable-NetAdapterBinding -Name $nic.Name -ComponentID $comp -ErrorAction SilentlyContinue | Out-Null
                        $nicChanged++
                    }
                }
                if ($nic.InterfaceGuid) {
                    $nicClassBase = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'
                    Get-ChildItem $nicClassBase -ErrorAction SilentlyContinue | ForEach-Object {
                        $gp = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
                        if ($gp.NetCfgInstanceId -ieq $nic.InterfaceGuid) {
                            Set-ItemProperty -Path $_.PSPath -Name 'PnPCapabilities' -Value 24 -Type DWord -Force -ErrorAction SilentlyContinue
                            if ($null -ne $gp.PowerDownPll) {
                                Set-ItemProperty -Path $_.PSPath -Name 'PowerDownPll' -Value '0' -Force -ErrorAction SilentlyContinue
                            }
                        }
                    }
                    # Low/minimal impact, PC-dependent: disables Nagle/delayed ACK on TCP (CS2 uses UDP; only affects TCP apps)
                    $tcpIf = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($nic.InterfaceGuid)"
                    if (Test-Path $tcpIf) {
                        Set-ItemProperty -Path $tcpIf -Name 'TcpAckFrequency' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
                        Set-ItemProperty -Path $tcpIf -Name 'TCPNoDelay'      -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
                    }
                    $nbIf = "HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces\Tcpip_$($nic.InterfaceGuid)"
                    if (Test-Path $nbIf) {
                        Set-ItemProperty -Path $nbIf -Name 'NetbiosOptions' -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
                    }
                }
                if ($nicChanged -gt 0) { $nicNeedsRestart = $true }
                Write-AppLog "[OK] Tuned Ethernet NIC '$($nic.Name)' ($nicChanged properties/bindings$(if ($nic.PnPDeviceID -match '^PCI\\') { ' + MSI-X High Priority' } else { ' [USB Ethernet]' }))." $LogQueue
            } else {
                if ($snap.IsGamingOnWifi) {
                    Write-AppLog "[WARN] Gaming on Wi-Fi ($($snap.WifiAdapter.Name) @ $($snap.WifiAdapter.LinkSpeed)) - switch to wired Ethernet for lowest CS2 jitter & packet loss! (WlanSvc strictly protected)." $LogQueue
                } else {
                    Write-AppLog "[INFO] No wired Ethernet NIC active - skipped Ethernet hardware properties." $LogQueue
                }
            }

            # Safe BBRv2 + Kernel Pacing=always (Win11 22H2+ Build >=22621 only; Win10 keeps native CUBIC + Pacing=always!)
            netsh int tcp set global autotuninglevel=normal 2>$null | Out-Null
            netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
            netsh int tcp set global pacingprofile=always 2>$null | Out-Null
            if ($supportsBbr2Uro) {
                netsh int ipv4 set global loopbacklargemtu=disable 2>$null | Out-Null
                if ([System.Net.Sockets.Socket]::OSSupportsIPv6) {
                    netsh int ipv6 set global loopbacklargemtu=disable 2>$null | Out-Null
                }
                netsh int tcp set supplemental Template=Internet CongestionProvider=bbr2 2>$null | Out-Null
                netsh int tcp set supplemental Template=InternetCustom CongestionProvider=bbr2 2>$null | Out-Null

                $verifyInet = Get-NetTCPSetting -SettingName 'Internet' -ErrorAction SilentlyContinue
                $bbrApplied = ($verifyInet -and ([string]$verifyInet.CongestionProvider -ieq 'BBR2'))
                $lbPass = $bbrApplied
                $lbAddrs = @([System.Net.IPAddress]::Loopback)
                if ([System.Net.Sockets.Socket]::OSSupportsIPv6) { $lbAddrs += [System.Net.IPAddress]::IPv6Loopback }
                if ($lbPass) {
                    foreach ($addr in $lbAddrs) {
                        foreach ($sz in @(4096, 65536, 262144)) {
                            if (-not (Test-LoopbackTcp -Addr $addr -SizeBytes $sz)) { $lbPass = $false }
                        }
                    }
                }
                if (-not $lbPass) {
                    netsh int tcp set supplemental Template=Internet CongestionProvider=cubic 2>$null | Out-Null
                    netsh int tcp set supplemental Template=InternetCustom CongestionProvider=cubic 2>$null | Out-Null
                    netsh int ipv4 set global loopbacklargemtu=enable 2>$null | Out-Null
                    if ([System.Net.Sockets.Socket]::OSSupportsIPv6) {
                        netsh int ipv6 set global loopbacklargemtu=enable 2>$null | Out-Null
                    }
                    Write-AppLog "[AUTO-ROLLBACK] BBR2 unsupported or loopback test failed - safely reverted TCP to CUBIC." $LogQueue
                } else {
                    Write-AppLog "[OK] Safe BBRv2 + Kernel Pacing=always active - all $($lbAddrs.Count * 3) loopback tests PASSED (Steam/localhost protected)." $LogQueue
                }
            } else {
                Write-AppLog "[INFO] Windows Build $($snap.OsBuild) (<22621) - kept native CUBIC + Kernel Pacing=always + UDP USO Off (BBRv2/URO require Win11 22H2+)." $LogQueue
            }
        }
        # Smart Low-Jitter Link Negotiation: ONLY touches *SpeedDuplex when live link is strictly > 1 Gbps (2.5GbE/5GbE/10GbE+)
        # Never modifies 10 Mbps, 100 Mbps, or 1.0 Gbps links (prevents dropping 100 Mbps cables/switches!)
        if ($opt.LockLink1Gbps -and $nic) {
            $nicSpeedBps = if ($null -ne $nic.Speed) { [int64]$nic.Speed } else { 0 }
            $isAbove1G   = ($nicSpeedBps -gt 1000000000) -or ($nic.LinkSpeed -match '(2[.,]5|5|10|25|40|100)\s*Gbps')
            $sdProp      = Get-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword '*SpeedDuplex' -ErrorAction SilentlyContinue
            if ($sdProp -and $sdProp.ValidDisplayValues -and $sdProp.ValidRegistryValues) {
                $pat1G     = '(1[.,]0\s*Gbps|1000\s*Mbps).*(Full|Comple|Voll|Int)'
                $already1G = ($sdProp.DisplayValue -match $pat1G)
                if ($already1G) {
                    Write-AppLog "[INFO] '$($nic.Name)' is already negotiated at 1.0 Gbps Full Duplex." $LogQueue
                } elseif (-not $isAbove1G) {
                    Write-AppLog "[SKIP] '$($nic.Name)' link is $($nic.LinkSpeed) (<=1 Gbps) - leaving Speed & Duplex untouched (smart guard for 100 Mbps / 1 Gbps links)." $LogQueue
                } else {
                    $target1G = $null
                    for ($si = 0; $si -lt $sdProp.ValidDisplayValues.Count; $si++) {
                        if ($sdProp.ValidDisplayValues[$si] -match $pat1G) {
                            $target1G = $sdProp.ValidRegistryValues[$si]
                            break
                        }
                    }
                    if ($null -ne $target1G) {
                        Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword '*SpeedDuplex' -RegistryValue $target1G -NoRestart -ErrorAction SilentlyContinue
                        $nicNeedsRestart = $true
                        Write-AppLog "[OK] Set '$($nic.Name)' to 1.0 Gbps Full Duplex (keeps ingress below ~1 Gbps ISP BNG policer to reduce loaded bufferbloat)." $LogQueue
                    } else {
                        Write-AppLog "[INFO] Adapter driver does not expose a 1.0 Gbps Full Duplex *SpeedDuplex entry." $LogQueue
                    }
                }
            }
        }
        if ($nicNeedsRestart -and $nic) {
            Restart-NetAdapter -Name $nic.Name -ErrorAction SilentlyContinue
            $null = Wait-NicUp -NicName $nic.Name
        }
        if ($opt.CloudflareDns -and $nic) {
            Set-DnsClientServerAddress -InterfaceAlias $nic.Name -ServerAddresses ('1.1.1.1', '1.0.0.1', '2606:4700:4700::1111', '2606:4700:4700::1001') -ErrorAction SilentlyContinue
            Write-AppLog "[OK] Set Cloudflare IPv4 & IPv6 DNS (1.1.1.1 / 1.0.0.1) on '$($nic.Name)'." $LogQueue
        }
    } else {
        Write-AppLog "--- [6/6] Network & DNS (skipped by Customize) ---" $LogQueue
    }

    # 7. CS2 Optimal Video, Fresh Shader Cache Rebuild & Default Steam/CS2 No-Core-0
    if ($opt.Cs2VideoOptimal -and $cs2.SteamDir) {
        Write-AppLog "--- [7/8] CS2 Optimal Video Settings & Hardware-Aware Reflex ---" $LogQueue
        $null = Invoke-OptimizeCs2VideoConfig -SteamDir $cs2.SteamDir -Cores $snap.Cores -Threads $snap.Threads -IsNvidia $snap.Gpu.IsNvidia -HighCoreTier $snap.CpuTopology.ShouldDefaultNoCore0 -LogQueue $LogQueue
    } else {
        Write-AppLog "--- [7/8] CS2 Optimal Video Settings (skipped) ---" $LogQueue
    }

    if ($opt.CleanShaderCaches) {
        Write-AppLog "--- [8/8] Cleaning All GPU, DirectX & CS2 Shader Caches (Fresh Rebuild) ---" $LogQueue
        if ($cs2IsRunning) {
            Write-AppLog "[NOTE] CS2 is currently running - close CS2 and click 'Clean GPU Shader & Temp Caches' for full shader purge." $LogQueue
        } else {
            $null = Invoke-CleanCachesAction -LogQueue $LogQueue
        }
    } else {
        Write-AppLog "--- [8/8] Shader Cache Cleanup (skipped by Customize) ---" $LogQueue
    }

    # 9. Smart Native NVIDIA GPU Auto-OC (Persistent via native driver NVML - ZERO MSI Afterburner running or on startup!)
    if ($opt.SmartGpuOc) {
        if ($snap.Gpu.IsNvidia) {
            Write-AppLog "--- [9/9] Smart Native NVIDIA GPU Auto-OC (Zero Afterburner, Persistent at Boot) ---" $LogQueue
            $null = Invoke-SmartNvidiaOverclockAction -PersistAtLogon $true -LogQueue $LogQueue
        } else {
            Write-AppLog "--- [9/9] Smart NVIDIA Auto-OC (skipped: $($snap.Gpu.Vendor) GPU detected) ---" $LogQueue
        }
    } else {
        Write-AppLog "--- [9/9] Smart NVIDIA Auto-OC (skipped by Customize) ---" $LogQueue
    }

    # Default Steam & CS2 Shortcut Launch Without Core 0 (CPUs 0 & 1 disabled on all 8C/16T+ CPUs)
    if ($opt.Core0Shortcut -and $cs2.SteamExe) {
        Invoke-ConfigureSteamNoCore0Default -SteamExe $cs2.SteamExe -Cores $snap.Cores -Threads $snap.Threads -WasSteamRunning $wasSteamRunning -LogQueue $LogQueue
    } elseif ($wasSteamRunning -and -not $cs2IsRunning -and $cs2.SteamExe) {
        try { Start-Process -FilePath $cs2.SteamExe -ArgumentList '-silent' } catch {}
    }

    Write-AppLog "=== ALL DONE! Fresh shaders cleared, native persistent GPU OC applied (if NVIDIA) & reboot once for full effect. ===" $LogQueue
    return "[OK] 1-Click CS2 Optimization complete! Reboot once for full effect."
}

function Invoke-FactoryRevertAction([object]$LogQueue = $null) {
    if (-not (Test-IsAdmin)) {
        Write-AppLog "[ADMIN REQUIRED] Reopen PowerShell as Administrator to revert settings." $LogQueue
        return "[ADMIN REQUIRED] Run PowerShell as Administrator."
    }

    Write-AppLog "=== Starting 1-Click Full Factory Revert ===" $LogQueue
    $bakPath = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'baseline_backup.json'

    # Always strip any leftover user-writable OC task/script, then revert GPU OC to stock
    $null = Invoke-RemediateLegacyUnsafeOcTasks -LogQueue $LogQueue
    $null = Invoke-RevertNvidiaOverclockAction -LogQueue $LogQueue -QuietIfMissing

    if (-not (Test-Path $bakPath)) {
        netsh int tcp set supplemental Template=Internet CongestionProvider=cubic 2>$null | Out-Null
        netsh int tcp set supplemental Template=InternetCustom CongestionProvider=cubic 2>$null | Out-Null
        netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
        netsh int tcp set global pacingprofile=off 2>$null | Out-Null
        netsh int ipv4 set global loopbacklargemtu=enable 2>$null | Out-Null
        netsh int ipv6 set global loopbacklargemtu=enable 2>$null | Out-Null
        netsh int udp set global uro=enabled 2>$null | Out-Null
        netsh int udp set global uso=enabled 2>$null | Out-Null
        Write-AppLog "[OK] No baseline_backup.json found - restored default TCP/UDP stack." $LogQueue
        return "[OK] Restored default Windows TCP/UDP stack."
    }

    $bak = Get-Content -Path $bakPath -Raw | ConvertFrom-Json

    # 1. Power plan, AC Subsettings (active + Balanced) & Windows 11 Power Mode Overlay
    $restorePwrAc = {
        param($pa, $fallbackGuid)
        if (-not $pa) { return }
        $sg = if ($pa.SchemeGuid) { $pa.SchemeGuid } elseif ($fallbackGuid) { $fallbackGuid } else { 'SCHEME_CURRENT' }
        if ($null -ne $pa.DiskIdleAc)         { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 6738e2c4-e8a5-4a42-b16a-e040e769756e ([int]$pa.DiskIdleAc) 2>$null }
        if ($null -ne $pa.NvmePrimaryAc)      { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 ([int]$pa.NvmePrimaryAc) 2>$null }
        if ($null -ne $pa.NvmeSecondAc)       { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 d3d55efd-c1ff-424e-9dc3-441be7833010 ([int]$pa.NvmeSecondAc) 2>$null }
        if ($null -ne $pa.AhciLpmAc)          { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 0b2d69d7-a2a1-449c-9680-f91c70521c60 ([int]$pa.AhciLpmAc) 2>$null }
        if ($null -ne $pa.WakeTimersAc)       { powercfg /setacvalueindex $sg 238c9fa8-0aad-41ed-83f4-97be242c8f20 bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d ([int]$pa.WakeTimersAc) 2>$null }
        if ($null -ne $pa.PcieAspmAc)         { powercfg /setacvalueindex $sg SUB_PCIEXPRESS ASPM ([int]$pa.PcieAspmAc) 2>$null }
        if ($null -ne $pa.UsbSuspendAc)       { powercfg /setacvalueindex $sg 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 ([int]$pa.UsbSuspendAc) 2>$null }
        if ($null -ne $pa.HeteroPolicyAc)     { powercfg /setacvalueindex $sg 54533251-82be-4824-96c1-47b60b740d00 7f2f5cfa-f10c-4823-b5e1-e93ae85f46b5 ([int]$pa.HeteroPolicyAc) 2>$null }
        if ($null -ne $pa.SchedPolicyAc)      { powercfg /setacvalueindex $sg 54533251-82be-4824-96c1-47b60b740d00 93b8b6dc-0698-4d1c-9ee4-0644e900c85d ([int]$pa.SchedPolicyAc) 2>$null }
        if ($null -ne $pa.ShortSchedPolicyAc) { powercfg /setacvalueindex $sg 54533251-82be-4824-96c1-47b60b740d00 bae08b81-2d5e-4688-ad6a-13243356654b ([int]$pa.ShortSchedPolicyAc) 2>$null }
    }
    if ($bak.PowerAcSettings)    { & $restorePwrAc $bak.PowerAcSettings $bak.PreviousPowerPlanGuid }
    if ($bak.BalancedAcSettings) { & $restorePwrAc $bak.BalancedAcSettings '381b4222-f694-41f0-9685-ff5bb260df2e' }
    if ($bak.PreviousPowerPlanGuid) {
        powercfg /setactive $bak.PreviousPowerPlanGuid 2>$null | Out-Null
    }
    if ($bak.PreviousPowerOverlayGuid) {
        Set-Win11PowerOverlay $bak.PreviousPowerOverlayGuid
    }
    # 2. Services (including DelayedAutoStart & per-user CDPUserSvc template)
    if ($bak.Services) {
        foreach ($prop in $bak.Services.PSObject.Properties) {
            $mode = $prop.Value.StartMode
            if ($mode -eq 'Auto') { $mode = 'Automatic' }
            try { Set-Service -Name $prop.Name -StartupType $mode -ErrorAction SilentlyContinue } catch {}
            if (($prop.Value.PSObject.Properties.Name -contains 'DelayedAutoStart') -and [bool]$prop.Value.DelayedAutoStart) {
                sc.exe config $prop.Name start= delayed-auto 2>$null | Out-Null
            }
        }
    }
    if ($bak.UserServiceTemplates -and ($bak.UserServiceTemplates.PSObject.Properties.Name -contains 'CDPUserSvc') -and $null -ne $bak.UserServiceTemplates.CDPUserSvc) {
        $origCdpStart = [int]$bak.UserServiceTemplates.CDPUserSvc
        $cdpTplRev = 'HKLM:\SYSTEM\CurrentControlSet\Services\CDPUserSvc'
        if (Test-Path $cdpTplRev) { Set-ItemProperty -Path $cdpTplRev -Name 'Start' -Value $origCdpStart -Type DWord -Force -ErrorAction SilentlyContinue }
        foreach ($cdpInst in @(Get-Service -Name 'CDPUserSvc_*' -ErrorAction SilentlyContinue)) {
            $instReg = "HKLM:\SYSTEM\CurrentControlSet\Services\$($cdpInst.Name)"
            if (Test-Path $instReg) { Set-ItemProperty -Path $instReg -Name 'Start' -Value $origCdpStart -Type DWord -Force -ErrorAction SilentlyContinue }
        }
    }
    # 3. Tasks
    if ($bak.ScheduledTasks) {
        foreach ($t in $bak.ScheduledTasks) {
            if ($t.State -ne 'Disabled') {
                Enable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction SilentlyContinue | Out-Null
            }
        }
    }
    # 4. USB Power
    if ($bak.UsbPower) {
        foreach ($u in $bak.UsbPower) {
            $dev = Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue |
                Where-Object { $_.InstanceName -eq $u.InstanceName } | Select-Object -First 1
            if ($dev) { try { Set-CimInstance -InputObject $dev -Property @{ Enable = [bool]$u.Enable } -ErrorAction SilentlyContinue } catch {} }
        }
    }
    # 5. PCIe MSI Devices (GPU, USB xHCI, NIC & HD Audio - backward-compatible with older HdAudioMsi backups)
    $msiList = if ($bak.PciMsiDevices) { $bak.PciMsiDevices } else { $bak.HdAudioMsi }
    if ($msiList) {
        foreach ($m in $msiList) {
            if (Test-Path $m.RegistryPath) {
                if ($null -eq $m.MSISupported) { Remove-ItemProperty -Path $m.RegistryPath -Name 'MSISupported' -ErrorAction SilentlyContinue }
                else { Set-ItemProperty -Path $m.RegistryPath -Name 'MSISupported' -Value ([int]$m.MSISupported) -Type DWord -ErrorAction SilentlyContinue }
            }
        }
    }
    # 5b. Restore NVIDIA DRS Profile Backup (nvdrsdb*.bin) if saved before applying cs2.exe DRS tweaks
    $drsBakDir = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'nvidia_drs_backup'
    if ((Test-Path $drsBakDir) -and (Test-Path 'C:\ProgramData\NVIDIA Corporation\Drs')) {
        $drsFiles = Get-ChildItem -Path $drsBakDir -Filter 'nvdrsdb*.bin' -ErrorAction SilentlyContinue
        if ($drsFiles) {
            Copy-Item -Path $drsFiles.FullName -Destination 'C:\ProgramData\NVIDIA Corporation\Drs\' -Force -ErrorAction SilentlyContinue
            Write-AppLog "[OK] Restored original NVIDIA DRS profile database." $LogQueue
        }
    }
    # 6. Defender exclusions added by WinCS2Lab (reads both legacy baseline fields and writable defender_added.json)
    $defPathsToRemove = @($bak.AddedDefenderPaths)
    $defProcsToRemove = @($bak.AddedDefenderProcesses)
    $defTrackRev = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'defender_added.json'
    if (Test-Path $defTrackRev) {
        try {
            $dtRev = Get-Content -Path $defTrackRev -Raw | ConvertFrom-Json
            if ($dtRev.AddedDefenderPaths)     { $defPathsToRemove += @($dtRev.AddedDefenderPaths) }
            if ($dtRev.AddedDefenderProcesses) { $defProcsToRemove += @($dtRev.AddedDefenderProcesses) }
        } catch {}
        Remove-Item -Path $defTrackRev -Force -ErrorAction SilentlyContinue
    }
    foreach ($dp in ($defPathsToRemove | Where-Object { $_ } | Select-Object -Unique)) { Remove-MpPreference -ExclusionPath $dp -ErrorAction SilentlyContinue }
    foreach ($pr in ($defProcsToRemove | Where-Object { $_ } | Select-Object -Unique)) { Remove-MpPreference -ExclusionProcess $pr -ErrorAction SilentlyContinue }

    # 7. User & Shell Settings (full 100% restore)
    $restoreDwSafe = {
        param($path, $name, $val)
        if (-not (Test-Path $path)) { return }
        if ($null -eq $val) { Remove-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue; return }
        try {
            $v64 = [int64]$val
            $dwVal = if ($v64 -gt 2147483647) { [uint32]$v64 } else { [int]$v64 }
            Set-ItemProperty -Path $path -Name $name -Value $dwVal -Type DWord -ErrorAction SilentlyContinue
        } catch {}
    }
    $restoreStrSafe = {
        param($path, $name, $val)
        if (-not (Test-Path $path)) { return }
        if ($null -eq $val) { Remove-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue }
        else { Set-ItemProperty -Path $path -Name $name -Value ([string]$val) -Type String -ErrorAction SilentlyContinue }
    }

    $us = $bak.UserSettings
    if ($us) {
        & $restoreDwSafe  'HKCU:\Software\Microsoft\GameBar' 'AllowAutoGameMode' $us.AllowAutoGameMode
        & $restoreDwSafe  'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' $us.AutoGameModeEnabled
        & $restoreDwSafe  'HKCU:\Software\Microsoft\GameBar' 'UseNexusForGameBarEnabled' $us.UseNexusForGameBarEnabled
        & $restoreDwSafe  'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' $us.GameDVR_Enabled
        & $restoreStrSafe 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings' $us.DirectXUserGlobalSettings
        if (($us.PSObject.Properties.Name -contains 'DisplayRefreshHz') -and [int]$us.DisplayRefreshHz -gt 0) {
            $curDispRev = Get-DisplayRefreshInfo
            if ($curDispRev.CurrentHz -gt 0 -and $curDispRev.CurrentHz -ne [int]$us.DisplayRefreshHz) {
                $null = Set-DisplayRefreshRate -TargetHz ([uint32]$us.DisplayRefreshHz)
            }
        }
        if ($us.Cs2Exe) {
            & $restoreStrSafe 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' $us.Cs2Exe $us.Cs2GpuPreference
        }
        & $restoreDwSafe  'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'ContentDeliveryAllowed' $us.ContentDeliveryAllowed
        & $restoreDwSafe  'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'OemPreInstalledAppsEnabled' $us.OemPreInstalledAppsEnabled
        & $restoreDwSafe  'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'PreInstalledAppsEnabled' $us.PreInstalledAppsEnabled
        & $restoreStrSafe 'HKCU:\Control Panel\Mouse' 'MouseSpeed' $us.MouseSpeed
        & $restoreStrSafe 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' $us.MouseThreshold1
        & $restoreStrSafe 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' $us.MouseThreshold2
        if ($null -ne $us.MouseSensitivity) { & $restoreStrSafe 'HKCU:\Control Panel\Mouse' 'MouseSensitivity' $us.MouseSensitivity }
        if ($null -ne $us.MouseTrails)      { & $restoreStrSafe 'HKCU:\Control Panel\Mouse' 'MouseTrails'      $us.MouseTrails }
        # Live-apply restored mouse acceleration & sensitivity immediately via Win32 SystemParametersInfo
        if (-not ('WinCS2LabMouseApi' -as [type])) {
            try {
                Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class WinCS2LabMouseApi {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, int[] pvParam, uint fWinIni);
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
}
"@ -Language CSharp -ErrorAction SilentlyContinue
            } catch {}
        }
        if ('WinCS2LabMouseApi' -as [type]) {
            try {
                $mT1 = if ($null -ne $us.MouseThreshold1) { [int]$us.MouseThreshold1 } else { 6 }
                $mT2 = if ($null -ne $us.MouseThreshold2) { [int]$us.MouseThreshold2 } else { 10 }
                $mSp = if ($null -ne $us.MouseSpeed)      { [int]$us.MouseSpeed }      else { 1 }
                $mSn = if ($null -ne $us.MouseSensitivity){ [int]$us.MouseSensitivity }else { 10 }
                $null = [WinCS2LabMouseApi]::SystemParametersInfo(4, 0, [int[]]@($mT1, $mT2, $mSp), 3)
                $null = [WinCS2LabMouseApi]::SystemParametersInfo(113, 0, [IntPtr]$mSn, 3)
            } catch {}
        }
        if ($null -ne $us.KeyboardDelay) { & $restoreStrSafe 'HKCU:\Control Panel\Keyboard' 'KeyboardDelay' $us.KeyboardDelay }
        if ($null -ne $us.KeyboardSpeed) { & $restoreStrSafe 'HKCU:\Control Panel\Keyboard' 'KeyboardSpeed' $us.KeyboardSpeed }
        & $restoreStrSafe 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' $us.StickyKeysFlags
        & $restoreStrSafe 'HKCU:\Control Panel\Accessibility\ToggleKeys' 'Flags' $us.ToggleKeysFlags
        & $restoreStrSafe 'HKCU:\Control Panel\Accessibility\Keyboard Response' 'Flags' $us.KeyboardResponseFlags
        & $restoreStrSafe 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' $us.MenuShowDelay
        & $restoreDwSafe  'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' $us.EnableTransparency
        & $restoreDwSafe  'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' $us.DisableSearchBoxSuggestions
        & $restoreDwSafe  'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' $us.TurnOffWindowsCopilot
    }

    # 8. Kernel & Registry (overflow-safe DWord restore)
    $ks = $bak.KernelAndSystem
    if ($ks) {
        & $restoreDwSafe  'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' 'OverlayTestMode' $ks.OverlayTestMode
        if ($ks.PSObject.Properties.Name -contains 'HwSchMode') {
            & $restoreDwSafe 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' $ks.HwSchMode
        }
        & $restoreDwSafe  'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' $ks.AllowNewsAndInterests
        & $restoreDwSafe  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Communications' 'ConfigureChatAutoInstall' $ks.ConfigureChatAutoInstall
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' 'LongPathsEnabled' $ks.LongPathsEnabled
        & $restoreDwSafe  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata' 'PreventDeviceMetadataFromNetwork' $ks.PreventDeviceMetadataFromNetwork
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker' 'PreventDeviceEncryption' $ks.PreventDeviceEncryption
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'DisablePagingExecutive' $ks.DisablePagingExecutive
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' 'EnablePrefetcher' $ks.EnablePrefetcher
        if ($ks.PSObject.Properties.Name -contains 'EnableSuperfetch') {
            & $restoreDwSafe 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' 'EnableSuperfetch' $ks.EnableSuperfetch
        }
        if (($ks.PSObject.Properties.Name -contains 'HibernateEnabled') -and ([int]$ks.HibernateEnabled -eq 1)) {
            $curHib = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name 'HibernateEnabled' -ErrorAction SilentlyContinue).HibernateEnabled
            if ($curHib -eq 0) {
                powercfg /h on 2>$null | Out-Null
                Write-AppLog "[OK] Restored Windows Hibernation (powercfg /h on)." $LogQueue
            }
        }
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' 'GlobalTimerResolutionRequests' $ks.GlobalTimerResolutionRequests
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' $ks.PowerThrottlingOff
        & $restoreDwSafe  'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'NetworkThrottlingIndex' $ks.NetworkThrottlingIndex
        & $restoreDwSafe  'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' $ks.SystemResponsiveness
        & $restoreDwSafe  'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'GPU Priority' $ks.GamesGpuPriority
        & $restoreDwSafe  'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'Priority' $ks.GamesPriority
        & $restoreStrSafe 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'Scheduling Category' $ks.GamesSchedulingCategory
        & $restoreStrSafe 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'SFIO Priority' $ks.GamesSfioPriority
        & $restoreDwSafe  'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' $ks.DODownloadMode
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' 'FastSendDatagramThreshold' $ks.AfdFastSend
        & $restoreDwSafe  'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' 'FastCopyReceiveThreshold' $ks.AfdFastCopy
        $ifeoCs2Perf = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\cs2.exe\PerfOptions'
        if ($ks.PSObject.Properties.Name -contains 'Cs2CpuPriorityClass') {
            if ($null -eq $ks.Cs2CpuPriorityClass) {
                if (Test-Path $ifeoCs2Perf) { Remove-ItemProperty -Path $ifeoCs2Perf -Name 'CpuPriorityClass' -ErrorAction SilentlyContinue }
            } else {
                & $restoreDwSafe $ifeoCs2Perf 'CpuPriorityClass' $ks.Cs2CpuPriorityClass
            }
        }
        if ($us -and $us.Cs2Exe -and ($ks.PSObject.Properties.Name -contains 'Cs2AppCompatLayers')) {
            $layersRev = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
            if (Test-Path $layersRev) {
                $existingL = (Get-ItemProperty -Path $layersRev -ErrorAction SilentlyContinue).PSObject.Properties |
                    Where-Object { $_.Name -ieq $us.Cs2Exe } | Select-Object -First 1
                $lName = if ($existingL) { $existingL.Name } else { $us.Cs2Exe }
                if ($null -eq $ks.Cs2AppCompatLayers) { Remove-ItemProperty -Path $layersRev -Name $lName -ErrorAction SilentlyContinue }
                else { Set-ItemProperty -Path $layersRev -Name $lName -Value ([string]$ks.Cs2AppCompatLayers) -Type String -Force -ErrorAction SilentlyContinue }
            }
        }
    }
    # 8b. Restore Telemetry, AI/Recall, Search, GameDVR, Edge Background Policies & Steam WebView Settings
    if ($bak.PolicySnapshot) {
        foreach ($pt in $bak.PolicySnapshot) {
            & $restoreDwSafe $pt.Path $pt.Name $pt.Value
        }
    }
    if ($bak.SteamSettings -and (Test-Path 'HKCU:\Software\Valve\Steam')) {
        & $restoreDwSafe 'HKCU:\Software\Valve\Steam' 'GPUAccelWebViewsV3'    $bak.SteamSettings.GPUAccelWebViewsV3
        & $restoreDwSafe 'HKCU:\Software\Valve\Steam' 'H264HWAccel'           $bak.SteamSettings.H264HWAccel
        & $restoreDwSafe 'HKCU:\Software\Valve\Steam' 'SmoothScrollWebViews'  $bak.SteamSettings.SmoothScrollWebViews
        & $restoreDwSafe 'HKCU:\Software\Valve\Steam' 'OverlayScaleInterface' $bak.SteamSettings.OverlayScaleInterface
    }
    if ($bak.MmAgent) {
        try {
            if ($bak.MmAgent.MemoryCompression)    { Enable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue }    else { Disable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue }
            if ($bak.MmAgent.PageCombining)        { Enable-MMAgent -PageCombining -ErrorAction SilentlyContinue }        else { Disable-MMAgent -PageCombining -ErrorAction SilentlyContinue }
            if ($bak.MmAgent.ApplicationPreLaunch) { Enable-MMAgent -ApplicationPreLaunch -ErrorAction SilentlyContinue } else { Disable-MMAgent -ApplicationPreLaunch -ErrorAction SilentlyContinue }
        } catch {}
    } else {
        try { Enable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue } catch {}
    }
    if ($bak.GoogleUpdaterRun) {
        foreach ($gp in $bak.GoogleUpdaterRun.PSObject.Properties) {
            Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name $gp.Name -Value ([string]$gp.Value) -Type String -Force -ErrorAction SilentlyContinue
        }
    }
    if ($bak.GoogleUpdaterTasks) {
        foreach ($gt in $bak.GoogleUpdaterTasks) {
            if ($gt.State -ne 'Disabled') { Enable-ScheduledTask -TaskPath $gt.Path -TaskName $gt.Name -ErrorAction SilentlyContinue | Out-Null }
        }
    }

    # 9. Network, Bindings, NIC Class & Exact DNS Restore
    $net = $bak.Network
    if ($net) {
        $c1  = if ($net.InternetCongestion)       { $net.InternetCongestion.ToLower() }       else { 'cubic' }
        $c2  = if ($net.InternetCustomCongestion) { $net.InternetCustomCongestion.ToLower() } else { 'cubic' }
        $at  = if ($net.AutoTuningLevel)          { $net.AutoTuningLevel.ToLower() }          else { 'normal' }
        $ec  = if ($net.EcnCapability)            { $net.EcnCapability.ToLower() }            else { 'disabled' }
        $pp  = if ($net.PacingProfile)            { $net.PacingProfile.ToLower() }            else { 'off' }
        $rss = if ($net.TcpRss)                   { $net.TcpRss.ToLower() }                   else { 'enabled' }
        $rsc = if ($net.TcpRsc)                   { $net.TcpRsc.ToLower() }                   else { 'enabled' }
        $uro = if ($net.UdpUro)                   { $net.UdpUro.ToLower() }                   else { 'enabled' }
        $uso = if ($net.UdpUso)                   { $net.UdpUso.ToLower() }                   else { 'enabled' }
        netsh int tcp set supplemental Template=Internet CongestionProvider=$c1 2>$null | Out-Null
        netsh int tcp set supplemental Template=InternetCustom CongestionProvider=$c2 2>$null | Out-Null
        netsh int tcp set global autotuninglevel=$at 2>$null | Out-Null
        netsh int tcp set global ecncapability=$ec 2>$null | Out-Null
        netsh int tcp set global pacingprofile=$pp 2>$null | Out-Null
        netsh int tcp set global rss=$rss 2>$null | Out-Null
        netsh int tcp set global rsc=$rsc 2>$null | Out-Null
        netsh int ipv4 set global loopbacklargemtu=enable 2>$null | Out-Null
        netsh int ipv6 set global loopbacklargemtu=enable 2>$null | Out-Null
        netsh int udp set global uro=$uro 2>$null | Out-Null
        netsh int udp set global uso=$uso 2>$null | Out-Null
        netsh int teredo set state default 2>$null | Out-Null
        netsh int isatap set state default 2>$null | Out-Null
        netsh int 6to4 set state default 2>$null | Out-Null
        $pcf = if ($net.PacketCoalescingFilter) { [string]$net.PacketCoalescingFilter } else { 'Enabled' }
        Set-NetOffloadGlobalSetting -PacketCoalescingFilter $pcf -ErrorAction SilentlyContinue

        if ($net.NicGuid) {
            & $restoreDwSafe "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($net.NicGuid)" 'TcpAckFrequency' $net.TcpAckFrequency
            & $restoreDwSafe "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($net.NicGuid)" 'TCPNoDelay' $net.TCPNoDelay
            & $restoreDwSafe "HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces\Tcpip_$($net.NicGuid)" 'NetbiosOptions' $net.NetbiosOptions
        }
        if ($net.NicClassPath -and (Test-Path $net.NicClassPath)) {
            & $restoreDwSafe  $net.NicClassPath 'PnPCapabilities' $net.PnPCapabilities
            & $restoreStrSafe $net.NicClassPath 'PowerDownPll' $net.PowerDownPll
        }
        if ($net.NicPnpId) {
            & $restoreDwSafe "HKLM:\SYSTEM\CurrentControlSet\Enum\$($net.NicPnpId)\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties" 'MSISupported' $net.NicMsiSupported
            & $restoreDwSafe "HKLM:\SYSTEM\CurrentControlSet\Enum\$($net.NicPnpId)\Device Parameters\Interrupt Management\Affinity Policy" 'DevicePriority' $net.NicDevicePriority
        }
        if ($net.NicName) {
            if ($net.Bindings) {
                foreach ($bp in $net.Bindings.PSObject.Properties) {
                    $curB = Get-NetAdapterBinding -Name $net.NicName -ComponentID $bp.Name -ErrorAction SilentlyContinue
                    if ($curB) {
                        if ([bool]$bp.Value -and -not $curB.Enabled) { Enable-NetAdapterBinding -Name $net.NicName -ComponentID $bp.Name -ErrorAction SilentlyContinue | Out-Null }
                        if (-not [bool]$bp.Value -and $curB.Enabled) { Disable-NetAdapterBinding -Name $net.NicName -ComponentID $bp.Name -ErrorAction SilentlyContinue | Out-Null }
                    }
                }
            } else {
                $pacer = Get-NetAdapterBinding -Name $net.NicName -ComponentID 'ms_pacer' -ErrorAction SilentlyContinue
                if ($pacer) {
                    if ($net.MsPacerEnabled -and -not $pacer.Enabled) { Enable-NetAdapterBinding -Name $net.NicName -ComponentID 'ms_pacer' -ErrorAction SilentlyContinue | Out-Null }
                    if (-not $net.MsPacerEnabled -and $pacer.Enabled) { Disable-NetAdapterBinding -Name $net.NicName -ComponentID 'ms_pacer' -ErrorAction SilentlyContinue | Out-Null }
                }
            }
            Enable-NetAdapterPowerManagement -Name $net.NicName -NoRestart -ErrorAction SilentlyContinue
            if ($net.AdvancedProperties) {
                foreach ($p in $net.AdvancedProperties.PSObject.Properties) {
                    if ($null -ne $p.Value -and $p.Value -ne '') {
                        Set-NetAdapterAdvancedProperty -Name $net.NicName -RegistryKeyword $p.Name -RegistryValue $p.Value -NoRestart -ErrorAction SilentlyContinue
                    }
                }
            }
            $savedDns = @()
            if ($net.DnsIPv4) { $savedDns += @($net.DnsIPv4) }
            if ($net.DnsIPv6) { $savedDns += @($net.DnsIPv6) }
            if ($savedDns.Count -gt 0) {
                Set-DnsClientServerAddress -InterfaceAlias $net.NicName -ServerAddresses $savedDns -ErrorAction SilentlyContinue
            } else {
                Set-DnsClientServerAddress -InterfaceAlias $net.NicName -ResetServerAddresses -ErrorAction SilentlyContinue
            }
            Restart-NetAdapter -Name $net.NicName -ErrorAction SilentlyContinue
            $null = Wait-NicUp -NicName $net.NicName
        }
    }

    # 10. Restore Steam Auto-Start, steam:// URL Protocol, Steam.lnk Shortcuts & Original CS2 Video/Launch Configs
    $runPathRev = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    if ($bak.PSObject.Properties.Name -contains 'SteamRunValue') {
        & $restoreStrSafe $runPathRev 'Steam' $bak.SteamRunValue
    }
    if (($bak.PSObject.Properties.Name -contains 'SteamProtoHklm') -and $bak.SteamProtoHklm -and (Test-Path 'HKLM:\SOFTWARE\Classes\steam\shell\open\command')) {
        Set-ItemProperty -Path 'HKLM:\SOFTWARE\Classes\steam\shell\open\command' -Name '(default)' -Value ([string]$bak.SteamProtoHklm) -Force -ErrorAction SilentlyContinue
    }
    if (($bak.PSObject.Properties.Name -contains 'SteamProtoHkcu') -and $bak.SteamProtoHkcu -and (Test-Path 'HKCU:\Software\Classes\steam\shell\open\command')) {
        Set-ItemProperty -Path 'HKCU:\Software\Classes\steam\shell\open\command' -Name '(default)' -Value ([string]$bak.SteamProtoHkcu) -Force -ErrorAction SilentlyContinue
    }
    $helperPs1Rev = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'Launch_Steam_NoCore0.ps1'
    if (Test-Path $helperPs1Rev) { Remove-Item -Path $helperPs1Rev -Force -ErrorAction SilentlyContinue }
    # Restore original Counter-Strike 2.url shortcuts if converted to No-Core-0 .lnk
    $urlManifestRev = Join-Path (Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'cs2_url_backup') 'manifest.json'
    if (Test-Path $urlManifestRev) {
        try {
            $mItems = @(Get-Content -Path $urlManifestRev -Raw | ConvertFrom-Json)
            foreach ($mi in $mItems) {
                if ($mi.NewLnk -and (Test-Path $mi.NewLnk)) { Remove-Item -LiteralPath $mi.NewLnk -Force -ErrorAction SilentlyContinue }
                if ($mi.BackupPath -and (Test-Path $mi.BackupPath) -and $mi.OrigUrl) {
                    Copy-Item -LiteralPath $mi.BackupPath -Destination $mi.OrigUrl -Force -ErrorAction SilentlyContinue
                }
            }
            Write-AppLog "[OK] Restored original Counter-Strike 2.url shortcuts." $LogQueue
        } catch {}
    }
    if ($bak.SteamShortcuts) {
        $wshRev = New-Object -ComObject WScript.Shell
        foreach ($sk in $bak.SteamShortcuts) {
            if ($sk.Path -and (Test-Path $sk.Path)) {
                try {
                    $sc = $wshRev.CreateShortcut($sk.Path)
                    $sc.TargetPath       = [string]$sk.TargetPath
                    $sc.Arguments        = [string]$sk.Arguments
                    $sc.WorkingDirectory = [string]$sk.WorkingDirectory
                    if ($sk.IconLocation) { $sc.IconLocation = [string]$sk.IconLocation }
                    if ($sk.WindowStyle)  { $sc.WindowStyle  = [int]$sk.WindowStyle }
                    $sc.Save()
                } catch {}
            }
        }
        Write-AppLog "[OK] Restored original Steam shortcuts & auto-start." $LogQueue
    }
    if ($bak.Cs2ConfigFiles) {
        $restoredCfgs = 0
        foreach ($cf in $bak.Cs2ConfigFiles) {
            if ($cf.BackupPath -and (Test-Path $cf.BackupPath) -and $cf.OrigPath) {
                Copy-Item -Path $cf.BackupPath -Destination $cf.OrigPath -Force -ErrorAction SilentlyContinue
                $restoredCfgs++
            }
        }
        if ($restoredCfgs -gt 0) { Write-AppLog "[OK] Restored $restoredCfgs original CS2 video/launch config files." $LogQueue }
    }

    # Remove Desktop No-Core-0 shortcut created by WinCS2Lab
    $deskBat = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Launch_Steam_CS2_NoCore0.bat'
    if (Test-Path $deskBat) { Remove-Item -Path $deskBat -Force -ErrorAction SilentlyContinue }

    Write-AppLog "=== Factory Revert Complete (baseline from $($bak.SavedAt))! Reboot once to finish restoring. ===" $LogQueue
    return "[OK] Factory Revert complete! Reboot once to finish restoring."
}

#endregion

#region --- Intelligent 1-Click NVIDIA Auto-Overclock (Native NVML Driver API - Zero Afterburner!) ---

function Clear-AfterburnerAutoStart {
    # Ensures MSI Afterburner & RTSS NEVER stay open and NEVER launch on Windows startup
    Get-Process -Name 'MSIAfterburner','RTSS','RTSSHooksLoader64','EncoderServer','EncoderServer64' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    foreach ($rk in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run')) {
        if (Test-Path $rk) {
            (Get-ItemProperty $rk -ErrorAction SilentlyContinue).PSObject.Properties |
                Where-Object { $_.Name -match 'MSIAfterburner|RTSS|RivaTuner' } | ForEach-Object {
                    Remove-ItemProperty -Path $rk -Name $_.Name -ErrorAction SilentlyContinue
                }
        }
    }
    foreach ($oldT in @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match '^(MSIAfterburner|Apply_RTX.*_OC_AtLogon)$' })) {
        Unregister-ScheduledTask -TaskName $oldT.TaskName -Confirm:$false -ErrorAction SilentlyContinue
    }
}

function Invoke-ApplyNvmlGpuOc {
    param(
        [int]$CoreMHz = 0,
        [int]$MemMHz = 0,
        [int]$PowerLimitPct = 100,
        [switch]$ResetToDefault
    )
    # Direct native NVIDIA driver NVML API (nvml.dll) - ZERO MSI Afterburner, ZERO RTSS, ZERO background polling!
    if (-not ('WinCS2LabNvml' -as [type])) {
        $nvmlCs = @'
using System;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential)]
public struct WinCS2NvmlClockOffset {
    public uint version;
    public int type;      // 0=GRAPHICS, 2=MEM
    public int pstate;    // 0=P0
    public int clockOffsetMHz;
    public int minClockOffsetMHz;
    public int maxClockOffsetMHz;
}

public static class WinCS2LabNvml {
    [DllImport("kernel32.dll", CharSet = CharSet.Ansi)] private static extern IntPtr LoadLibrary(string lpFileName);
    [DllImport("kernel32.dll", CharSet = CharSet.Ansi)] private static extern IntPtr GetProcAddress(IntPtr hModule, string procName);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlInit_v2();
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlShutdown();
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetHandleByIndex_v2(uint index, out IntPtr device);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetPowerManagementDefaultLimit(IntPtr device, out uint defaultLimit);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetPowerManagementLimitConstraints(IntPtr device, out uint minLimit, out uint maxLimit);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceSetPowerManagementLimit(IntPtr device, uint limit);

    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int GetClkOff_t(IntPtr dev, ref WinCS2NvmlClockOffset info);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SetClkOff_t(IntPtr dev, ref WinCS2NvmlClockOffset info);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SetVfOff_t(IntPtr dev, int offset);

    private static int Clamp(int v, int lo, int hi) { return v < lo ? lo : (v > hi ? hi : v); }

    public static string Apply(int coreMhz, int memMhzAb, int plPct, bool resetDefault) {
        IntPtr hMod = LoadLibrary("nvml.dll");
        if (hMod == IntPtr.Zero) hMod = LoadLibrary(@"C:\Program Files\NVIDIA Corporation\NVSMI\nvml.dll");
        if (hMod == IntPtr.Zero) return "NO_NVML";
        int rc = nvmlInit_v2();
        if (rc != 0) return "INIT_FAIL:" + rc;
        try {
            IntPtr dev = IntPtr.Zero;
            rc = nvmlDeviceGetHandleByIndex_v2(0, out dev);
            if (rc != 0 || dev == IntPtr.Zero) return "DEV_FAIL:" + rc;

            // NVML expects effective transfer-rate delta for MEM (= 2x MSI Afterburner MHz)
            int memNvml = memMhzAb * 2;
            string method = "";
            int appliedCore = coreMhz;
            int appliedMemAb = memMhzAb;

            IntPtr pGet = GetProcAddress(hMod, "nvmlDeviceGetClockOffsets");
            IntPtr pSet = GetProcAddress(hMod, "nvmlDeviceSetClockOffsets");
            bool clkOk = false;

            if (pGet != IntPtr.Zero && pSet != IntPtr.Zero) {
                var fGet = (GetClkOff_t)Marshal.GetDelegateForFunctionPointer(pGet, typeof(GetClkOff_t));
                var fSet = (SetClkOff_t)Marshal.GetDelegateForFunctionPointer(pSet, typeof(SetClkOff_t));
                uint ver = (uint)(Marshal.SizeOf(typeof(WinCS2NvmlClockOffset)) | (1 << 24));

                var ci = new WinCS2NvmlClockOffset { version = ver, type = 0, pstate = 0 };
                int rgc = fGet(dev, ref ci);
                if (rgc == 0) {
                    ci.clockOffsetMHz = Clamp(coreMhz, ci.minClockOffsetMHz, ci.maxClockOffsetMHz);
                    int rsc = fSet(dev, ref ci);
                    var mi = new WinCS2NvmlClockOffset { version = ver, type = 2, pstate = 0 };
                    int rgm = fGet(dev, ref mi);
                    int rsm = 0;
                    if (rgm == 0) {
                        mi.clockOffsetMHz = Clamp(memNvml, mi.minClockOffsetMHz, mi.maxClockOffsetMHz);
                        rsm = fSet(dev, ref mi);
                        appliedMemAb = mi.clockOffsetMHz / 2;
                    }
                    if (rsc == 0 && rsm == 0) {
                        appliedCore = ci.clockOffsetMHz;
                        method = "NVML-v1";
                        clkOk = true;
                    }
                }
            }

            if (!clkOk) {
                IntPtr pGpc = GetProcAddress(hMod, "nvmlDeviceSetGpcClkVfOffset");
                IntPtr pMem = GetProcAddress(hMod, "nvmlDeviceSetMemClkVfOffset");
                if (pGpc != IntPtr.Zero && pMem != IntPtr.Zero) {
                    var fGpc = (SetVfOff_t)Marshal.GetDelegateForFunctionPointer(pGpc, typeof(SetVfOff_t));
                    var fMem = (SetVfOff_t)Marshal.GetDelegateForFunctionPointer(pMem, typeof(SetVfOff_t));
                    if (fGpc(dev, coreMhz) == 0 && fMem(dev, memNvml) == 0) {
                        method = "NVML-Legacy";
                        clkOk = true;
                    }
                }
            }

            if (!clkOk) return "UNSUPPORTED";

            string plStr = "Stock";
            uint defPl = 0, minPl = 0, maxPl = 0;
            if ((resetDefault || plPct != 100) && nvmlDeviceGetPowerManagementDefaultLimit(dev, out defPl) == 0 && defPl > 0) {
                uint targetPl = defPl;
                if (!resetDefault && plPct != 100) {
                    targetPl = (uint)Math.Round(defPl * (plPct / 100.0));
                }
                if (nvmlDeviceGetPowerManagementLimitConstraints(dev, out minPl, out maxPl) == 0 && maxPl >= minPl && maxPl > 0) {
                    if (targetPl < minPl) targetPl = minPl;
                    if (targetPl > maxPl) targetPl = maxPl;
                }
                if (nvmlDeviceSetPowerManagementLimit(dev, targetPl) == 0) {
                    plStr = (targetPl / 1000.0).ToString("0") + "W";
                }
            }
            return "OK|" + method + "|" + appliedCore + "|" + appliedMemAb + "|" + plStr;
        } finally {
            nvmlShutdown();
        }
    }
}
'@
        try { Add-Type -TypeDefinition $nvmlCs -ErrorAction Stop } catch {}
    }
    if (-not ('WinCS2LabNvml' -as [type])) {
        return [PSCustomObject]@{ Success = $false; Raw = 'TYPE_FAIL' }
    }
    $raw = [WinCS2LabNvml]::Apply($CoreMHz, $MemMHz, $PowerLimitPct, [bool]$ResetToDefault)
    if ($raw -like 'OK|*') {
        $p = $raw -split '\|'
        return [PSCustomObject]@{ Success = $true; Method = $p[1]; CoreMHz = [int]$p[2]; MemMHz = [int]$p[3]; PowerW = $p[4]; Raw = $raw }
    }
    return [PSCustomObject]@{ Success = $false; Raw = $raw }
}

function Invoke-SmartNvidiaOverclockAction {
    param(
        [bool]$PersistAtLogon = $true,
        [object]$LogQueue = $null
    )
    if (-not (Test-IsAdmin)) {
        Write-AppLog "[ADMIN REQUIRED] Reopen PowerShell as Administrator to apply GPU OC." $LogQueue
        return "[ADMIN REQUIRED] Run PowerShell as Administrator."
    }

    $gpu = Get-NvidiaGpuInfo
    if (-not $gpu.IsNvidia) {
        $msg = "[SKIPPED] Detected $($gpu.Vendor) GPU ($($gpu.Name)). Intelligent Auto-OC supports modern NVIDIA GPUs only (AMD/Intel safely avoided)."
        Write-AppLog $msg $LogQueue
        return $msg
    }

    $prof = $gpu.OcProfile
    Write-AppLog "=== Smart Native NVIDIA Auto-OC: $($gpu.Name) ===" $LogQueue
    Write-AppLog "Matched Profile [$($prof.MatchedModel)]: +$($prof.CoreMHz) MHz Core | +$($prof.MemMHz) MHz Mem | $($prof.PowerLimit)% PL (Stock Voltage)" $LogQueue
    Write-AppLog "Note: $($prof.Note)" $LogQueue

    # Always lock original pre-tool baseline before applying GPU OC if not already captured
    $null = Save-BaselineOnce -LogQueue $LogQueue

    # Always ensure MSI Afterburner & RTSS are NOT running and NEVER auto-start with Windows
    Clear-AfterburnerAutoStart

    # Always remove any legacy user-writable OC task/script before registering the admin-protected task
    $null = Invoke-RemediateLegacyUnsafeOcTasks -LogQueue $LogQueue

    $pathsOc  = Get-WinCS2LabPaths
    $taskName = 'WinCS2Lab_Apply_GPU_OC_AtLogon'
    $logonPs1 = $pathsOc.ProtectedOcScript

    # 1. PRIMARY ENGINE: Direct Native NVIDIA Driver NVML API (ZERO MSI Afterburner install, ZERO tray app, ZERO startup flash!)
    $nvRes = Invoke-ApplyNvmlGpuOc -CoreMHz ([int]$prof.CoreMHz) -MemMHz ([int]$prof.MemMHz) -PowerLimitPct ([int]$prof.PowerLimit)
    if ($nvRes.Success) {
        Write-AppLog "[OK] Applied natively via NVIDIA Driver ($($nvRes.Method)): +$($nvRes.CoreMHz) MHz Core | +$($nvRes.MemMHz) MHz Mem | PL $($nvRes.PowerW) (Zero MSI Afterburner needed!)." $LogQueue

        if ($PersistAtLogon) {
            $nvBootCs = @'
using System;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential)]
public struct WinCS2BootClkOff { public uint version; public int type; public int pstate; public int clockOffsetMHz; public int minClockOffsetMHz; public int maxClockOffsetMHz; }
public static class WinCS2BootNvml {
    [DllImport("kernel32.dll", CharSet = CharSet.Ansi)] private static extern IntPtr LoadLibrary(string lp);
    [DllImport("kernel32.dll", CharSet = CharSet.Ansi)] private static extern IntPtr GetProcAddress(IntPtr h, string n);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlInit_v2();
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlShutdown();
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetHandleByIndex_v2(uint i, out IntPtr d);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetPowerManagementDefaultLimit(IntPtr d, out uint dl);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetPowerManagementLimitConstraints(IntPtr d, out uint mn, out uint mx);
    [DllImport("nvml.dll", CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceSetPowerManagementLimit(IntPtr d, uint l);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int GetClk_t(IntPtr d, ref WinCS2BootClkOff c);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SetClk_t(IntPtr d, ref WinCS2BootClkOff c);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SetVf_t(IntPtr d, int o);
    private static int Cl(int v, int a, int b) { return v < a ? a : (v > b ? b : v); }
    public static void Run(int core, int memAb, int plPct) {
        IntPtr h = LoadLibrary("nvml.dll");
        if (h == IntPtr.Zero) h = LoadLibrary(@"C:\Program Files\NVIDIA Corporation\NVSMI\nvml.dll");
        if (h == IntPtr.Zero || nvmlInit_v2() != 0) return;
        try {
            IntPtr d; if (nvmlDeviceGetHandleByIndex_v2(0, out d) != 0) return;
            int memNv = memAb * 2; bool ok = false;
            IntPtr pg = GetProcAddress(h, "nvmlDeviceGetClockOffsets"), ps = GetProcAddress(h, "nvmlDeviceSetClockOffsets");
            if (pg != IntPtr.Zero && ps != IntPtr.Zero) {
                var fg = (GetClk_t)Marshal.GetDelegateForFunctionPointer(pg, typeof(GetClk_t));
                var fs = (SetClk_t)Marshal.GetDelegateForFunctionPointer(ps, typeof(SetClk_t));
                uint v = (uint)(Marshal.SizeOf(typeof(WinCS2BootClkOff)) | (1 << 24));
                var c = new WinCS2BootClkOff { version = v, type = 0, pstate = 0 };
                if (fg(d, ref c) == 0) {
                    c.clockOffsetMHz = Cl(core, c.minClockOffsetMHz, c.maxClockOffsetMHz);
                    int r1 = fs(d, ref c);
                    var m = new WinCS2BootClkOff { version = v, type = 2, pstate = 0 };
                    int r2 = 0;
                    if (fg(d, ref m) == 0) { m.clockOffsetMHz = Cl(memNv, m.minClockOffsetMHz, m.maxClockOffsetMHz); r2 = fs(d, ref m); }
                    if (r1 == 0 && r2 == 0) ok = true;
                }
            }
            if (!ok) {
                IntPtr p1 = GetProcAddress(h, "nvmlDeviceSetGpcClkVfOffset"), p2 = GetProcAddress(h, "nvmlDeviceSetMemClkVfOffset");
                if (p1 != IntPtr.Zero && p2 != IntPtr.Zero) {
                    ((SetVf_t)Marshal.GetDelegateForFunctionPointer(p1, typeof(SetVf_t)))(d, core);
                    ((SetVf_t)Marshal.GetDelegateForFunctionPointer(p2, typeof(SetVf_t)))(d, memNv);
                }
            }
            uint defPl, minPl, maxPl;
            if (plPct != 100 && nvmlDeviceGetPowerManagementDefaultLimit(d, out defPl) == 0 && defPl > 0) {
                uint tPl = (uint)Math.Round(defPl * (plPct / 100.0));
                if (nvmlDeviceGetPowerManagementLimitConstraints(d, out minPl, out maxPl) == 0 && maxPl >= minPl && maxPl > 0) {
                    if (tPl < minPl) tPl = minPl; if (tPl > maxPl) tPl = maxPl;
                }
                nvmlDeviceSetPowerManagementLimit(d, tPl);
            }
        } finally { nvmlShutdown(); }
    }
}
'@
            $sq = [char]39
            $nvScript = "`$ErrorActionPreference = 'SilentlyContinue'`r`nStart-Sleep -Seconds 6`r`nAdd-Type -TypeDefinition @" + $sq + "`r`n" + $nvBootCs + "`r`n" + $sq + "@`r`n[WinCS2BootNvml]::Run($([int]$prof.CoreMHz), $([int]$prof.MemMHz), $([int]$prof.PowerLimit))`r`n"
            $logonPs1 = Write-WinCS2LabProtectedOcScript -Content $nvScript
            $action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$logonPs1`""
            $trigBoot  = New-ScheduledTaskTrigger -AtStartup
            $trigLogon = New-ScheduledTaskTrigger -AtLogOn
            # SYSTEM is required: NVML clock/power writes need elevation, and AtStartup runs before any interactive logon.
            $principal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
            $isLapOc   = (Get-PlatformPowerProfile).IsLaptop
            $settings  = if ($isLapOc) {
                New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 1)
            } else {
                New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 1)
            }
            Register-ScheduledTask -TaskName $taskName -Action $action -Trigger @($trigBoot, $trigLogon) -Principal $principal -Settings $settings -Force | Out-Null
            Write-AppLog "[OK] Registered admin-locked SYSTEM startup task '$taskName' -> $logonPs1 (persistent across reboots via native NVML; zero user write access)." $LogQueue
        }

        $after = Get-NvidiaGpuInfo
        Write-AppLog "[LIVE] $($after.Name): Core=$($after.LiveCoreMHz) (Max $($after.LiveMaxCoreMHz)) | Mem=$($after.LiveMemMHz) | PL=$($after.LivePowerLimitW) | Temp=$($after.LiveTempC) | Engine=Native NVML (0% overhead)" $LogQueue
        return "[OK] Native NVIDIA Auto-OC active (+$($nvRes.CoreMHz) Core / +$($nvRes.MemMHz) Mem / $($nvRes.PowerW)) & persistent at boot (Zero Afterburner)!"
    }

    # 2. LEGACY FALLBACK (pre-Turing / older driver where NVML clock offsets return unsupported): silent Afterburner apply-and-kill
    Write-AppLog "[INFO] Native NVML offset returned '$($nvRes.Raw)' on this driver - using silent Afterburner apply-and-close fallback..." $LogQueue
    $abExe = Get-AfterburnerExePath
    if (-not $abExe) {
        $wgPath = $null
        $wg = Get-Command 'winget' -ErrorAction SilentlyContinue
        if ($wg) { $wgPath = $wg.Source }
        elseif (Test-Path (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe')) {
            $wgPath = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        }
        if (-not $wgPath) {
            $msg = "[ERROR] Driver requires MSI Afterburner fallback and winget was not found. Update your NVIDIA driver (R555+) for native zero-Afterburner Auto-OC."
            Write-AppLog $msg $LogQueue
            return $msg
        }
        $pkgOrder = if ($prof.WingetId -eq 'Guru3D.Afterburner.Beta') { @('Guru3D.Afterburner.Beta', 'Guru3D.Afterburner') } else { @('Guru3D.Afterburner', 'Guru3D.Afterburner.Beta') }
        foreach ($pkgId in $pkgOrder) {
            $proc = Start-Process -FilePath $wgPath -ArgumentList "install --id $pkgId --silent --accept-package-agreements --accept-source-agreements --disable-interactivity" -Wait -PassThru -WindowStyle Hidden
            Start-Sleep -Seconds 2
            Clear-AfterburnerAutoStart
            $abExe = Get-AfterburnerExePath
            if ($abExe) { break }
        }
        if (-not $abExe) {
            $msg = "[ERROR] Update your NVIDIA driver (R555+) for native zero-Afterburner Auto-OC."
            Write-AppLog $msg $LogQueue
            return $msg
        }
    }

    $abDir   = Split-Path $abExe -Parent
    $profDir = Join-Path $abDir 'Profiles'
    if (-not (Test-Path $profDir)) { New-Item -Path $profDir -ItemType Directory -Force | Out-Null }
    $cfgName = $gpu.ProfileFileName
    if (-not $cfgName) {
        Start-Process -FilePath $abExe -ArgumentList '-m' -WindowStyle Hidden
        Start-Sleep -Seconds 5
        Clear-AfterburnerAutoStart
        $foundCfg = Get-ChildItem -Path $profDir -Filter 'VEN_10DE*.cfg' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($foundCfg) { $cfgName = $foundCfg.Name }
    }
    if (-not $cfgName) { return "[ERROR] Could not resolve PCI profile filename for $($gpu.Name)." }

    $cfgContent = "[Startup]`r`nFormat=2`r`nPowerLimit=`r`nCoreClkBoost=`r`nMemClkBoost=`r`n[Profile1]`r`nFormat=2`r`nPowerLimit=$([int]$prof.PowerLimit)`r`nCoreClkBoost=$([int]$prof.CoreMHz * 1000)`r`nMemClkBoost=$([int]$prof.MemMHz * 1000)`r`n[Profile2]`r`nFormat=2`r`nPowerLimit=100`r`nCoreClkBoost=0`r`nMemClkBoost=0`r`n"
    Set-Content -Path (Join-Path $profDir $cfgName) -Value $cfgContent -Encoding ASCII -Force
    Start-Process -FilePath $abExe -ArgumentList '-Profile1 -m' -WindowStyle Hidden
    Start-Sleep -Seconds 6
    Clear-AfterburnerAutoStart
    if ($PersistAtLogon) {
        $abSafeDir = ($abExe -like "$env:ProgramFiles\*") -or ($abExe -like "${env:ProgramFiles(x86)}\*")
        if ($abSafeDir) {
            $logonBody = "`$ErrorActionPreference='SilentlyContinue'; Start-Sleep -Seconds 5; if(Test-Path -LiteralPath '$abExe'){ Start-Process -FilePath '$abExe' -ArgumentList '-Profile1 -m' -WindowStyle Hidden; Start-Sleep -Seconds 6; Get-Process MSIAfterburner,RTSS | Stop-Process -Force }"
            $logonPs1 = Write-WinCS2LabProtectedOcScript -Content $logonBody
            $action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$logonPs1`""
            $trigger   = New-ScheduledTaskTrigger -AtLogOn
            $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
            $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
            Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
            Write-AppLog "[OK] Registered admin-locked elevated logon task '$taskName' -> $logonPs1 (Afterburner fallback; zero user write access)." $LogQueue
        } else {
            Write-AppLog "[SECURITY] Skipped elevated logon task for Afterburner because '$abExe' is outside Program Files." $LogQueue
        }
    }
    return "[OK] Applied +$($prof.CoreMHz) Core / +$($prof.MemMHz) Mem / $($prof.PowerLimit)% PL on $($prof.MatchedModel) (Afterburner closed & auto-start removed)!"
}

function Invoke-RevertNvidiaOverclockAction {
    param([object]$LogQueue = $null, [switch]$QuietIfMissing)
    $pathsRv   = Get-WinCS2LabPaths
    $taskName  = 'WinCS2Lab_Apply_GPU_OC_AtLogon'
    $legacyPs1 = $pathsRv.LegacyOcScript
    $hasOcFile = (Test-Path -LiteralPath $pathsRv.ProtectedOcScript) -or (Test-Path -LiteralPath $legacyPs1)
    $hasOcTask = [bool](Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue)
    $gpuCheck = Get-NvidiaGpuInfo
    # Cross-vendor safety guard: NEVER touch MSI Afterburner on AMD/Intel PCs unless our own OC task exists!
    if (-not $gpuCheck.IsNvidia -and -not $hasOcTask -and -not $hasOcFile) {
        if (-not $QuietIfMissing) { Write-AppLog "[SKIP] Non-NVIDIA GPU ($($gpuCheck.Vendor)) - skipped NVIDIA OC revert." $LogQueue }
        return "[INFO] Non-NVIDIA GPU; nothing to revert."
    }
    $null = Invoke-RemediateLegacyUnsafeOcTasks -LogQueue $LogQueue
    if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
        Write-AppLog "[OK] Removed persistent GPU OC startup task '$taskName'." $LogQueue
    }
    foreach ($ocFile in @($pathsRv.ProtectedOcScript, $legacyPs1)) {
        if (Test-Path -LiteralPath $ocFile) { Remove-Item -LiteralPath $ocFile -Force -ErrorAction SilentlyContinue }
    }
    if ((Test-Path -LiteralPath $pathsRv.ProtectedDir) -and -not (Get-ChildItem -LiteralPath $pathsRv.ProtectedDir -Force -ErrorAction SilentlyContinue)) {
        Remove-Item -LiteralPath $pathsRv.ProtectedDir -Force -ErrorAction SilentlyContinue
    }
    Clear-AfterburnerAutoStart

    if (-not $gpuCheck.IsNvidia) { return "[OK] Removed legacy OC task." }

    $nvReset = Invoke-ApplyNvmlGpuOc -CoreMHz 0 -MemMHz 0 -PowerLimitPct 100 -ResetToDefault
    if ($nvReset.Success) {
        Write-AppLog "[OK] Reverted NVIDIA GPU to 100% Stock clocks (+0/+0, PL $($nvReset.PowerW)) natively via NVML." $LogQueue
        return "[OK] Reverted GPU to 100% Stock!"
    }
    $abExe = Get-AfterburnerExePath
    if (-not $abExe) {
        if (-not $QuietIfMissing) { Write-AppLog "[INFO] GPU is already at 100% Stock." $LogQueue }
        return "[INFO] GPU already at stock."
    }
    Start-Process -FilePath $abExe -ArgumentList '-Profile2 -m' -WindowStyle Hidden
    Start-Sleep -Seconds 5
    Clear-AfterburnerAutoStart
    Write-AppLog "[OK] Reverted NVIDIA GPU to 100% Stock clocks & closed Afterburner." $LogQueue
    return "[OK] Reverted GPU to 100% Stock!"
}

#endregion

#region --- Match-Day Utilities (No-Core-0 Steam, Match Mode, Shader Cache Clean) ---

function Invoke-LaunchSteamNoCore0Action([object]$LogQueue = $null) {
    $cs2 = Get-SteamAndCs2Paths
    if (-not $cs2.SteamExe) {
        Write-AppLog "[ERROR] Steam installation not found." $LogQueue
        return "[ERROR] Steam not found."
    }
    $topo = Get-CpuTopologyInfo
    $threads = if ($topo.LogicalProcessors -gt 0) { $topo.LogicalProcessors } else { [Environment]::ProcessorCount }
    $core0Mask = if ($topo.Core0Mask -gt 0) { [uint64]$topo.Core0Mask } else { [uint64]3 }
    $c0Lbl = if ($topo.Core0ThreadCount -eq 1) { 'CPU 0' } else { 'CPUs 0 & 1' }
    # Disable Core 0 (topology-aware: CPU 0 on Arrow Lake/non-SMT, CPUs 0 & 1 on SMT/HT) on systems with >= 8 logical threads
    $mask = if ($threads -ge 8) {
        $all = if ($threads -ge 64) { [uint64]::MaxValue } else { ([uint64]1 -shl $threads) - 1 }
        $all -band ([uint64]::MaxValue - $core0Mask)
    } else {
        ([uint64]1 -shl $threads) - 1
    }
    $maskHex = ('{0:X}' -f $mask)
    Write-AppLog "Launching Steam cleanly with affinity 0x$maskHex ($c0Lbl freed for OS/DPC)..." $LogQueue
    if (Get-Process -Name 'steam','steamwebhelper' -ErrorAction SilentlyContinue) {
        Get-Process -Name 'steam','steamwebhelper' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'cmd.exe'
    $psi.Arguments = "/c start `"`" /affinity $maskHex `"$($cs2.SteamExe)`""
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    [System.Diagnostics.Process]::Start($psi) | Out-Null

    # Also save a convenient 1-click desktop launcher so the user can launch Steam No-Core-0 daily
    $deskBat = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Launch_Steam_CS2_NoCore0.bat'
    $batBody = "@echo off`r`ntaskkill /F /IM steam.exe /T >nul 2>&1`r`ntimeout /t 2 /nobreak >nul`r`nstart `"`" /affinity $maskHex `"$($cs2.SteamExe)`"`r`n"
    try { Set-Content -Path $deskBat -Value $batBody -Encoding ASCII -Force -ErrorAction SilentlyContinue } catch {}
    Write-AppLog "[OK] Steam launched with affinity 0x$maskHex & saved Desktop shortcut: Launch_Steam_CS2_NoCore0.bat" $LogQueue
    return "[OK] Steam restarted with affinity 0x$maskHex (Desktop shortcut saved)."
}

function Invoke-MatchModeAction([object]$LogQueue = $null) {
    $os1 = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $beforeMB = if ($os1) { [math]::Round($os1.FreePhysicalMemory / 1024, 0) } else { 0 }

    $browsers = @('msedge', 'msedgewebview2', 'MicrosoftEdgeUpdate', 'chrome', 'brave', 'opera', 'HWiNFO64', 'HWiNFO32', 'MSIAfterburner', 'RTSS', 'OpenHardwareMonitor', 'LibreHardwareMonitor', 'Overwolf')
    foreach ($bn in @('msedge', 'chrome', 'brave', 'opera', 'HWiNFO64', 'MSIAfterburner', 'Overwolf')) {
        Get-Process -Name $bn -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    }
    Start-Sleep -Milliseconds 700
    $closed = @()
    foreach ($bn in $browsers) {
        $ps = @(Get-Process -Name $bn -ErrorAction SilentlyContinue)
        if ($ps.Count -gt 0) {
            $ps | Stop-Process -Force -ErrorAction SilentlyContinue
            $closed += "$bn ($($ps.Count))"
        }
    }

    if (-not ('WinCS2LabMemTrim' -as [type])) {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class WinCS2LabMemTrim {
    [DllImport("psapi.dll")]
    public static extern bool EmptyWorkingSet(IntPtr hProcess);
}
"@ -ErrorAction SilentlyContinue
    }
    $keep = @('cs2','steam','steamservice','faceitclient','faceitservice','FACEIT','vgc','vgtray','csrss','MsMpEng','SecurityHealthService','NisSrv','amd3dvcacheSvc','ts3client_win64','Discord','audiodg','dwm','powershell','pwsh','WindowsTerminal','conhost')
    $trimmed = 0
    if ('WinCS2LabMemTrim' -as [type]) {
        Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -notin $keep -and $_.Handle -ne $null } | ForEach-Object {
            try { if ([WinCS2LabMemTrim]::EmptyWorkingSet($_.Handle)) { $trimmed++ } } catch {}
        }
    }
    Start-Sleep -Milliseconds 400
    $os2 = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $afterMB = if ($os2) { [math]::Round($os2.FreePhysicalMemory / 1024, 0) } else { 0 }
    $freedMB = [math]::Max(0, $afterMB - $beforeMB)
    Write-AppLog "[MATCH MODE] Closed: $(if ($closed.Count -gt 0) { $closed -join ', ' } else { 'None' }) | Trimmed $trimmed idle processes | Free RAM: ${afterMB} MB (+${freedMB} MB)" $LogQueue
    return "[OK] Match Mode ready! Free RAM: ${afterMB} MB (+${freedMB} MB freed)."
}

function Invoke-CleanCachesAction([object]$LogQueue = $null) {
    $cs2Paths = Get-SteamAndCs2Paths
    $targets = @(
        @{ Name = 'DirectX D3DSCache';      Path = "$env:LOCALAPPDATA\D3DSCache" },
        @{ Name = 'DirectX LocalLow Cache'; Path = "$env:USERPROFILE\AppData\LocalLow\D3DSCache" },
        @{ Name = 'NVIDIA DXCache';         Path = "$env:LOCALAPPDATA\NVIDIA\DXCache" },
        @{ Name = 'NVIDIA GLCache';         Path = "$env:LOCALAPPDATA\NVIDIA\GLCache" },
        @{ Name = 'NVIDIA LocalLow DX';     Path = "$env:USERPROFILE\AppData\LocalLow\NVIDIA\PerDriverVersion\DXCache" },
        @{ Name = 'NVIDIA LocalLow GL';     Path = "$env:USERPROFILE\AppData\LocalLow\NVIDIA\PerDriverVersion\GLCache" },
        @{ Name = 'NVIDIA NV_Cache';        Path = "$env:PROGRAMDATA\NVIDIA Corporation\NV_Cache" },
        @{ Name = 'NVIDIA Local NV_Cache';  Path = "$env:LOCALAPPDATA\NVIDIA Corporation\NV_Cache" },
        @{ Name = 'AMD DxCache';            Path = "$env:LOCALAPPDATA\AMD\DxCache" },
        @{ Name = 'AMD DxcCache';           Path = "$env:LOCALAPPDATA\AMD\DxcCache" },
        @{ Name = 'AMD Dx9Cache';           Path = "$env:LOCALAPPDATA\AMD\Dx9Cache" },
        @{ Name = 'AMD GLCache';            Path = "$env:LOCALAPPDATA\AMD\GLCache" },
        @{ Name = 'AMD OglCache';           Path = "$env:LOCALAPPDATA\AMD\OglCache" },
        @{ Name = 'AMD VkCache';            Path = "$env:LOCALAPPDATA\AMD\VkCache" },
        @{ Name = 'AMD LocalLow DxCache';   Path = "$env:USERPROFILE\AppData\LocalLow\AMD\DxCache" },
        @{ Name = 'AMD LocalLow DxcCache';  Path = "$env:USERPROFILE\AppData\LocalLow\AMD\DxcCache" },
        @{ Name = 'AMD LocalLow GLCache';   Path = "$env:USERPROFILE\AppData\LocalLow\AMD\GLCache" },
        @{ Name = 'AMD LocalLow VkCache';   Path = "$env:USERPROFILE\AppData\LocalLow\AMD\VkCache" },
        @{ Name = 'Intel Local Shader';     Path = "$env:LOCALAPPDATA\Intel\ShaderCache" },
        @{ Name = 'Intel Local DXCache';    Path = "$env:LOCALAPPDATA\Intel\DXCache" },
        @{ Name = 'Intel ShaderCache';      Path = "$env:USERPROFILE\AppData\LocalLow\Intel\ShaderCache" },
        @{ Name = 'Intel LocalLow DXCache'; Path = "$env:USERPROFILE\AppData\LocalLow\Intel\DXCache" },
        @{ Name = 'Intel LocalLow GLCache'; Path = "$env:USERPROFILE\AppData\LocalLow\Intel\GLCache" },
        @{ Name = 'Intel LocalLow VkCache'; Path = "$env:USERPROFILE\AppData\LocalLow\Intel\VkCache" },
        @{ Name = 'Windows User Temp';      Path = "$env:TEMP" },
        @{ Name = 'CrashDumps';             Path = "$env:LOCALAPPDATA\CrashDumps" }
    )
    if ($cs2Paths.SteamDir) {
        $targets += @{ Name = 'Steam CS2 Shaders'; Path = (Join-Path $cs2Paths.SteamDir 'steamapps\shadercache\730') }
    }
    if ($cs2Paths.Cs2Dir) {
        $libRoot = Split-Path (Split-Path $cs2Paths.Cs2Dir -Parent) -Parent
        $libShader = Join-Path $libRoot 'shadercache\730'
        if ($libShader -and (-not $cs2Paths.SteamDir -or $libShader -ine (Join-Path $cs2Paths.SteamDir 'steamapps\shadercache\730'))) {
            $targets += @{ Name = 'CS2 Lib Shaders'; Path = $libShader }
        }
    }
    $totalMB = 0.0
    foreach ($t in $targets) {
        if (-not $t.Path -or -not (Test-Path $t.Path)) { continue }
        $files = @(Get-ChildItem -Path $t.Path -Recurse -File -Force -ErrorAction SilentlyContinue)
        $before = ($files | Measure-Object Length -Sum).Sum
        if (-not $before) { $before = 0 }
        foreach ($f in $files) { try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop } catch {} }
        $after = (Get-ChildItem -Path $t.Path -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        if (-not $after) { $after = 0 }
        $freed = [math]::Round([math]::Max(0, ($before - $after) / 1MB), 1)
        $totalMB += $freed
        if ($before -gt 0) {
            Write-AppLog ("  Cleared {0,-22}: {1:N1} MB freed" -f $t.Name, $freed) $LogQueue
        }
    }
    Write-AppLog ("[OK] Total DirectX, GPU & CS2 Shader Cache Freed: {0:N1} MB (Steam & CS2 configs untouched)." -f $totalMB) $LogQueue
    return ("[OK] Freed {0:N1} MB of DirectX, GPU & CS2 shader caches." -f $totalMB)
}

#endregion

#region --- Dark-Mode WPF Visual Dashboard (v3.0 Studio Edition) ---

$script:WpfXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinCS2Lab v3.0 - Universal Windows 11 CS2 Optimizer, Privacy &amp; Native NVIDIA Auto-OC"
        Width="1280" Height="860" MinWidth="1120" MinHeight="740"
        WindowStartupLocation="CenterScreen"
        SnapsToDevicePixels="True" UseLayoutRounding="True"
        Background="#09090B" Foreground="#F4F4F5" FontFamily="Segoe UI">
    <Window.Resources>
        <!-- Custom Dark-Mode Slim Rounded ScrollBar (Zero Classic White Windows Chrome) -->
        <Style x:Key="ScrollTrackBtn" TargetType="RepeatButton">
            <Setter Property="OverridesDefaultStyle" Value="True"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Focusable" Value="False"/>
            <Setter Property="IsTabStop" Value="False"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RepeatButton">
                        <Rectangle Fill="Transparent"/>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style x:Key="ScrollThumbStyle" TargetType="Thumb">
            <Setter Property="OverridesDefaultStyle" Value="True"/>
            <Setter Property="IsTabStop" Value="False"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Thumb">
                        <Border x:Name="ThumbBd" Background="#2E2E3A" CornerRadius="3.5" Margin="1,2"/>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="ThumbBd" Property="Background" Value="#4B4B5E"/>
                            </Trigger>
                            <Trigger Property="IsDragging" Value="True">
                                <Setter TargetName="ThumbBd" Property="Background" Value="#6366F1"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style x:Key="ScrollThumbHorizStyle" TargetType="Thumb">
            <Setter Property="OverridesDefaultStyle" Value="True"/>
            <Setter Property="IsTabStop" Value="False"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Thumb">
                        <Border x:Name="ThumbBd" Background="#2E2E3A" CornerRadius="3.5" Margin="2,1"/>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="ThumbBd" Property="Background" Value="#4B4B5E"/>
                            </Trigger>
                            <Trigger Property="IsDragging" Value="True">
                                <Setter TargetName="ThumbBd" Property="Background" Value="#6366F1"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style TargetType="ScrollBar">
            <Setter Property="OverridesDefaultStyle" Value="True"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Width" Value="7"/>
            <Setter Property="MinWidth" Value="7"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Grid Background="Transparent">
                            <Track x:Name="PART_Track" IsDirectionReversed="True">
                                <Track.DecreaseRepeatButton>
                                    <RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageUpCommand"/>
                                </Track.DecreaseRepeatButton>
                                <Track.Thumb>
                                    <Thumb Style="{StaticResource ScrollThumbStyle}"/>
                                </Track.Thumb>
                                <Track.IncreaseRepeatButton>
                                    <RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageDownCommand"/>
                                </Track.IncreaseRepeatButton>
                            </Track>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
            <Style.Triggers>
                <Trigger Property="Orientation" Value="Horizontal">
                    <Setter Property="Width" Value="Auto"/>
                    <Setter Property="MinWidth" Value="0"/>
                    <Setter Property="Height" Value="7"/>
                    <Setter Property="MinHeight" Value="7"/>
                    <Setter Property="Template">
                        <Setter.Value>
                            <ControlTemplate TargetType="ScrollBar">
                                <Grid Background="Transparent">
                                    <Track x:Name="PART_Track" IsDirectionReversed="False">
                                        <Track.DecreaseRepeatButton>
                                            <RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageLeftCommand"/>
                                        </Track.DecreaseRepeatButton>
                                        <Track.Thumb>
                                            <Thumb Style="{StaticResource ScrollThumbHorizStyle}"/>
                                        </Track.Thumb>
                                        <Track.IncreaseRepeatButton>
                                            <RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageRightCommand"/>
                                        </Track.IncreaseRepeatButton>
                                    </Track>
                                </Grid>
                            </ControlTemplate>
                        </Setter.Value>
                    </Setter>
                </Trigger>
            </Style.Triggers>
        </Style>

        <Style x:Key="Card" TargetType="Border">
            <Setter Property="Background" Value="#111116"/>
            <Setter Property="BorderBrush" Value="#27272A"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="CornerRadius" Value="12"/>
            <Setter Property="Padding" Value="14,11"/>
        </Style>
        <Style x:Key="AuditItemStyle" TargetType="ListBoxItem">
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="Padding" Value="0"/>
            <Setter Property="Margin" Value="0"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ListBoxItem">
                        <Border x:Name="itemBd" Background="{TemplateBinding Background}" Padding="0">
                            <ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="itemBd" Property="Background" Value="#13131B"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="itemBd" Property="Background" Value="#171723"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style x:Key="ActionBtn" TargetType="Button">
            <Setter Property="Background" Value="#18181B"/>
            <Setter Property="Foreground" Value="#F4F4F5"/>
            <Setter Property="BorderBrush" Value="#3F3F46"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="12,8"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                              VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Opacity" Value="0.88"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Opacity" Value="0.40"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style x:Key="HeroBtn" TargetType="Button" BasedOn="{StaticResource ActionBtn}">
            <Setter Property="Background" Value="#6366F1"/>
            <Setter Property="BorderBrush" Value="#818CF8"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="Padding" Value="18,0"/>
        </Style>
        <Style x:Key="NvidiaBtn" TargetType="Button" BasedOn="{StaticResource ActionBtn}">
            <Setter Property="Background" Value="#065F46"/>
            <Setter Property="BorderBrush" Value="#10B981"/>
            <Setter Property="Foreground" Value="#ECFDF5"/>
        </Style>
        <Style x:Key="TileBtn" TargetType="Button" BasedOn="{StaticResource ActionBtn}">
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
            <Setter Property="Padding" Value="12,7"/>
            <Setter Property="Height" Value="52"/>
        </Style>
    </Window.Resources>

    <Grid Margin="16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- ROW 0: Unified Top Hero Command Deck (Brand + Live Readiness Ring Gauge + Primary Action Cluster) -->
        <Border Grid.Row="0" x:Name="HeroCommandDeck" Style="{StaticResource Card}" Padding="16,12" Margin="0,0,0,12">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>

                <!-- Left: Identity, Trust Badges, Language Switch & OS/CS2 Line -->
                <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,14,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border Width="28" Height="28" CornerRadius="7" Margin="0,0,9,0" VerticalAlignment="Center">
                            <Border.Background>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                    <GradientStop Color="#6366F1" Offset="0"/>
                                    <GradientStop Color="#10B981" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.Background>
                            <TextBlock Text="CS" FontFamily="Consolas" FontSize="12" FontWeight="ExtraBold" Foreground="#09090B" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <TextBlock Text="WinCS2Lab" FontSize="20" FontWeight="Bold" Foreground="#F4F4F5" VerticalAlignment="Center"/>
                        <Border Background="#1E1B4B" BorderBrush="#4338CA" BorderThickness="1" CornerRadius="9" Padding="7,1.5" Margin="8,0,8,0" VerticalAlignment="Center">
                            <TextBlock Text="v3.0" FontFamily="Consolas" FontSize="10.5" FontWeight="Bold" Foreground="#A5B4FC"/>
                        </Border>
                        <Border x:Name="AdminBadge" Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="6" Padding="7,2" Margin="0,0,6,0" VerticalAlignment="Center">
                            <TextBlock x:Name="AdminBadgeText" Text="CHECKING..." FontSize="10" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                        <Border Background="#14141A" BorderBrush="#27272A" BorderThickness="1" CornerRadius="6" Padding="7,2" Margin="0,0,6,0" VerticalAlignment="Center">
                            <TextBlock x:Name="LblSafeBadge" Text="FACEIT | VAC | VANGUARD" FontSize="10" FontWeight="SemiBold" Foreground="#A1A1AA"/>
                        </Border>
                        <Border Background="#0A0A0D" BorderBrush="#27272A" BorderThickness="1" CornerRadius="6" Padding="2" VerticalAlignment="Center">
                            <StackPanel Orientation="Horizontal">
                                <Button x:Name="BtnLangEn" Content="EN" Style="{StaticResource ActionBtn}" Padding="6,1" FontSize="9.5" BorderThickness="0"/>
                                <Button x:Name="BtnLangEs" Content="ES" Style="{StaticResource ActionBtn}" Padding="6,1" FontSize="9.5" BorderThickness="0"/>
                            </StackPanel>
                        </Border>
                    </StackPanel>

                    <Grid Margin="0,7,0,0">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="*"/>
                        </Grid.ColumnDefinitions>
                        <TextBlock Grid.Column="0" Text="OS: " Foreground="#71717A" FontSize="11"/>
                        <TextBlock Grid.Column="1" x:Name="TxtOs" Text="Detecting..." Foreground="#D4D4D8" FontSize="11" Margin="0,0,14,0" MaxWidth="220" TextTrimming="CharacterEllipsis"/>
                        <TextBlock Grid.Column="2" Text="CS2: " Foreground="#71717A" FontSize="11"/>
                        <TextBlock Grid.Column="3" x:Name="TxtCs2Path" Text="Scanning Steam libraries..." Foreground="#818CF8" FontWeight="SemiBold" FontSize="11" TextTrimming="CharacterEllipsis"/>
                    </Grid>
                </StackPanel>

                <!-- Right: Circular Readiness Ring Gauge + Primary Action Cluster -->
                <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                    <!-- 68x68 Circular Readiness Ring Gauge -->
                    <Grid Width="68" Height="68" VerticalAlignment="Center">
                        <Ellipse Width="68" Height="68" Stroke="#1F1F28" StrokeThickness="6"/>
                        <Path x:Name="ScoreArcPath" Width="68" Height="68" Stroke="#6366F1" StrokeThickness="6"
                              StrokeStartLineCap="Round" StrokeEndLineCap="Round">
                            <Path.Data>
                                <PathGeometry>
                                    <PathFigure StartPoint="34,3">
                                        <ArcSegment x:Name="ScoreArcSeg" Size="31,31" SweepDirection="Clockwise" IsLargeArc="False" Point="34,3"/>
                                    </PathFigure>
                                </PathGeometry>
                            </Path.Data>
                        </Path>
                        <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
                            <TextBlock x:Name="TxtScore" Text="--%" FontSize="16.5" FontWeight="ExtraBold" Foreground="#818CF8" HorizontalAlignment="Center"/>
                            <TextBlock x:Name="LblScoreTitle" Text="READY" FontSize="7.8" FontWeight="Bold" Foreground="#71717A" HorizontalAlignment="Center" Margin="0,-2,0,0"/>
                        </StackPanel>
                    </Grid>

                    <!-- Stacked Primary Action Cluster -->
                    <StackPanel VerticalAlignment="Center" Margin="14,0,0,0">
                        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                            <Button x:Name="BtnOptimizeAll" Content="1-Click Optimize for CS2" Style="{StaticResource HeroBtn}"
                                    MinWidth="228" Height="38" Margin="0,0,8,0"/>
                            <Button x:Name="BtnCustomize" Content="Customize (15/15)" Style="{StaticResource ActionBtn}"
                                    Height="38" Padding="12,0" Margin="0,0,8,0"
                                    ToolTip="All 15 default optimal modules are enabled; click to customize."/>
                            <Button x:Name="BtnRevertAll" Content="Factory Revert" Style="{StaticResource ActionBtn}"
                                    Height="38" Padding="12,0" Foreground="#FBBF24" BorderBrush="#52401E"
                                    ToolTip="Restores every Windows, service, task, hibernate, network &amp; GPU setting from baseline_backup.json"/>
                        </StackPanel>
                        <TextBlock x:Name="LblActionHint" Text="Native NVIDIA Auto-OC  |  Locked Baseline Backup  |  100% Reversible"
                                   Foreground="#71717A" FontSize="10.2" HorizontalAlignment="Right" Margin="0,5,0,0"/>
                    </StackPanel>
                </StackPanel>
            </Grid>
        </Border>

        <!-- ROW 1: 4 Live Telemetry KPI Cards with Visual Meters & Connection Mode Pill -->
        <Grid Grid.Row="1" Margin="0,0,0,12">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <!-- Card 1: CPU & Scheduler -->
            <Border Grid.Column="0" Style="{StaticResource Card}">
                <StackPanel>
                    <DockPanel>
                        <TextBlock x:Name="LblCpuHdr" Text="CPU &amp; SCHEDULER" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" VerticalAlignment="Center"/>
                        <Border x:Name="CpuArchBadge" Background="#18181B" BorderBrush="#2E2E3A" BorderThickness="1" CornerRadius="5" Padding="6,1" HorizontalAlignment="Right">
                            <TextBlock x:Name="TxtCpuArchTag" Text="DETECTING" FontSize="9" FontWeight="Bold" Foreground="#A5B4FC"/>
                        </Border>
                    </DockPanel>
                    <TextBlock x:Name="TxtCpuName" Text="Detecting..." FontSize="13" FontWeight="Bold" Foreground="#F4F4F5" Margin="0,6,0,2" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtCpuMeta" Text="-- Cores / -- Threads" FontSize="11" Foreground="#D4D4D8" TextTrimming="CharacterEllipsis"/>
                    <Border Background="#1A1A22" Height="5" CornerRadius="2.5" Margin="0,7,0,4">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition x:Name="ColCpuFill" Width="50*"/>
                                <ColumnDefinition x:Name="ColCpuRest" Width="50*"/>
                            </Grid.ColumnDefinitions>
                            <Border x:Name="BarCpuFill" Grid.Column="0" Background="#6366F1" CornerRadius="2.5"/>
                        </Grid>
                    </Border>
                    <TextBlock x:Name="TxtPowerMeta" Text="Plan: --" FontSize="10.2" Foreground="#71717A" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </Border>

            <!-- Card 2: Graphics & Live Clocks -->
            <Border Grid.Column="2" Style="{StaticResource Card}">
                <StackPanel>
                    <DockPanel>
                        <TextBlock x:Name="LblGpuHdr" Text="GRAPHICS &amp; CLOCKS" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" VerticalAlignment="Center"/>
                        <Border x:Name="GpuTempBadge" Background="#18181B" BorderBrush="#2E2E3A" BorderThickness="1" CornerRadius="5" Padding="6,1" HorizontalAlignment="Right">
                            <TextBlock x:Name="TxtGpuTempChip" Text="-- C" FontFamily="Consolas" FontSize="9.2" FontWeight="Bold" Foreground="#34D399"/>
                        </Border>
                    </DockPanel>
                    <TextBlock x:Name="TxtGpuName" Text="Detecting..." FontSize="13" FontWeight="Bold" Foreground="#34D399" Margin="0,6,0,2" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtGpuClocks" Text="Core: -- | Mem: --" FontSize="11" Foreground="#D4D4D8" FontFamily="Consolas" TextTrimming="CharacterEllipsis"/>
                    <Border Background="#1A1A22" Height="5" CornerRadius="2.5" Margin="0,7,0,4">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition x:Name="ColGpuFill" Width="35*"/>
                                <ColumnDefinition x:Name="ColGpuRest" Width="65*"/>
                            </Grid.ColumnDefinitions>
                            <Border x:Name="BarGpuFill" Grid.Column="0" Background="#10B981" CornerRadius="2.5"/>
                        </Grid>
                    </Border>
                    <TextBlock x:Name="TxtGpuTempPl" Text="PL: -- | Load: -- | Drv --" FontSize="10.2" Foreground="#71717A" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </Border>

            <!-- Card 3: Memory & Sensors -->
            <Border Grid.Column="4" Style="{StaticResource Card}">
                <StackPanel>
                    <DockPanel>
                        <TextBlock x:Name="LblRamHdr" Text="MEMORY &amp; SENSORS" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" VerticalAlignment="Center"/>
                        <Border x:Name="ExpoBadge" Background="#18181B" BorderBrush="#2E2E3A" BorderThickness="1" CornerRadius="5" Padding="6,1" HorizontalAlignment="Right">
                            <TextBlock x:Name="TxtExpoChip" Text="CHECKING" FontSize="9" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                    </DockPanel>
                    <TextBlock x:Name="TxtRamTotal" Text="-- GB RAM" FontSize="13" FontWeight="Bold" Foreground="#818CF8" Margin="0,6,0,2" FontFamily="Consolas" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtRamFree" Text="Used: -- / -- GB (Free: -- GB)" FontSize="11" Foreground="#D4D4D8" TextTrimming="CharacterEllipsis"/>
                    <Border Background="#1A1A22" Height="5" CornerRadius="2.5" Margin="0,7,0,4">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition x:Name="ColRamFill" Width="40*"/>
                                <ColumnDefinition x:Name="ColRamRest" Width="60*"/>
                            </Grid.ColumnDefinitions>
                            <Border x:Name="BarRamFill" Grid.Column="0" Background="#10B981" CornerRadius="2.5"/>
                        </Grid>
                    </Border>
                    <TextBlock x:Name="TxtStorage" Text="NVMe: -- | Sensors: Checking..." FontSize="10.2" Foreground="#71717A" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </Border>

            <!-- Card 4: Network & Anti-Cheat -->
            <Border Grid.Column="6" Style="{StaticResource Card}">
                <StackPanel>
                    <DockPanel>
                        <TextBlock x:Name="LblNetHdr" Text="NETWORK &amp; SECURITY" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" VerticalAlignment="Center"/>
                        <Border x:Name="ConnModeBadge" Background="#18181B" BorderBrush="#2E2E3A" BorderThickness="1" CornerRadius="5" Padding="6,1" HorizontalAlignment="Right">
                            <TextBlock x:Name="TxtConnModeChip" Text="CHECKING" FontSize="9" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                    </DockPanel>
                    <TextBlock x:Name="TxtNetSummary" Text="Detecting NIC..." FontSize="13" FontWeight="Bold" Foreground="#F4F4F5" Margin="0,6,0,2" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtTcpStatus" Text="TCP: -- | Loopback Safe: --" FontSize="11" Foreground="#D4D4D8" TextTrimming="CharacterEllipsis"/>
                    <StackPanel Orientation="Horizontal" Margin="0,7,0,0">
                        <Border x:Name="BadgeVbs" Background="#18181B" BorderBrush="#2E2E3A" BorderThickness="1" CornerRadius="4" Padding="6,1.5" Margin="0,0,5,0">
                            <TextBlock x:Name="TxtVbsChip" Text="VBS --" FontFamily="Consolas" FontSize="9.2" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                        <Border x:Name="BadgeDefender" Background="#18181B" BorderBrush="#2E2E3A" BorderThickness="1" CornerRadius="4" Padding="6,1.5" Margin="0,0,5,0">
                            <TextBlock x:Name="TxtDefChip" Text="RTP --" FontFamily="Consolas" FontSize="9.2" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                        <Border x:Name="BadgeFaceit" Background="#18181B" BorderBrush="#2E2E3A" BorderThickness="1" CornerRadius="4" Padding="6,1.5">
                            <TextBlock x:Name="TxtFaceitChip" Text="FACEIT --" FontFamily="Consolas" FontSize="9.2" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                    </StackPanel>
                </StackPanel>
            </Border>
        </Grid>

        <!-- ROW 2: Main Workspace (Left: Full-Height Structured Audit + Slim Live Log | Right: NVIDIA Auto-OC + Raycast Match-Day Tiles) -->
        <Grid Grid.Row="2" Margin="0,0,0,8">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="1.78*"/>
                <ColumnDefinition Width="12"/>
                <ColumnDefinition Width="1*"/>
            </Grid.ColumnDefinitions>

            <!-- Left Column: Tabbed Structured Audit + Slim Live Execution Log -->
            <Border Grid.Column="0" Style="{StaticResource Card}">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="86"/>
                    </Grid.RowDefinitions>

                    <!-- Audit Header: Tabs + Pass/Todo Counter Pill | Uninstall + Rescan -->
                    <DockPanel Grid.Row="0" Margin="0,0,0,9">
                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                            <Button x:Name="BtnTabAudit" Content="Windows 11 Audit" Style="{StaticResource ActionBtn}" Padding="10,4.5" FontSize="11" Margin="0,0,6,0" Background="#1E1B4B" BorderBrush="#6366F1"/>
                            <Button x:Name="BtnTabBloat" Content="Penalty Software" Style="{StaticResource ActionBtn}" Padding="10,4.5" FontSize="11" Margin="0,0,6,0" Visibility="Collapsed"/>
                            <Border x:Name="AuditSummaryBadge" Background="#14141C" BorderBrush="#27272A" BorderThickness="1" CornerRadius="6" Padding="8,2.5" VerticalAlignment="Center">
                                <TextBlock x:Name="TxtAuditCounts" Text="SCANNING..." FontFamily="Consolas" FontSize="10" FontWeight="Bold" Foreground="#A1A1AA"/>
                            </Border>
                        </StackPanel>
                        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                            <Button x:Name="BtnOpenUninstall" Content="Open Uninstall Apps" Style="{StaticResource ActionBtn}" Padding="9,4.5" FontSize="10.5" Margin="0,0,6,0" Visibility="Collapsed"
                                    ToolTip="Opens Windows Installed Apps so YOU can decide what to uninstall (WinCS2Lab never uninstalls your custom software automatically)"/>
                            <Button x:Name="BtnRescan" Content="Rescan" Style="{StaticResource ActionBtn}" Padding="11,4.5" FontSize="10.5"
                                    ToolTip="Re-scans hardware, GPU OC status, and every Windows 11 CS2 audit check"/>
                        </StackPanel>
                    </DockPanel>

                    <!-- Structured Audit Checklist inside Rounded Dark Well -->
                    <Border x:Name="AuditListWell" Grid.Row="1" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="2">
                        <ListBox x:Name="LstChecklist" Background="Transparent" BorderThickness="0"
                                 Foreground="#E4E4E7" Padding="0"
                                 ItemContainerStyle="{StaticResource AuditItemStyle}"
                                 ScrollViewer.CanContentScroll="False"
                                 ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                                 ScrollViewer.VerticalScrollBarVisibility="Auto"/>
                    </Border>

                    <!-- Conditional Penalty Software Panel -->
                    <Grid x:Name="PanelBloat" Grid.Row="1" Visibility="Collapsed">
                        <Grid.RowDefinitions>
                            <RowDefinition Height="Auto"/>
                            <RowDefinition Height="*"/>
                        </Grid.RowDefinitions>
                        <Border Grid.Row="0" Background="#1A1208" BorderBrush="#52401E" BorderThickness="1" CornerRadius="7" Padding="10,6" Margin="0,0,0,6">
                            <TextBlock x:Name="TxtBloatSummary" Text="Scanning installed &amp; running FPS-draining apps..." FontSize="11" Foreground="#FBBF24" TextWrapping="Wrap"/>
                        </Border>
                        <Border Grid.Row="1" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="2">
                            <ListBox x:Name="LstBloat" Background="Transparent" BorderThickness="0"
                                     Foreground="#E4E4E7" Padding="0"
                                     ItemContainerStyle="{StaticResource AuditItemStyle}"
                                     ScrollViewer.CanContentScroll="False"
                                     ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                                     ScrollViewer.VerticalScrollBarVisibility="Auto"/>
                        </Border>
                    </Grid>

                    <!-- Live Log Header + Baseline Locked Pill -->
                    <DockPanel Grid.Row="2" Margin="0,10,0,5">
                        <TextBlock x:Name="LblLogHdr" Text="LIVE EXECUTION LOG" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" VerticalAlignment="Center"/>
                        <Border x:Name="BaselineBadge" Background="#14141C" BorderBrush="#27272A" BorderThickness="1" CornerRadius="5" Padding="7,1" HorizontalAlignment="Right">
                            <TextBlock x:Name="TxtBaselineChip" Text="CHECKING BASELINE" FontFamily="Consolas" FontSize="9" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                    </DockPanel>

                    <!-- Slim Dark Rounded Execution Log -->
                    <Border Grid.Row="3" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="6,4">
                        <TextBox x:Name="TxtLog" Background="Transparent" BorderThickness="0"
                                 Foreground="#A1A1AA" FontFamily="Consolas" FontSize="10.8"
                                 IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" AcceptsReturn="True"/>
                    </Border>
                </Grid>
            </Border>

            <!-- Right Column: Compact NVIDIA Auto-OC + Raycast-Style Match-Day Action Tiles -->
            <Grid Grid.Column="2">
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="12"/>
                    <RowDefinition Height="*"/>
                </Grid.RowDefinitions>

                <!-- Compact NVIDIA Auto-OC Panel -->
                <Border Grid.Row="0" x:Name="CardNvidiaOc" Style="{StaticResource Card}" BorderBrush="#1E3A2F">
                    <StackPanel>
                        <DockPanel Margin="0,0,0,8">
                            <TextBlock x:Name="LblOcTitle" Text="NVIDIA AUTO-OC" FontSize="10" FontWeight="Bold" Foreground="#34D399" VerticalAlignment="Center"/>
                            <Border x:Name="OcStatusBadge" Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="5" Padding="7,1.5" HorizontalAlignment="Right">
                                <TextBlock x:Name="LblOcOnly" Text="CHECKING" FontSize="9.5" FontWeight="Bold" Foreground="#A1A1AA"/>
                            </Border>
                        </DockPanel>

                        <Border Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="11,8" Margin="0,0,0,10">
                            <StackPanel>
                                <TextBlock x:Name="TxtOcMatched" Text="Detecting GPU..." FontSize="12.5" FontWeight="Bold" Foreground="#F4F4F5" TextTrimming="CharacterEllipsis"/>
                                <TextBlock x:Name="TxtOcCurve" Text="Safe Curve: --" FontSize="11.5" FontWeight="SemiBold" Foreground="#34D399" FontFamily="Consolas" Margin="0,3,0,2"/>
                                <TextBlock x:Name="TxtOcNote" Text="Native NVML | Persistent at boot | Zero Afterburner" FontSize="10.5" Foreground="#A1A1AA" TextTrimming="CharacterEllipsis"/>
                                <TextBlock x:Name="TxtAbStatus" Text="Included in 1-Click Optimize" FontSize="10" Foreground="#71717A" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
                            </StackPanel>
                        </Border>

                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="1.45*"/>
                                <ColumnDefinition Width="8"/>
                                <ColumnDefinition Width="1*"/>
                            </Grid.ColumnDefinitions>
                            <Button x:Name="BtnSmartOc" Grid.Column="0" Content="Auto-OC GPU" Style="{StaticResource NvidiaBtn}" Height="36"/>
                            <Button x:Name="BtnRevertOc" Grid.Column="2" Content="Stock GPU" Style="{StaticResource ActionBtn}" Height="36" Foreground="#FBBF24" BorderBrush="#52401E"/>
                        </Grid>
                    </StackPanel>
                </Border>

                <!-- Match-Day Action Tiles + Live Hygiene Summary -->
                <Border Grid.Row="2" Style="{StaticResource Card}">
                    <Grid>
                        <Grid.RowDefinitions>
                            <RowDefinition Height="Auto"/>
                            <RowDefinition Height="*"/>
                            <RowDefinition Height="Auto"/>
                        </Grid.RowDefinitions>

                        <TextBlock x:Name="LblMatchHdr" Grid.Row="0" Text="MATCH-DAY UTILITIES" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" Margin="0,0,0,10"/>

                        <StackPanel Grid.Row="1" VerticalAlignment="Top">
                            <!-- Tile 1: Launch Steam No Core 0 -->
                            <Button x:Name="BtnSteamAffinity" Style="{StaticResource TileBtn}" Background="#171632" BorderBrush="#4F46E5" Margin="0,0,0,9"
                                    ToolTip="Cleanly restarts Steam without Core 0 so CS2 inherits clean non-Core-0 affinity with FACEIT AC">
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="Auto"/>
                                    </Grid.ColumnDefinitions>
                                    <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,8,0">
                                        <TextBlock x:Name="TxtSteamTitle" Text="Launch Steam (No Core 0)" FontSize="12.2" FontWeight="SemiBold" Foreground="#F4F4F5" TextTrimming="CharacterEllipsis"/>
                                        <TextBlock x:Name="TxtSteamSub" Text="Frees Core 0 for OS/DPC &amp; FACEIT AC" FontSize="10.2" Foreground="#94A3B8" TextTrimming="CharacterEllipsis" Margin="0,1,0,0"/>
                                    </StackPanel>
                                    <Border x:Name="ChipSteam" Grid.Column="1" Background="#1E1B4B" BorderBrush="#6366F1" BorderThickness="1" CornerRadius="5" Padding="7,2" VerticalAlignment="Center">
                                        <TextBlock x:Name="TxtSteamChip" Text="RUN" FontFamily="Consolas" FontSize="9.5" FontWeight="Bold" Foreground="#C7D2FE"/>
                                    </Border>
                                </Grid>
                            </Button>

                            <!-- Tile 2: CS2 Match Mode -->
                            <Button x:Name="BtnMatchMode" Style="{StaticResource TileBtn}" Margin="0,0,0,9"
                                    ToolTip="Closes heavy browsers &amp; hardware sensor-polling tools (HWiNFO/RTSS/Overwolf) and trims idle RAM while keeping Steam, FACEIT AC, TS3 &amp; Discord running">
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="Auto"/>
                                    </Grid.ColumnDefinitions>
                                    <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,8,0">
                                        <TextBlock x:Name="TxtMatchTitle" Text="CS2 Match Mode" FontSize="12.2" FontWeight="SemiBold" Foreground="#F4F4F5" TextTrimming="CharacterEllipsis"/>
                                        <TextBlock x:Name="TxtMatchSub" Text="Closes browsers &amp; sensors, frees idle RAM" FontSize="10.2" Foreground="#71717A" TextTrimming="CharacterEllipsis" Margin="0,1,0,0"/>
                                    </StackPanel>
                                    <Border x:Name="ChipMatch" Grid.Column="1" Background="#14141A" BorderBrush="#3F3F46" BorderThickness="1" CornerRadius="5" Padding="7,2" VerticalAlignment="Center">
                                        <TextBlock x:Name="TxtMatchChip" Text="RUN" FontFamily="Consolas" FontSize="9.5" FontWeight="Bold" Foreground="#A1A1AA"/>
                                    </Border>
                                </Grid>
                            </Button>

                            <!-- Tile 3: Clean All Shader Caches -->
                            <Button x:Name="BtnCleanCaches" Style="{StaticResource TileBtn}" Margin="0,0,0,9"
                                    ToolTip="Safely clears DirectX D3DSCache, NVIDIA/AMD/Intel caches, CS2 shadercache &amp; Temp without touching Steam/CS2 configs">
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="Auto"/>
                                    </Grid.ColumnDefinitions>
                                    <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,8,0">
                                        <TextBlock x:Name="TxtCacheTitle" Text="Clean All Shader Caches" FontSize="12.2" FontWeight="SemiBold" Foreground="#F4F4F5" TextTrimming="CharacterEllipsis"/>
                                        <TextBlock x:Name="TxtCacheSub" Text="Purges DirectX, NVIDIA/AMD/Intel &amp; CS2 730" FontSize="10.2" Foreground="#71717A" TextTrimming="CharacterEllipsis" Margin="0,1,0,0"/>
                                    </StackPanel>
                                    <Border x:Name="ChipCache" Grid.Column="1" Background="#14141A" BorderBrush="#3F3F46" BorderThickness="1" CornerRadius="5" Padding="7,2" VerticalAlignment="Center">
                                        <TextBlock x:Name="TxtCacheChip" Text="RUN" FontFamily="Consolas" FontSize="9.5" FontWeight="Bold" Foreground="#A1A1AA"/>
                                    </Border>
                                </Grid>
                            </Button>

                            <!-- Tile 4: Open WinJitterLab -->
                            <Button x:Name="BtnOpenJitterLab" Style="{StaticResource TileBtn}" Background="#082436" BorderBrush="#0284C7"
                                    ToolTip="Opens companion tool WinJitterLab to test live 60Hz ping/jitter, 3-phase bufferbloat &amp; FACEIT/Valve server routes">
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="Auto"/>
                                    </Grid.ColumnDefinitions>
                                    <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,8,0">
                                        <TextBlock x:Name="TxtJitterTitle" Text="Open WinJitterLab" FontSize="12.2" FontWeight="SemiBold" Foreground="#E0F2FE" TextTrimming="CharacterEllipsis"/>
                                        <TextBlock x:Name="TxtJitterSub" Text="60Hz ping/jitter plots &amp; FACEIT/Valve routes" FontSize="10.2" Foreground="#7DD3FC" TextTrimming="CharacterEllipsis" Margin="0,1,0,0"/>
                                    </StackPanel>
                                    <Border x:Name="ChipJitter" Grid.Column="1" Background="#0C4A6E" BorderBrush="#38BDF8" BorderThickness="1" CornerRadius="5" Padding="7,2" VerticalAlignment="Center">
                                        <TextBlock x:Name="TxtJitterChip" Text="OPEN" FontFamily="Consolas" FontSize="9.5" FontWeight="Bold" Foreground="#BAE6FD"/>
                                    </Border>
                                </Grid>
                            </Button>
                        </StackPanel>

                        <!-- Live System Hygiene Footer Well (Zero Dead Space) -->
                        <Border Grid.Row="2" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="10,8" Margin="0,10,0,0">
                            <Grid>
                                <Grid.RowDefinitions>
                                    <RowDefinition Height="Auto"/>
                                    <RowDefinition Height="Auto"/>
                                </Grid.RowDefinitions>
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="*"/>
                                </Grid.ColumnDefinitions>
                                <TextBlock x:Name="TxtHygieneSvc" Grid.Row="0" Grid.Column="0" Text="Services: --/--" FontFamily="Consolas" FontSize="10.2" Foreground="#A1A1AA"/>
                                <TextBlock x:Name="TxtHygieneTask" Grid.Row="0" Grid.Column="1" Text="Tasks Off: --/--" FontFamily="Consolas" FontSize="10.2" Foreground="#A1A1AA" HorizontalAlignment="Right"/>
                                <TextBlock x:Name="TxtHygieneHib" Grid.Row="1" Grid.Column="0" Text="Hibernate: --" FontFamily="Consolas" FontSize="10.2" Foreground="#71717A" Margin="0,3,0,0"/>
                                <TextBlock x:Name="TxtHygienePrn" Grid.Row="1" Grid.Column="1" Text="Printer: --" FontFamily="Consolas" FontSize="10.2" Foreground="#71717A" HorizontalAlignment="Right" Margin="0,3,0,0"/>
                            </Grid>
                        </Border>
                    </Grid>
                </Border>
            </Grid>
        </Grid>

        <!-- ROW 3: Slim Status Footer -->
        <DockPanel Grid.Row="3">
            <TextBlock x:Name="TxtFooter" Text="Scanning hardware &amp; Windows 11 CS2 settings..." FontSize="11" Foreground="#71717A" FontFamily="Consolas" TextTrimming="CharacterEllipsis" VerticalAlignment="Center"/>
            <Border x:Name="BarBusyWrap" Width="160" Height="5" CornerRadius="2.5" Background="#18181B" Visibility="Collapsed" HorizontalAlignment="Right" VerticalAlignment="Center" ClipToBounds="True">
                <ProgressBar x:Name="BarBusy" IsIndeterminate="True" Background="Transparent" Foreground="#6366F1" BorderThickness="0"/>
            </Border>
        </DockPanel>
    </Grid>
</Window>
"@

$script:CustomizeXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Customize 1-Click Optimizations - WinCS2Lab v3.0"
        Width="680" Height="620" ResizeMode="NoResize"
        WindowStartupLocation="CenterOwner"
        SnapsToDevicePixels="True" UseLayoutRounding="True"
        Background="#09090B" Foreground="#F4F4F5" FontFamily="Segoe UI">
    <Window.Resources>
        <Style x:Key="ScrollTrackBtn" TargetType="RepeatButton">
            <Setter Property="OverridesDefaultStyle" Value="True"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Focusable" Value="False"/>
            <Setter Property="IsTabStop" Value="False"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RepeatButton"><Rectangle Fill="Transparent"/></ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style x:Key="ScrollThumbStyle" TargetType="Thumb">
            <Setter Property="OverridesDefaultStyle" Value="True"/>
            <Setter Property="IsTabStop" Value="False"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Thumb">
                        <Border x:Name="ThumbBd" Background="#2E2E3A" CornerRadius="3.5" Margin="1,2"/>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="ThumbBd" Property="Background" Value="#4B4B5E"/></Trigger>
                            <Trigger Property="IsDragging" Value="True"><Setter TargetName="ThumbBd" Property="Background" Value="#6366F1"/></Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style TargetType="ScrollBar">
            <Setter Property="OverridesDefaultStyle" Value="True"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Width" Value="7"/>
            <Setter Property="MinWidth" Value="7"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Grid Background="Transparent">
                            <Track x:Name="PART_Track" IsDirectionReversed="True">
                                <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
                                <Track.Thumb><Thumb Style="{StaticResource ScrollThumbStyle}"/></Track.Thumb>
                                <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
                            </Track>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style x:Key="OptChk" TargetType="CheckBox">
            <Setter Property="Foreground" Value="#F4F4F5"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Margin" Value="0,0,0,2"/>
            <Setter Property="Cursor" Value="Hand"/>
        </Style>
        <Style x:Key="OptSub" TargetType="TextBlock">
            <Setter Property="Foreground" Value="#71717A"/>
            <Setter Property="FontSize" Value="11"/>
            <Setter Property="Margin" Value="22,0,0,10"/>
            <Setter Property="TextWrapping" Value="Wrap"/>
        </Style>
        <Style x:Key="ModalBtn" TargetType="Button">
            <Setter Property="Background" Value="#18181B"/>
            <Setter Property="Foreground" Value="#F4F4F5"/>
            <Setter Property="BorderBrush" Value="#3F3F46"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,8"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.88"/></Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>
    <Grid Margin="18">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <StackPanel Grid.Row="0" Margin="0,0,0,12">
            <TextBlock x:Name="ModTitle" Text="Customize 1-Click Optimize Modules" FontSize="17" FontWeight="Bold" Foreground="#F4F4F5"/>
            <TextBlock x:Name="ModSub" Text="All 15 optimal modules are checked by default (8C+ / 8P+); uncheck anything you prefer to skip." FontSize="12" Foreground="#A1A1AA" Margin="0,3,0,0"/>
        </StackPanel>

        <Border Grid.Row="1" Background="#111114" BorderBrush="#27272A" BorderThickness="1" CornerRadius="10" Padding="14,12">
            <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel Margin="0,0,8,0">
                    <CheckBox x:Name="OptPowerAndUsb" Content="Power Plan, Intel Thread Director / AMD X3D, NVMe, PCIe ASPM &amp; USB Idle" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Native Balanced + Win11 Best Performance overlay, Intel Hybrid Thread Director HeteroPolicy/SchedPolicy, AMD Dual-CCD 3D V-Cache protection; Disk/NVMe/AHCI/Wake/ASPM/USB Suspend = 0; USB hub power saving off." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptMouseAndKeys" Content="Mouse 1:1 Raw Precision (6/11), Crisp Keyboard &amp; Anti-Interrupt Keys" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Disables Pointer Precision acceleration &amp; applies 6/11 (1:1) sensitivity live via Win32 API (keeps MouseDataQueueSize stock for 4K/8KHz mice), sets Keyboard repeat (0/31) &amp; turns off StickyKeys/FilterKeys popups." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptDisplayAndGame" Content="Display Max Hz, MPO, HAGS, CS2 High DPI Scaling Fix, Flip-Model + VRR &amp; Game Mode" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Automatically adapts Windows &amp; CS2 to your screen's exact max refresh rate (e.g. 240/360/500 Hz), keeps MPO ON, enables HAGS, sets cs2.exe High DPI Override (Application + Program DPI), merges Flip-Model + VRR, sets CS2 High-Perf GPU, Game Mode ON &amp; DVR OFF." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCs2VideoOptimal" Content="Optimal CS2 Video Settings, High CPU Priority &amp; Reflex (Backed Up)" Style="{StaticResource OptChk}"/>
                    <TextBlock x:Name="SubCs2VideoOptimal" Text="Sets FACEIT-safe High CPU Priority (IFEO CpuPriorityClass=3 + -high), MSAA&lt;=2x, AO/VSync/FSR=OFF, HDR=Performance (if HDR Performance looks grainy or worse visually, switch HDR back to Quality in CS2 Video), Dynamic Shadows=All, Low Texture/Particles/Shaders &amp; Bilinear (resolution untouched). On 8C/16T+ @ &lt;=1280x960 disables Reflex + adds -noreflex; enables Reflex otherwise." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCleanShell" Content="Clean Windows 11 Privacy &amp; Shell (115+ Policies), Steam WebView, AI/Recall &amp; Edge Bg Killer" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Applies 115+ verified Win11 23H2/24H2/25H2 privacy, telemetry, Copilot/Recall/Click-to-Do/Notepad/Paint AI, Start/Taskbar/Lockscreen/Search/Input privacy &amp; Edge Bg policies + Steam WebView GPU/H264 off (keeps Shift+Tab, Clipboard &amp; Edge Passwords)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptSafeDebloat" Content="Safe Bloatware (29 Apps) &amp; Windows Recall Cleanup" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Removes 29 safe consumer bloat apps (Bing/Copilot/GameAssist/Clipchamp/Solitaire/Cortana/DevHome/Journal/OfficeHub/PowerAutomate/ToDo/QuickAssist/Recall; keeps Store, Xbox, OneDrive, Outlook &amp; Photos safe)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptRamKernelMsi" Content="RAM Footprint (Hibernate Off, Superfetch Off), Kernel Timer, PCIe MSI &amp; Defender Exclusions" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Disables hibernation (powercfg /h off, backed up &amp; reverted) &amp; Superfetch/Prefetch on SSD/NVMe, applies hardware-safe PCIe MSI Mode (GPU/USB/NIC/Audio) &amp; CS2/FACEIT Defender exclusions (RTP stays ON), plus DisablePagingExecutive, MemoryCompression, GlobalTimer &amp; MMCSS." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptServicesAndTasks" Content="Safe Background Services (40+) &amp; CPU-Spike Scheduled Tasks (75)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Tunes 40+ verified safe non-essential services (smart physical-printer check protects Spooler when a real printer exists; strict Wi-Fi guard protects WlanSvc) &amp; disables 75 periodic telemetry/CPU-spike tasks." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptNvidiaDrs" Content="NVIDIA Driver Profile (NVAPI DRS for cs2.exe - Reflex-Safe)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Max Performance, Uncapped FPS, Unlimited Shader Cache, VSync Off &amp; High-Perf Texture Quality for cs2.exe (omits Ultra Low Latency so in-game Reflex works cleanly; auto-skipped on AMD/Intel)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptSmartGpuOc" Content="Smart Persistent NVIDIA GPU Auto-OC (Native Driver NVML - Zero Afterburner)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Auto-matches your exact NVIDIA GPU's safe stock-voltage OC curve and applies it directly via the NVIDIA driver (nvml.dll). Persists cleanly across every reboot via silent SYSTEM task with ZERO MSI Afterburner open or starting with Windows (auto-skipped on AMD/Intel)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptNetworkBbr2" Content="Universal Low-Jitter Ethernet (Realtek/Intel/Killer/Marvell/Broadcom) + Safe Win11 BBRv2" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Vendor-agnostic low-jitter NIC tuning, MSI-X High Priority, TX/RX=512, ms_pacer &amp; UDP URO/USO off, Safe BBRv2 + 6 loopback tests, plus AFD &amp; TcpNoDelay. Wi-Fi adapters are never disabled." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCloudflareDns" Content="Cloudflare IPv4 &amp; IPv6 DNS (1.1.1.1 / 1.0.0.1)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Fast low-latency DNS on Ethernet (uncheck if you use Pi-hole, NextDNS, or custom DNS)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCleanShaderCaches" Content="Clean All DirectX, GPU (NVIDIA/AMD/Intel Arc) &amp; CS2 Shader Caches" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Purges DirectX D3DSCache, NVIDIA DXCache/GLCache/NV_Cache, full AMD Radeon &amp; Intel Arc/iGPU shader caches, Steam CS2 (730) shadercache &amp; Temp so CS2 builds fresh shaders on next launch." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCore0Shortcut" Content="Topology-Aware Steam &amp; CS2 Launch Without Core 0 (8C+ / 8P+ Intel Hybrid)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Uses real Win32 CPU topology (protects 6P Intel Hybrid CPUs &amp; handles Arrow Lake non-SMT Core 0). On 8C+ / 8P+ CPUs, configures Steam &amp; CS2 shortcuts to exclude Core 0 (100% reverted on Factory Revert)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptLockLink1Gbps" Content="Negotiate 1.0 Gbps Full Duplex (Lower Jitter &amp; Bufferbloat on 2.5GbE+ NICs)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Checked by default. Caps 2.5GbE+ Ethernet links to 1.0 Gbps Full Duplex to tame bursty ISP/router queuing and reduce jitter. Disable for &gt;1 Gbps internet speeds - test your bufferbloat with this option ON vs OFF (recommended). Auto-skipped on &lt;=1G NICs; 100% restored on Factory Revert." Style="{StaticResource OptSub}" Margin="22,0,0,2"/>
                </StackPanel>
            </ScrollViewer>
        </Border>

        <DockPanel Grid.Row="2" Margin="0,12,0,0">
            <StackPanel Orientation="Horizontal" DockPanel.Dock="Left">
                <Button x:Name="BtnSelectAll" Content="Recommended Defaults" Style="{StaticResource ModalBtn}" Margin="0,0,8,0"/>
                <Button x:Name="BtnFpsOnly" Content="FPS Only (No Network)" Style="{StaticResource ModalBtn}"/>
            </StackPanel>
            <Button x:Name="BtnSaveCustomize" Content="Save &amp; Close" Style="{StaticResource ModalBtn}" Background="#6366F1" BorderBrush="#818CF8" HorizontalAlignment="Right" Padding="18,8"/>
        </DockPanel>
    </Grid>
</Window>
"@

function Set-WindowDarkTitleBar {
    param([Windows.Window]$Window)
    if (-not $Window) { return }
    if (-not ('WinCS2LabDwm' -as [type])) {
        $dwmCs = @'
using System;
using System.Runtime.InteropServices;
public static class WinCS2LabDwm {
    [DllImport("dwmapi.dll")]
    private static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int attrValue, int attrSize);
    public static void ApplyDark(IntPtr hwnd) {
        if (hwnd == IntPtr.Zero) return;
        int dark = 1;
        DwmSetWindowAttribute(hwnd, 20, ref dark, sizeof(int));
        int capColor = 0x000B0909; // BGR for #09090B
        DwmSetWindowAttribute(hwnd, 35, ref capColor, sizeof(int));
    }
}
'@
        try { Add-Type -TypeDefinition $dwmCs -ErrorAction SilentlyContinue } catch {}
    }
    $Window.Add_SourceInitialized({
        param($sender, $e)
        try {
            if ('WinCS2LabDwm' -as [type]) {
                $h = (New-Object System.Windows.Interop.WindowInteropHelper($sender)).Handle
                [WinCS2LabDwm]::ApplyDark($h)
            }
        } catch {}
    })
}

function Start-WinCS2LabGui {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $reader = New-Object System.Xml.XmlNodeReader ([xml]$script:WpfXaml)
    $win    = [Windows.Markup.XamlReader]::Load($reader)
    Set-WindowDarkTitleBar -Window $win

    $controlNames = @(
        'HeroCommandDeck','AdminBadge','AdminBadgeText','LblSafeBadge','BtnLangEn','BtnLangEs',
        'ScoreArcPath','TxtScore','LblScoreTitle',
        'LblCpuHdr','CpuArchBadge','TxtCpuArchTag','TxtCpuName','TxtCpuMeta','ColCpuFill','ColCpuRest','BarCpuFill','TxtPowerMeta',
        'LblGpuHdr','GpuTempBadge','TxtGpuTempChip','TxtGpuName','TxtGpuClocks','ColGpuFill','ColGpuRest','BarGpuFill','TxtGpuTempPl',
        'LblRamHdr','ExpoBadge','TxtExpoChip','TxtRamTotal','TxtRamFree','ColRamFill','ColRamRest','BarRamFill','TxtStorage',
        'LblNetHdr','ConnModeBadge','TxtConnModeChip','TxtNetSummary','TxtTcpStatus',
        'BadgeVbs','TxtVbsChip','BadgeDefender','TxtDefChip','BadgeFaceit','TxtFaceitChip',
        'TxtOs','TxtCs2Path','LblActionHint',
        'AuditSummaryBadge','TxtAuditCounts','AuditListWell','LstChecklist','BtnTabAudit','BtnTabBloat','BtnOpenUninstall','PanelBloat','TxtBloatSummary','LstBloat',
        'LblLogHdr','BaselineBadge','TxtBaselineChip','TxtLog',
        'CardNvidiaOc','LblOcTitle','OcStatusBadge','LblOcOnly','TxtOcMatched','TxtOcCurve','TxtOcNote','TxtAbStatus',
        'BtnSmartOc','BtnRevertOc','LblMatchHdr',
        'BtnSteamAffinity','TxtSteamTitle','TxtSteamSub','ChipSteam','TxtSteamChip',
        'BtnMatchMode','TxtMatchTitle','TxtMatchSub','ChipMatch','TxtMatchChip',
        'BtnCleanCaches','TxtCacheTitle','TxtCacheSub','ChipCache','TxtCacheChip',
        'BtnOpenJitterLab','TxtJitterTitle','TxtJitterSub','ChipJitter','TxtJitterChip',
        'TxtHygieneSvc','TxtHygieneTask','TxtHygieneHib','TxtHygienePrn',
        'BtnOptimizeAll','BtnCustomize','BtnRescan','BtnRevertAll',
        'TxtFooter','BarBusyWrap','BarBusy'
    )
    $ctl = @{}
    $missingCtls = @()
    foreach ($name in $controlNames) {
        $found = $win.FindName($name)
        if ($null -eq $found) { $missingCtls += $name }
        $ctl[$name] = $found
    }

    if ($TestGuiLoad) {
        if ($missingCtls.Count -gt 0) {
            $win.Close()
            throw "Missing WPF controls in Main Window: $($missingCtls -join ', ')"
        }
        $cReader = New-Object System.Xml.XmlNodeReader ([xml]$script:CustomizeXaml)
        $cWin    = [Windows.Markup.XamlReader]::Load($cReader)
        $cMissing = @()
        foreach ($cn in @('ModTitle','ModSub','OptPowerAndUsb','OptMouseAndKeys','OptDisplayAndGame','OptCs2VideoOptimal','SubCs2VideoOptimal','OptCleanShell','OptSafeDebloat','OptRamKernelMsi','OptServicesAndTasks','OptNvidiaDrs','OptSmartGpuOc','OptNetworkBbr2','OptCloudflareDns','OptCleanShaderCaches','OptCore0Shortcut','OptLockLink1Gbps','BtnSelectAll','BtnFpsOnly','BtnSaveCustomize')) {
            if ($null -eq $cWin.FindName($cn)) { $cMissing += $cn }
        }
        $cWin.Close()
        $win.Close()
        if ($cMissing.Count -gt 0) { throw "Missing WPF controls in Customize Modal: $($cMissing -join ', ')" }
        Write-Host "WinCS2Lab v3.0 WPF XAML Load & Control Binding ($($controlNames.Count) Main + 21 Customize controls): PASS!"
        return
    }

    $selectedOptions = Get-DefaultOptimizeOptions
    $doneActions = @{}

    # Auto-detect system UI language (EN / ES) with optional user override saved to lang.txt
    $langFile = Join-Path $script:DataDir 'lang.txt'
    $curLang = if (Test-Path $langFile) { (Get-Content -Path $langFile -Raw -ErrorAction SilentlyContinue).Trim().ToLower() } else { '' }
    if ($curLang -notin @('en','es')) {
        $curLang = if ([System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -ieq 'es') { 'es' } else { 'en' }
    }
    $script:UiLang = $curLang
    $u = { param([string]$s) [regex]::Unescape($s) }

    $brushConv = New-Object Windows.Media.BrushConverter
    $isAdmin = Test-IsAdmin
    if ($isAdmin) {
        $ctl.AdminBadge.Background  = $brushConv.ConvertFrom('#064E3B')
        $ctl.AdminBadge.BorderBrush = $brushConv.ConvertFrom('#059669')
        $ctl.AdminBadgeText.Foreground = $brushConv.ConvertFrom('#34D399')
    } else {
        $ctl.AdminBadge.Background  = $brushConv.ConvertFrom('#451A03')
        $ctl.AdminBadge.BorderBrush = $brushConv.ConvertFrom('#B45309')
        $ctl.AdminBadgeText.Foreground = $brushConv.ConvertFrom('#FBBF24')
    }

    $setBtnStyle = {
        param($btn, [string]$Bg, [string]$Border, [string]$Fg)
        $btn.Background  = $brushConv.ConvertFrom($Bg)
        $btn.BorderBrush = $brushConv.ConvertFrom($Border)
        $btn.Foreground  = $brushConv.ConvertFrom($Fg)
    }

    $setChipStyle = {
        param($bd, $tb, [string]$Text, [string]$Bg, [string]$Border, [string]$Fg)
        $bd.Background  = $brushConv.ConvertFrom($Bg)
        $bd.BorderBrush = $brushConv.ConvertFrom($Border)
        $tb.Text        = $Text
        $tb.Foreground  = $brushConv.ConvertFrom($Fg)
    }

    $setBarRatio = {
        param($colFill, $colRest, $barBd, [int]$Pct, [string]$ColorHex)
        $clamped = [Math]::Max(3, [Math]::Min(100, $Pct))
        $colFill.Width = New-Object Windows.GridLength($clamped, [Windows.GridUnitType]::Star)
        $colRest.Width = New-Object Windows.GridLength([Math]::Max(0, 100 - $clamped), [Windows.GridUnitType]::Star)
        $barBd.Background = $brushConv.ConvertFrom($ColorHex)
    }

    $updateScoreRing = {
        param([int]$ScoreVal)
        $ctl.TxtScore.Text = "$ScoreVal%"
        $scoreColor = if ($ScoreVal -ge 90) { '#10B981' } elseif ($ScoreVal -ge 60) { '#22D3EE' } else { '#F59E0B' }
        $ctl.TxtScore.Foreground = $brushConv.ConvertFrom($scoreColor)
        $ctl.ScoreArcPath.Stroke = $brushConv.ConvertFrom($scoreColor)
        if ($ScoreVal -le 0) {
            $ctl.ScoreArcPath.Visibility = 'Hidden'
            return
        }
        $ctl.ScoreArcPath.Visibility = 'Visible'
        $pct = [Math]::Max(0.5, [Math]::Min(99.99, [double]$ScoreVal))
        $rad = ($pct / 100.0) * 2.0 * [Math]::PI
        $x   = 34.0 + 31.0 * [Math]::Sin($rad)
        $y   = 34.0 - 31.0 * [Math]::Cos($rad)
        $seg = $ctl.ScoreArcPath.Data.Figures[0].Segments[0]
        $seg.Point      = New-Object Windows.Point($x, $y)
        $seg.IsLargeArc = ($pct -gt 50.0)
    }

    $syncButtonStates = {
        $isEs = ($script:UiLang -eq 'es')
        $cnt = @($selectedOptions.Values | Where-Object { $_ -eq $true }).Count
        $snapNow = if ($state) { $state.Snapshot } else { $null }
        $is100 = ($snapNow -and $snapNow.Score -ge 100)
        $optGreen = ($doneActions['OptimizeAll'] -or $is100)

        # 1. Master 1-Click Hero Button + Top Command Deck Frame
        if ($optGreen) {
            & $setBtnStyle $ctl.BtnOptimizeAll '#059669' '#34D399' '#FFFFFF'
            $ctl.HeroCommandDeck.Background  = $brushConv.ConvertFrom('#0C1914')
            $ctl.HeroCommandDeck.BorderBrush = $brushConv.ConvertFrom('#10B981')
            $ctl.BtnOptimizeAll.Content = if ($isEs) { '[OK] CS2 Optimizado (100%)' } else { '[OK] CS2 Optimized (100%)' }
        } else {
            & $setBtnStyle $ctl.BtnOptimizeAll '#6366F1' '#818CF8' '#FFFFFF'
            $ctl.HeroCommandDeck.Background  = $brushConv.ConvertFrom('#111116')
            $ctl.HeroCommandDeck.BorderBrush = $brushConv.ConvertFrom('#27272A')
            $ctl.BtnOptimizeAll.Content = if ($isEs) { 'Optimizar Win11 para CS2' } else { '1-Click Optimize for CS2' }
        }

        # 2. Customize Button
        $cLbl = if ($isEs) { 'Personalizar' } else { 'Customize' }
        if ($doneActions['Customize']) {
            & $setBtnStyle $ctl.BtnCustomize '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnCustomize.Content = "[OK] $cLbl ($cnt/$($selectedOptions.Count))"
        } else {
            & $setBtnStyle $ctl.BtnCustomize '#18181B' '#3F3F46' '#F4F4F5'
            $ctl.BtnCustomize.Content = "$cLbl ($cnt/$($selectedOptions.Count))"
        }

        # 3. Rescan Button
        if ($doneActions['Rescan']) {
            & $setBtnStyle $ctl.BtnRescan '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnRescan.Content = if ($isEs) { '[OK] Escaneado' } else { '[OK] Scanned' }
        } else {
            & $setBtnStyle $ctl.BtnRescan '#18181B' '#3F3F46' '#F4F4F5'
            $ctl.BtnRescan.Content = if ($isEs) { 'Reescanear' } else { 'Rescan' }
        }

        # 4. Factory Revert Button
        if ($doneActions['RevertAll']) {
            & $setBtnStyle $ctl.BtnRevertAll '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnRevertAll.Content = if ($isEs) { '[OK] Restaurado' } else { '[OK] Reverted' }
        } else {
            & $setBtnStyle $ctl.BtnRevertAll '#18181B' '#52401E' '#FBBF24'
            $ctl.BtnRevertAll.Content = if ($isEs) { 'Restaurar' } else { 'Factory Revert' }
        }

        # 5. Smart NVIDIA Auto-OC + Stock GPU Buttons
        $ocActive = ($doneActions['SmartOc'] -or ($snapNow -and $snapNow.Gpu.IsNvidia -and $snapNow.Gpu.OcTaskRegistered))
        if ($ocActive) {
            & $setBtnStyle $ctl.BtnSmartOc '#059669' '#34D399' '#FFFFFF'
            $ctl.BtnSmartOc.Content = if ($isEs) { '[OK] Auto-OC Activo' } else { '[OK] Auto-OC Active' }
            $ctl.CardNvidiaOc.BorderBrush = $brushConv.ConvertFrom('#10B981')
        } else {
            & $setBtnStyle $ctl.BtnSmartOc '#065F46' '#10B981' '#ECFDF5'
            $ctl.BtnSmartOc.Content = 'Auto-OC GPU'
            $ctl.CardNvidiaOc.BorderBrush = $brushConv.ConvertFrom('#1E3A2F')
        }
        if ($doneActions['RevertOc']) {
            & $setBtnStyle $ctl.BtnRevertOc '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnRevertOc.Content = if ($isEs) { '[OK] GPU Stock' } else { '[OK] Stock GPU' }
        } else {
            & $setBtnStyle $ctl.BtnRevertOc '#18181B' '#52401E' '#FBBF24'
            $ctl.BtnRevertOc.Content = if ($isEs) { 'GPU Stock' } else { 'Stock GPU' }
        }

        # 6. Raycast-Style 2-Line Match-Day Action Tiles (Emerald Green state transitions)
        if ($doneActions['SteamAffinity']) {
            & $setBtnStyle $ctl.BtnSteamAffinity '#064E3B' '#34D399' '#A7F3D0'
            $ctl.TxtSteamTitle.Text = if ($isEs) { 'Steam Iniciado (Sin Core 0)' } else { 'Steam Launched (No Core 0)' }
            $ctl.TxtSteamTitle.Foreground = $brushConv.ConvertFrom('#ECFDF5')
            $ctl.TxtSteamSub.Text = if ($isEs) { 'Afinidad aplicada y acceso directo guardado' } else { 'Affinity applied & Desktop shortcut saved' }
            $ctl.TxtSteamSub.Foreground = $brushConv.ConvertFrom('#A7F3D0')
            & $setChipStyle $ctl.ChipSteam $ctl.TxtSteamChip 'OK' '#059669' '#34D399' '#FFFFFF'
        } else {
            & $setBtnStyle $ctl.BtnSteamAffinity '#171632' '#4F46E5' '#F4F4F5'
            $ctl.TxtSteamTitle.Text = if ($isEs) { 'Iniciar Steam (Sin Core 0)' } else { 'Launch Steam (No Core 0)' }
            $ctl.TxtSteamTitle.Foreground = $brushConv.ConvertFrom('#F4F4F5')
            $ctl.TxtSteamSub.Text = if ($isEs) { 'Libera Core 0 para OS/DPC y FACEIT AC' } else { 'Frees Core 0 for OS/DPC & FACEIT AC' }
            $ctl.TxtSteamSub.Foreground = $brushConv.ConvertFrom('#94A3B8')
            & $setChipStyle $ctl.ChipSteam $ctl.TxtSteamChip 'RUN' '#1E1B4B' '#6366F1' '#C7D2FE'
        }

        if ($doneActions['MatchMode']) {
            & $setBtnStyle $ctl.BtnMatchMode '#064E3B' '#34D399' '#A7F3D0'
            $ctl.TxtMatchTitle.Text = if ($isEs) { 'Modo Partida CS2 Listo' } else { 'CS2 Match Mode Ready' }
            $ctl.TxtMatchTitle.Foreground = $brushConv.ConvertFrom('#ECFDF5')
            $ctl.TxtMatchSub.Text = if ($isEs) { 'RAM liberada y sensores en segundo plano cerrados' } else { 'Idle RAM trimmed & background pollers closed' }
            $ctl.TxtMatchSub.Foreground = $brushConv.ConvertFrom('#A7F3D0')
            & $setChipStyle $ctl.ChipMatch $ctl.TxtMatchChip 'OK' '#059669' '#34D399' '#FFFFFF'
        } else {
            & $setBtnStyle $ctl.BtnMatchMode '#18181B' '#3F3F46' '#F4F4F5'
            $ctl.TxtMatchTitle.Text = if ($isEs) { 'Modo Partida CS2' } else { 'CS2 Match Mode' }
            $ctl.TxtMatchTitle.Foreground = $brushConv.ConvertFrom('#F4F4F5')
            $ctl.TxtMatchSub.Text = if ($isEs) { 'Cierra navegadores/sensores y libera RAM' } else { 'Closes browsers & sensors, frees idle RAM' }
            $ctl.TxtMatchSub.Foreground = $brushConv.ConvertFrom('#71717A')
            & $setChipStyle $ctl.ChipMatch $ctl.TxtMatchChip 'RUN' '#14141A' '#3F3F46' '#A1A1AA'
        }

        if ($doneActions['CleanCaches']) {
            & $setBtnStyle $ctl.BtnCleanCaches '#064E3B' '#34D399' '#A7F3D0'
            $ctl.TxtCacheTitle.Text = if ($isEs) { 'Shaders Limpiados' } else { 'Shader Caches Cleaned' }
            $ctl.TxtCacheTitle.Foreground = $brushConv.ConvertFrom('#ECFDF5')
            $ctl.TxtCacheSub.Text = if ($isEs) { 'Listo para reconstruir shaders limpios en CS2' } else { 'Ready for fresh stutter-free CS2 shader rebuild' }
            $ctl.TxtCacheSub.Foreground = $brushConv.ConvertFrom('#A7F3D0')
            & $setChipStyle $ctl.ChipCache $ctl.TxtCacheChip 'OK' '#059669' '#34D399' '#FFFFFF'
        } else {
            & $setBtnStyle $ctl.BtnCleanCaches '#18181B' '#3F3F46' '#F4F4F5'
            $ctl.TxtCacheTitle.Text = if ($isEs) { 'Limpiar Todos los Shaders' } else { 'Clean All Shader Caches' }
            $ctl.TxtCacheTitle.Foreground = $brushConv.ConvertFrom('#F4F4F5')
            $ctl.TxtCacheSub.Text = if ($isEs) { 'Limpia DirectX, NVIDIA/AMD/Intel y CS2 730' } else { 'Purges DirectX, NVIDIA/AMD/Intel & CS2 730' }
            $ctl.TxtCacheSub.Foreground = $brushConv.ConvertFrom('#71717A')
            & $setChipStyle $ctl.ChipCache $ctl.TxtCacheChip 'RUN' '#14141A' '#3F3F46' '#A1A1AA'
        }

        if ($doneActions['OpenJitterLab']) {
            & $setBtnStyle $ctl.BtnOpenJitterLab '#064E3B' '#34D399' '#A7F3D0'
            $ctl.TxtJitterTitle.Text = if ($isEs) { 'WinJitterLab Abierto' } else { 'WinJitterLab Opened' }
            $ctl.TxtJitterTitle.Foreground = $brushConv.ConvertFrom('#ECFDF5')
            $ctl.TxtJitterSub.Text = if ($isEs) { & $u 'Telemetr\u00EDa 60Hz y bufferbloat en ejecuci\u00F3n' } else { '60Hz ping/jitter & bufferbloat test launched' }
            $ctl.TxtJitterSub.Foreground = $brushConv.ConvertFrom('#A7F3D0')
            & $setChipStyle $ctl.ChipJitter $ctl.TxtJitterChip 'OK' '#059669' '#34D399' '#FFFFFF'
        } else {
            & $setBtnStyle $ctl.BtnOpenJitterLab '#082436' '#0284C7' '#E0F2FE'
            $ctl.TxtJitterTitle.Text = if ($isEs) { 'Abrir WinJitterLab' } else { 'Open WinJitterLab' }
            $ctl.TxtJitterTitle.Foreground = $brushConv.ConvertFrom('#E0F2FE')
            $ctl.TxtJitterSub.Text = if ($isEs) { & $u 'Gr\u00E1ficos 60Hz de ping/jitter y rutas FACEIT' } else { '60Hz ping/jitter plots & FACEIT/Valve routes' }
            $ctl.TxtJitterSub.Foreground = $brushConv.ConvertFrom('#7DD3FC')
            & $setChipStyle $ctl.ChipJitter $ctl.TxtJitterChip $(if ($isEs) { 'ABRIR' } else { 'OPEN' }) '#0C4A6E' '#38BDF8' '#BAE6FD'
        }
    }

    $applyUiLanguage = {
        param([string]$Lang, [bool]$SavePref = $false)
        $script:UiLang = if ($Lang -eq 'es') { 'es' } else { 'en' }
        if ($SavePref) { try { Set-Content -Path $langFile -Value $script:UiLang -Encoding ASCII -Force -ErrorAction SilentlyContinue } catch {} }
        $isEs = ($script:UiLang -eq 'es')
        $ctl.BtnLangEn.Background = $brushConv.ConvertFrom($(if (-not $isEs) { '#6366F1' } else { 'Transparent' }))
        $ctl.BtnLangEn.Foreground = $brushConv.ConvertFrom($(if (-not $isEs) { '#FFFFFF' } else { '#71717A' }))
        $ctl.BtnLangEs.Background = $brushConv.ConvertFrom($(if ($isEs) { '#6366F1' } else { 'Transparent' }))
        $ctl.BtnLangEs.Foreground = $brushConv.ConvertFrom($(if ($isEs) { '#FFFFFF' } else { '#71717A' }))

        if ($isEs) {
            $win.Title = & $u 'WinCS2Lab v3.0 - Optimizador Universal Windows 11 CS2, Privacidad y Auto-OC NVIDIA'
            $ctl.AdminBadgeText.Text      = if ($isAdmin) { 'MODO ADMIN' } else { 'SOLO LECTURA' }
            $ctl.LblSafeBadge.Text        = 'SEGURO FACEIT | VAC | VANGUARD'
            $ctl.LblScoreTitle.Text       = 'ESTADO'
            $ctl.LblCpuHdr.Text           = 'CPU Y PLANIFICADOR'
            $ctl.LblGpuHdr.Text           = & $u 'GR\u00C1FICA Y RELOJES'
            $ctl.LblRamHdr.Text           = 'MEMORIA Y SENSORES'
            $ctl.LblNetHdr.Text           = 'RED Y SEGURIDAD'
            $ctl.LblLogHdr.Text           = 'REGISTRO EN VIVO'
            $ctl.LblOcTitle.Text          = 'AUTO-OC NVIDIA'
            $ctl.LblMatchHdr.Text         = 'UTILIDADES DE PARTIDA'
            $ctl.LblActionHint.Text       = & $u 'Auto-OC NVIDIA Nativo  |  Copia Base Bloqueada  |  100% Reversible'
            $ctl.BtnOpenUninstall.Content = 'Abrir Desinstalar Apps'
        } else {
            $win.Title = 'WinCS2Lab v3.0 - Universal Windows 11 CS2 Optimizer, Privacy & Native NVIDIA Auto-OC'
            $ctl.AdminBadgeText.Text      = if ($isAdmin) { 'ADMIN MODE' } else { 'READ-ONLY' }
            $ctl.LblSafeBadge.Text        = 'FACEIT | VAC | VANGUARD'
            $ctl.LblScoreTitle.Text       = 'READY'
            $ctl.LblCpuHdr.Text           = 'CPU & SCHEDULER'
            $ctl.LblGpuHdr.Text           = 'GRAPHICS & CLOCKS'
            $ctl.LblRamHdr.Text           = 'MEMORY & SENSORS'
            $ctl.LblNetHdr.Text           = 'NETWORK & SECURITY'
            $ctl.LblLogHdr.Text           = 'LIVE EXECUTION LOG'
            $ctl.LblOcTitle.Text          = 'NVIDIA AUTO-OC'
            $ctl.LblMatchHdr.Text         = 'MATCH-DAY UTILITIES'
            $ctl.LblActionHint.Text       = 'Native NVIDIA Auto-OC  |  Locked Baseline Backup  |  100% Reversible'
            $ctl.BtnOpenUninstall.Content = 'Open Uninstall Apps'
        }
        & $syncButtonStates
        if ($state -and $state.Snapshot) {
            & $applySnapshotToUi $state.Snapshot
        } else {
            $ctl.BtnTabAudit.Content = if ($isEs) { & $u 'Auditor\u00EDa Windows 11' } else { 'Windows 11 Audit' }
        }
    }
    $ctl.BtnLangEn.Add_Click({ & $applyUiLanguage 'en' $true })
    $ctl.BtnLangEs.Add_Click({ & $applyUiLanguage 'es' $true })

    $state = [hashtable]::Synchronized(@{
        Busy          = $false
        Snapshot      = $null
        SnapDirty     = $false
        LastActionTag = ''
        StatusMsg     = 'Scanning hardware & Windows 11 CS2 optimization state...'
        LogQueue      = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
        ActivePs      = $null
        ActiveAr      = $null
    })

    # Collect our functions so background runspaces can invoke them cleanly without freezing WPF
    $funcNames = @(
        'Get-PlatformPowerProfile','Test-OsDriveIsSsd','Test-HasPhysicalPrinter','Get-WinCS2ServiceTargets','Get-WinCS2PolicyTargets','Get-WinCS2TaskTargets','Test-Is8Core16ThreadOrHigher','Get-DefaultOptimizeOptions','Test-IsAdmin','Write-AppLog',
        'Get-DisplayRefreshInfo','Set-DisplayRefreshRate',
        'Get-SteamAndCs2Paths','Get-ActiveEthernetAdapter','Get-ActiveWifiAdapter','Test-WifiIsActive','Get-CpuTopologyInfo','Get-AfterburnerExePath',
        'Get-NvidiaSmartOcProfile','Get-NvidiaGpuInfo','Get-FpsDrainSoftwareAudit','Get-SteamShortcutPaths','Get-Cs2ShortcutPaths','Get-Cs2VideoAdvisory','Get-SystemAuditSnapshot',
        'Test-LoopbackTcp','Wait-NicUp','Get-PowerCfgAcIndex','Resolve-NicEnumValue','Invoke-OptimizeCs2VideoConfig','Invoke-ConfigureSteamNoCore0Default','Invoke-ApplyNvidiaDrsCs2Profile','Initialize-PowerOverlayApi','Set-Win11PowerOverlay','Get-Win11PowerOverlay','Save-BaselineOnce',
        'Get-WinCS2LabPaths','Set-WinCS2LabAdminOnlyAcl','Initialize-WinCS2LabProtectedDir','Write-WinCS2LabProtectedOcScript','Invoke-RemediateLegacyUnsafeOcTasks',
        'Clear-AfterburnerAutoStart','Invoke-ApplyNvmlGpuOc',
        'Invoke-FullCs2OptimizeAction','Invoke-FactoryRevertAction',
        'Invoke-SmartNvidiaOverclockAction','Invoke-RevertNvidiaOverclockAction',
        'Invoke-LaunchSteamNoCore0Action','Invoke-MatchModeAction','Invoke-CleanCachesAction'
    )
    $funcDefs = @{}
    foreach ($fn in $funcNames) {
        $cmd = Get-Command -Name $fn -CommandType Function -ErrorAction SilentlyContinue
        if ($cmd) { $funcDefs[$fn] = $cmd.ScriptBlock }
    }

    $runInBackground = {
        param([string]$StatusTitle, [scriptblock]$WorkScript, [object[]]$WorkArgs)
        if ($state.Busy) { return }
        $state.Busy = $true
        $state.StatusMsg = $StatusTitle

        $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
        foreach ($kv in $funcDefs.GetEnumerator()) {
            $iss.Commands.Add((New-Object System.Management.Automation.Runspaces.SessionStateFunctionEntry($kv.Key, $kv.Value.ToString())))
        }
        $rs = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace($iss)
        $rs.Open()
        $ps = [PowerShell]::Create()
        $ps.Runspace = $rs
        $null = $ps.AddScript($WorkScript)
        foreach ($a in $WorkArgs) { $null = $ps.AddArgument($a) }
        $state.ActivePs = $ps
        $state.ActiveAr = $ps.BeginInvoke()
    }

    $buildAuditRow = {
        param([string]$Severity, [bool]$IsOk, [string]$Title, [string]$Detail)
        $rowBd = New-Object Windows.Controls.Border
        $rowBd.BorderBrush = $brushConv.ConvertFrom('#1A1A22')
        $rowBd.BorderThickness = New-Object Windows.Thickness(0, 0, 0, 1)
        $rowBd.Padding = New-Object Windows.Thickness(8, 6, 8, 6)

        $g = New-Object Windows.Controls.Grid
        $c0 = New-Object Windows.Controls.ColumnDefinition; $c0.Width = New-Object Windows.GridLength(60)
        $c1 = New-Object Windows.Controls.ColumnDefinition; $c1.Width = New-Object Windows.GridLength(210)
        $c2 = New-Object Windows.Controls.ColumnDefinition; $c2.Width = New-Object Windows.GridLength(1, [Windows.GridUnitType]::Star)
        [void]$g.ColumnDefinitions.Add($c0)
        [void]$g.ColumnDefinitions.Add($c1)
        [void]$g.ColumnDefinitions.Add($c2)

        $pill = New-Object Windows.Controls.Border
        $pill.CornerRadius = New-Object Windows.CornerRadius(5)
        $pill.BorderThickness = New-Object Windows.Thickness(1)
        $pill.Width = 48
        $pill.Padding = New-Object Windows.Thickness(0, 2, 0, 2)
        $pill.HorizontalAlignment = 'Left'
        $pill.VerticalAlignment = 'Top'
        $pill.Margin = New-Object Windows.Thickness(0, 1, 0, 0)

        $pillTxt = New-Object Windows.Controls.TextBlock
        $pillTxt.FontFamily = New-Object Windows.Media.FontFamily('Consolas')
        $pillTxt.FontSize = 9.8
        $pillTxt.FontWeight = 'Bold'
        $pillTxt.HorizontalAlignment = 'Center'

        if ($IsOk) {
            $pill.Background  = $brushConv.ConvertFrom('#064E3B')
            $pill.BorderBrush = $brushConv.ConvertFrom('#059669')
            $pillTxt.Foreground = $brushConv.ConvertFrom('#34D399')
            $pillTxt.Text = 'OK'
        } elseif ($Severity -eq 'WARN') {
            $pill.Background  = $brushConv.ConvertFrom('#4C0519')
            $pill.BorderBrush = $brushConv.ConvertFrom('#E11D48')
            $pillTxt.Foreground = $brushConv.ConvertFrom('#FB7185')
            $pillTxt.Text = 'WARN'
        } else {
            $pill.Background  = $brushConv.ConvertFrom('#451A03')
            $pill.BorderBrush = $brushConv.ConvertFrom('#B45309')
            $pillTxt.Foreground = $brushConv.ConvertFrom('#FBBF24')
            $pillTxt.Text = 'TODO'
        }
        $pill.Child = $pillTxt
        [Windows.Controls.Grid]::SetColumn($pill, 0)
        [void]$g.Children.Add($pill)

        $titleTb = New-Object Windows.Controls.TextBlock
        $titleTb.Text = $Title
        $titleTb.FontSize = 11.8
        $titleTb.FontWeight = 'SemiBold'
        $titleTb.Foreground = $brushConv.ConvertFrom($(if ($Severity -eq 'WARN' -and -not $IsOk) { '#FDA4AF' } else { '#F4F4F5' }))
        $titleTb.TextWrapping = 'Wrap'
        $titleTb.Margin = New-Object Windows.Thickness(0, 0, 10, 0)
        $titleTb.VerticalAlignment = 'Top'
        [Windows.Controls.Grid]::SetColumn($titleTb, 1)
        [void]$g.Children.Add($titleTb)

        $detTb = New-Object Windows.Controls.TextBlock
        $detTb.Text = $Detail
        $detTb.FontSize = 11.2
        $detTb.Foreground = $brushConv.ConvertFrom($(if ($Severity -eq 'WARN' -and -not $IsOk) { '#FECDD3' } elseif ($IsOk) { '#A1A1AA' } else { '#D4D4D8' }))
        $detTb.TextWrapping = 'Wrap'
        $detTb.VerticalAlignment = 'Top'
        [Windows.Controls.Grid]::SetColumn($detTb, 2)
        [void]$g.Children.Add($detTb)

        $rowBd.Child = $g
        return $rowBd
    }

    $buildBloatRow = {
        param($app)
        $rowBd = New-Object Windows.Controls.Border
        $rowBd.BorderBrush = $brushConv.ConvertFrom('#1A1A22')
        $rowBd.BorderThickness = New-Object Windows.Thickness(0, 0, 0, 1)
        $rowBd.Padding = New-Object Windows.Thickness(8, 6, 8, 6)

        $g = New-Object Windows.Controls.Grid
        $c0 = New-Object Windows.Controls.ColumnDefinition; $c0.Width = New-Object Windows.GridLength(84)
        $c1 = New-Object Windows.Controls.ColumnDefinition; $c1.Width = New-Object Windows.GridLength(210)
        $c2 = New-Object Windows.Controls.ColumnDefinition; $c2.Width = New-Object Windows.GridLength(1, [Windows.GridUnitType]::Star)
        [void]$g.ColumnDefinitions.Add($c0)
        [void]$g.ColumnDefinitions.Add($c1)
        [void]$g.ColumnDefinitions.Add($c2)

        $isRun = ($app.State -eq 'RUNNING')
        $pill = New-Object Windows.Controls.Border
        $pill.CornerRadius = New-Object Windows.CornerRadius(5)
        $pill.BorderThickness = New-Object Windows.Thickness(1)
        $pill.Width = 74
        $pill.Padding = New-Object Windows.Thickness(0, 2, 0, 2)
        $pill.HorizontalAlignment = 'Left'
        $pill.VerticalAlignment = 'Top'
        $pill.Background  = $brushConv.ConvertFrom($(if ($isRun) { '#4C0519' } else { '#451A03' }))
        $pill.BorderBrush = $brushConv.ConvertFrom($(if ($isRun) { '#E11D48' } else { '#B45309' }))

        $pillTxt = New-Object Windows.Controls.TextBlock
        $pillTxt.FontFamily = New-Object Windows.Media.FontFamily('Consolas')
        $pillTxt.FontSize = 9.2
        $pillTxt.FontWeight = 'Bold'
        $pillTxt.HorizontalAlignment = 'Center'
        $pillTxt.Foreground = $brushConv.ConvertFrom($(if ($isRun) { '#FB7185' } else { '#FBBF24' }))
        $pillTxt.Text = if ($isRun) { 'RUNNING' } else { 'INSTALLED' }
        $pill.Child = $pillTxt
        [Windows.Controls.Grid]::SetColumn($pill, 0)
        [void]$g.Children.Add($pill)

        $midSp = New-Object Windows.Controls.StackPanel
        $midSp.Margin = New-Object Windows.Thickness(0, 0, 10, 0)
        $nameTb = New-Object Windows.Controls.TextBlock
        $nameTb.Text = $app.Name
        $nameTb.FontSize = 11.8
        $nameTb.FontWeight = 'SemiBold'
        $nameTb.Foreground = $brushConv.ConvertFrom('#F4F4F5')
        $nameTb.TextWrapping = 'Wrap'
        $impTb = New-Object Windows.Controls.TextBlock
        $impTb.Text = $app.Impact
        $impTb.FontFamily = New-Object Windows.Media.FontFamily('Consolas')
        $impTb.FontSize = 10
        $impTb.FontWeight = 'Bold'
        $impTb.Foreground = $brushConv.ConvertFrom($(if ($isRun -and $app.MaxPct -ge 8) { '#FB7185' } else { '#FBBF24' }))
        [void]$midSp.Children.Add($nameTb)
        [void]$midSp.Children.Add($impTb)
        [Windows.Controls.Grid]::SetColumn($midSp, 1)
        [void]$g.Children.Add($midSp)

        $detTb = New-Object Windows.Controls.TextBlock
        $detTb.Text = "$($app.Why)  ->  $($app.Action)"
        $detTb.FontSize = 11.2
        $detTb.Foreground = $brushConv.ConvertFrom('#A1A1AA')
        $detTb.TextWrapping = 'Wrap'
        [Windows.Controls.Grid]::SetColumn($detTb, 2)
        [void]$g.Children.Add($detTb)

        $rowBd.Child = $g
        return $rowBd
    }

    $applySnapshotToUi = {
        param($s)
        if (-not $s) { return }
        $isEs = ($script:UiLang -eq 'es')

        $ctl.TxtOs.Text = $s.OsCaption
        $ctl.TxtCs2Path.Text = if ($s.Cs2.Cs2Exe) { $s.Cs2.Cs2Dir } elseif ($isEs) { 'CS2 no detectado (aplica ajustes de Windows 11 y Red)' } else { 'CS2 not detected (still applies all Windows 11 & Network tweaks)' }

        # Circular Readiness Ring Gauge
        & $updateScoreRing ([int]$s.Score)

        # Card 1: CPU & Scheduler
        $ctl.TxtCpuName.Text = $s.CpuName
        $archTag = if ($s.CpuArchTag) { $s.CpuArchTag } elseif ($s.IsX3D) { 'AMD X3D' } elseif ($s.IsAmd) { 'AMD Ryzen' } elseif ($s.IsHybridIntel) { 'Intel Hybrid' } else { 'Desktop CPU' }
        & $setChipStyle $ctl.CpuArchBadge $ctl.TxtCpuArchTag $archTag.ToUpper() '#1E1B4B' '#4338CA' '#C7D2FE'
        $ctl.TxtCpuMeta.Text = "$($s.Cores)C / $($s.Threads)T  |  Plan: $($s.ActivePlanName)"
        if ($s.PowerOk) {
            & $setBarRatio $ctl.ColCpuFill $ctl.ColCpuRest $ctl.BarCpuFill 100 '#10B981'
            $ctl.TxtPowerMeta.Text = if ($isEs) { 'Planificador y USB/NVMe: Optimo' } else { 'Scheduler & Zero-Wake I/O: Optimal' }
            $ctl.TxtPowerMeta.Foreground = $brushConv.ConvertFrom('#34D399')
        } else {
            & $setBarRatio $ctl.ColCpuFill $ctl.ColCpuRest $ctl.BarCpuFill 45 '#F59E0B'
            $ctl.TxtPowerMeta.Text = if ($isEs) { 'Planificador pendiente de optimizar' } else { 'Power/NVMe/USB idle tuning recommended' }
            $ctl.TxtPowerMeta.Foreground = $brushConv.ConvertFrom('#FBBF24')
        }

        # Card 2: Graphics & Live Clocks + Temp/Load Meter
        $ctl.TxtGpuName.Text = $s.Gpu.Name
        if ($s.Gpu.IsNvidia) {
            $ctl.TxtGpuName.Foreground = $brushConv.ConvertFrom('#34D399')
            $ctl.TxtGpuClocks.Text = "Core: $($s.Gpu.LiveCoreMHz) | Mem: $($s.Gpu.LiveMemMHz)"
            $tNum = if ($null -ne $s.Gpu.LiveTempNum) { [int]$s.Gpu.LiveTempNum } else { 0 }
            $uNum = if ($null -ne $s.Gpu.LiveUtilPct) { [int]$s.Gpu.LiveUtilPct } else { 0 }
            $tCol = if ($tNum -ge 82) { '#F43F5E' } elseif ($tNum -ge 70) { '#F59E0B' } else { '#10B981' }
            $tBg  = if ($tNum -ge 82) { '#4C0519' } elseif ($tNum -ge 70) { '#451A03' } else { '#064E3B' }
            & $setChipStyle $ctl.GpuTempBadge $ctl.TxtGpuTempChip $(if ($tNum -gt 0) { "$tNum C" } else { 'NVIDIA' }) $tBg $tCol $(if ($tNum -ge 82) { '#FDA4AF' } elseif ($tNum -ge 70) { '#FBBF24' } else { '#34D399' })
            $meterPct = if ($uNum -gt 5) { $uNum } elseif ($tNum -gt 0) { [int][Math]::Min(100, [Math]::Round(($tNum / 90.0) * 100.0)) } else { 15 }
            & $setBarRatio $ctl.ColGpuFill $ctl.ColGpuRest $ctl.BarGpuFill $meterPct $tCol
            $ctl.TxtGpuTempPl.Text = "Load: $uNum%  |  PL: $($s.Gpu.LivePowerLimitW)  |  Drv $($s.Gpu.DriverVersion)"

            $p = $s.Gpu.OcProfile
            $ctl.TxtOcMatched.Text = "$($p.MatchedModel)"
            $ctl.TxtOcCurve.Text = "+$($p.CoreMHz) MHz Core  |  +$($p.MemMHz) MHz Mem  |  $($p.PowerLimit)% PL"
            $ctl.TxtOcNote.Text = if ($isEs) { 'NVML Nativo  |  Persistente al inicio  |  Sin Afterburner' } else { 'Native NVML  |  Persistent at boot  |  Zero Afterburner' }
            if ($s.Gpu.OcTaskRegistered) {
                & $setChipStyle $ctl.OcStatusBadge $ctl.LblOcOnly $(if ($isEs) { 'ACTIVO' } else { 'ACTIVE' }) '#064E3B' '#34D399' '#34D399'
                $ctl.TxtAbStatus.Text = if ($isEs) { 'OC persistente al inicio activo (0% consumo)' } else { 'Persistent Boot OC Active (0% overhead)' }
            } else {
                & $setChipStyle $ctl.OcStatusBadge $ctl.LblOcOnly $(if ($isEs) { 'LISTO' } else { 'READY' }) '#18181B' '#3F3F46' '#A1A1AA'
                $ctl.TxtAbStatus.Text = if ($isEs) { 'Incluido en Optimizar 1-Clic' } else { 'Included automatically in 1-Click Optimize' }
            }
            $ctl.BtnSmartOc.IsEnabled = (-not $state.Busy)
            $ctl.BtnRevertOc.IsEnabled = (-not $state.Busy)
        } else {
            $ctl.TxtGpuName.Foreground = $brushConv.ConvertFrom('#FBBF24')
            $ctl.TxtGpuClocks.Text = "$($s.Gpu.Vendor) GPU"
            & $setChipStyle $ctl.GpuTempBadge $ctl.TxtGpuTempChip $s.Gpu.Vendor.ToUpper() '#18181B' '#3F3F46' '#FBBF24'
            & $setBarRatio $ctl.ColGpuFill $ctl.ColGpuRest $ctl.BarGpuFill 100 '#6366F1'
            $ctl.TxtGpuTempPl.Text = "Driver: $($s.Gpu.DriverVersion)"
            $ctl.TxtOcMatched.Text = "$($s.Gpu.Vendor) GPU Detected"
            $ctl.TxtOcCurve.Text = if ($isEs) { 'Auto-OC NVIDIA Omitido (Seguro)' } else { 'NVIDIA Auto-OC Safely Skipped' }
            $ctl.TxtOcNote.Text = if ($isEs) { 'Todos los ajustes de Windows 11, CS2 y Red aplican 100%' } else { 'All Windows 11, CS2 & Network tweaks apply 100%' }
            $ctl.TxtAbStatus.Text = if ($isEs) { 'Proteccion activa (solo GPUs NVIDIA)' } else { 'Safe guard active (NVIDIA GPUs only)' }
            & $setChipStyle $ctl.OcStatusBadge $ctl.LblOcOnly $(if ($isEs) { 'OMITIDO' } else { 'SKIPPED' }) '#451A03' '#F59E0B' '#FBBF24'
            $ctl.BtnSmartOc.IsEnabled = $false
            $ctl.BtnRevertOc.IsEnabled = $false
        }

        # Card 3: Memory & Live RAM Usage Meter
        $ramSpeedStr = if ($s.RamSpeed -gt 0) { "$($s.RamType)-$($s.RamSpeed)" } else { "$($s.RamType)" }
        $ctl.TxtRamTotal.Text = "$($s.RamGb) GB $ramSpeedStr"
        if ($s.RamSpeed -gt 0 -and $s.ExpoOk) {
            & $setChipStyle $ctl.ExpoBadge $ctl.TxtExpoChip 'EXPO/XMP OK' '#064E3B' '#059669' '#34D399'
        } elseif ($s.RamSpeed -gt 0) {
            & $setChipStyle $ctl.ExpoBadge $ctl.TxtExpoChip $(if ($isEs) { 'ACTIVAR EXPO' } else { 'ENABLE EXPO' }) '#451A03' '#B45309' '#FBBF24'
        } else {
            & $setChipStyle $ctl.ExpoBadge $ctl.TxtExpoChip 'RAM' '#18181B' '#3F3F46' '#A1A1AA'
        }
        $usedGb = if ($null -ne $s.UsedRamGb) { $s.UsedRamGb } else { [math]::Round([math]::Max(0, $s.RamGb - $s.FreeRamGb), 1) }
        $usedPct = if ($null -ne $s.RamUsedPct) { [int]$s.RamUsedPct } elseif ($s.RamGb -gt 0) { [int][math]::Round(($usedGb / $s.RamGb) * 100) } else { 0 }
        $ramCol = if ($usedPct -ge 85) { '#F43F5E' } elseif ($usedPct -ge 65) { '#F59E0B' } else { '#10B981' }
        & $setBarRatio $ctl.ColRamFill $ctl.ColRamRest $ctl.BarRamFill $usedPct $ramCol
        $ctl.TxtRamFree.Text = if ($isEs) { "Uso: $usedGb / $($s.RamGb) GB ($usedPct%)  |  Libre: $($s.FreeRamGb) GB" } else { "Used: $usedGb / $($s.RamGb) GB ($usedPct%)  |  Free: $($s.FreeRamGb) GB" }
        $sensStr = if ($s.RunningSensors.Count -eq 0) { if ($isEs) { 'Limpio' } else { 'Clean' } } else { "$($s.RunningSensors.Count) polling" }
        $ctl.TxtStorage.Text = "SSD/NVMe: $(if ($s.HasSsd) { 'OK' } else { 'HDD' })  |  Sensors: $sensStr"

        # Card 4: Network & Anti-Cheat (with Ethernet vs Wi-Fi Competitive Pill)
        $connType = if ($s.ConnectionType) { [string]$s.ConnectionType } elseif ($s.Nic) { 'Ethernet' } elseif ($s.WifiActive) { 'WiFi' } else { 'Offline' }
        if ($s.IsGamingOnWifi -or $connType -eq 'WiFi') {
            & $setChipStyle $ctl.ConnModeBadge $ctl.TxtConnModeChip $(if ($isEs) { 'WI-FI - USA CABLE' } else { 'WI-FI - USE ETHERNET' }) '#4C0519' '#E11D48' '#FB7185'
            $wName = if ($s.WifiAdapter) { "$($s.WifiAdapter.Name) ($($s.WifiAdapter.LinkSpeed))" } else { 'Wi-Fi Active' }
            $ctl.TxtNetSummary.Text = $wName
            $ctl.TxtNetSummary.Foreground = $brushConv.ConvertFrom('#FDA4AF')
        } elseif ($s.Nic) {
            $cLbl = if ($connType -eq 'Ethernet+WiFi') { "WIRED + WI-FI" } else { "WIRED $($s.Nic.LinkSpeed)" }
            & $setChipStyle $ctl.ConnModeBadge $ctl.TxtConnModeChip $cLbl '#064E3B' '#059669' '#34D399'
            $ctl.TxtNetSummary.Text = "$($s.Nic.Name) ($($s.Nic.LinkSpeed))"
            $ctl.TxtNetSummary.Foreground = $brushConv.ConvertFrom('#F4F4F5')
        } else {
            & $setChipStyle $ctl.ConnModeBadge $ctl.TxtConnModeChip 'OFFLINE' '#18181B' '#3F3F46' '#A1A1AA'
            $ctl.TxtNetSummary.Text = 'No Active NIC'
            $ctl.TxtNetSummary.Foreground = $brushConv.ConvertFrom('#A1A1AA')
        }
        $ctl.TxtTcpStatus.Text = "TCP: $($s.Congestion)  |  Loopback Safe: $(if ($s.LoopbackSafe) { 'ON' } else { 'OFF' })"

        & $setChipStyle $ctl.BadgeVbs $ctl.TxtVbsChip $(if ($s.VbsOn) { 'VBS ON' } else { 'VBS OFF' }) $(if ($s.VbsOn) { '#064E3B' } else { '#18181B' }) $(if ($s.VbsOn) { '#059669' } else { '#3F3F46' }) $(if ($s.VbsOn) { '#34D399' } else { '#A1A1AA' })
        & $setChipStyle $ctl.BadgeDefender $ctl.TxtDefChip $(if ($s.DefenderOn) { 'RTP ON' } else { 'RTP OFF' }) $(if ($s.DefenderOn) { '#064E3B' } else { '#451A03' }) $(if ($s.DefenderOn) { '#059669' } else { '#B45309' }) $(if ($s.DefenderOn) { '#34D399' } else { '#FBBF24' })
        & $setChipStyle $ctl.BadgeFaceit $ctl.TxtFaceitChip $(if ($s.FaceitPresent) { 'FACEIT OK' } else { 'FACEIT --' }) $(if ($s.FaceitPresent) { '#1E1B4B' } else { '#18181B' }) $(if ($s.FaceitPresent) { '#4F46E5' } else { '#3F3F46' }) $(if ($s.FaceitPresent) { '#C7D2FE' } else { '#71717A' })

        # Structured Audit Checklist Rows
        $ctl.LstChecklist.Items.Clear()
        foreach ($item in $s.Checklist) {
            $sev = if ($item.Severity) { [string]$item.Severity } elseif ($item.Ok) { 'OK' } else { 'TODO' }
            $row = & $buildAuditRow $sev ([bool]$item.Ok) ([string]$item.Category) ([string]$item.Detail)
            [void]$ctl.LstChecklist.Items.Add($row)
        }

        $passCnt = if ($null -ne $s.AuditPassedCount) { [int]$s.AuditPassedCount } else { @($s.Checklist | Where-Object { $_.Ok }).Count }
        $totCnt  = if ($null -ne $s.AuditTotalCount) { [int]$s.AuditTotalCount } else { $s.Checklist.Count }
        $todoCnt = [Math]::Max(0, $totCnt - $passCnt)
        if ($todoCnt -eq 0 -and $totCnt -gt 0) {
            & $setChipStyle $ctl.AuditSummaryBadge $ctl.TxtAuditCounts "$passCnt/$totCnt PASS" '#064E3B' '#059669' '#34D399'
        } else {
            & $setChipStyle $ctl.AuditSummaryBadge $ctl.TxtAuditCounts "$passCnt PASS | $todoCnt TODO" '#451A03' '#B45309' '#FBBF24'
        }

        # Baseline Locked Badge
        if ($s.HasBackup) {
            & $setChipStyle $ctl.BaselineBadge $ctl.TxtBaselineChip $(if ($isEs) { 'BASE BLOQUEADA' } else { 'BASELINE LOCKED' }) '#064E3B' '#059669' '#34D399'
        } else {
            & $setChipStyle $ctl.BaselineBadge $ctl.TxtBaselineChip $(if ($isEs) { 'SIN COPIA BASE' } else { 'NO BASELINE YET' }) '#451A03' '#B45309' '#FBBF24'
        }

        # Right-column Live Hygiene Footer Well
        $svcT = if ($null -ne $s.ServicesTunedCount) { "$($s.ServicesTunedCount)/$($s.ServicesTotalCount)" } else { '--/--' }
        $tskT = if ($null -ne $s.TasksDisabledCount) { "$($s.TasksDisabledCount)/$($s.TasksTotalCount)" } else { '--/--' }
        $ctl.TxtHygieneSvc.Text  = if ($isEs) { "Servicios: $svcT" } else { "Services: $svcT" }
        $ctl.TxtHygieneTask.Text = if ($isEs) { "Tareas OFF: $tskT" } else { "Tasks Off: $tskT" }
        if ($s.IsLaptop -or $s.HasBattery) {
            $ctl.TxtHygieneHib.Text = 'Hibernate: Protected'
            $ctl.TxtHygieneHib.Foreground = $brushConv.ConvertFrom('#34D399')
        } else {
            $ctl.TxtHygieneHib.Text = if ($s.HibernateOff) { 'Hibernate: OFF' } else { 'Hibernate: ON' }
            $ctl.TxtHygieneHib.Foreground = $brushConv.ConvertFrom($(if ($s.HibernateOff) { '#34D399' } else { '#A1A1AA' }))
        }
        $ctl.TxtHygienePrn.Text  = if ($s.HasPhysicalPrinter) { if ($isEs) { 'Impresora: Activa' } else { 'Printer: Protected' } } else { if ($isEs) { 'Impresora: Ninguna' } else { 'Printer: None' } }

        # Conditional Penalty Software Tab & Structured Rows
        if ($s.FpsDrainAudit) {
            $fd = $s.FpsDrainAudit
            if ($fd.TotalCount -gt 0) {
                $ctl.BtnTabBloat.Visibility = 'Visible'
                $lblP = if ($isEs) { 'Apps Penalizadoras' } else { 'Penalty Software' }
                $ctl.BtnTabBloat.Content = "$lblP ($($fd.TotalCount) | ~$($fd.EstMinPct)-$($fd.EstMaxPct)%)"
                $ctl.BtnTabBloat.Foreground = $brushConv.ConvertFrom($(if ($fd.RunningCount -gt 0) { '#FB923C' } else { '#FBBF24' }))
                $ctl.TxtBloatSummary.Foreground = $brushConv.ConvertFrom($(if ($fd.RunningCount -gt 0) { '#FB923C' } else { '#FBBF24' }))
                $ctl.TxtBloatSummary.Text = "$($fd.SummaryText)  |  Only showing installed apps. Never auto-uninstalled."
                $ctl.LstBloat.Items.Clear()
                foreach ($app in $fd.Items) {
                    $bRow = & $buildBloatRow $app
                    [void]$ctl.LstBloat.Items.Add($bRow)
                }
            } else {
                $ctl.BtnTabBloat.Visibility = 'Collapsed'
                if ($ctl.PanelBloat.Visibility -eq 'Visible') {
                    $ctl.AuditListWell.Visibility    = 'Visible'
                    $ctl.PanelBloat.Visibility       = 'Collapsed'
                    $ctl.BtnOpenUninstall.Visibility = 'Collapsed'
                }
            }
        }
        if ($s.Checklist) {
            $audLbl = if ($isEs) { & $u 'Auditor\u00EDa Windows 11' } else { 'Windows 11 Audit' }
            $ctl.BtnTabAudit.Content = "$audLbl ($($s.Checklist.Count))"
        }
        & $syncButtonStates
    }

    $triggerScan = {
        & $runInBackground 'Scanning hardware, GPU OC match, and Windows 11 CS2 state...' {
            param($st)
            # Capture & lock the user's pristine pre-tool baseline automatically on first Admin launch (write-once, ReadOnly forever)
            $bakFile = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'baseline_backup.json'
            if (Test-IsAdmin) {
                $null = Invoke-RemediateLegacyUnsafeOcTasks -LogQueue $st.LogQueue
            }
            if ((Test-IsAdmin) -and -not (Test-Path $bakFile)) {
                $null = Save-BaselineOnce -LogQueue $st.LogQueue
            }
            $st.Snapshot = Get-SystemAuditSnapshot
            $st.SnapDirty = $true
            $bakInfo = if ($st.Snapshot.HasBackup) {
                $dtStr = ''
                try {
                    $bObj = Get-Content -Path $bakFile -Raw -ErrorAction SilentlyContinue | ConvertFrom-Json
                    if ($bObj -and $bObj.SavedAt) { $dtStr = " ($([DateTime]::Parse($bObj.SavedAt).ToString('yyyy-MM-dd HH:mm')))" }
                } catch {}
                "Original Pre-Tool Snapshot Locked$dtStr (Factory Revert always restores it)"
            } else { 'Open as Admin to lock original pre-tool snapshot before any change' }
            $st.StatusMsg = "Ready. $bakInfo"
        } @($state)
    }

    $ensureAdminOrElevate = {
        if (Test-IsAdmin) { return $true }
        $ans = [Windows.MessageBox]::Show(
            "Administrator privileges are required to apply or revert system optimizations.`n`nRelaunch WinCS2Lab as Administrator now?",
            'WinCS2Lab - Administrator Required',
            [Windows.MessageBoxButton]::YesNo,
            [Windows.MessageBoxImage]::Information
        )
        if ($ans -eq [Windows.MessageBoxResult]::Yes) {
            try {
                if ($PSCommandPath -and (Test-Path $PSCommandPath)) {
                    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
                } else {
                    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm https://raw.githubusercontent.com/WinOptimusPrime/WinCS2Lab/main/WinCS2Lab.ps1 | iex`""
                }
                $win.Close()
            } catch {}
        }
        return $false
    }

    # Wire up Audit / Penalty Software tabs
    $ctl.BtnTabAudit.Add_Click({
        $ctl.AuditListWell.Visibility    = 'Visible'
        $ctl.PanelBloat.Visibility       = 'Collapsed'
        $ctl.BtnOpenUninstall.Visibility = 'Collapsed'
        $ctl.BtnTabAudit.Background      = $brushConv.ConvertFrom('#1E1B4B')
        $ctl.BtnTabAudit.BorderBrush     = $brushConv.ConvertFrom('#6366F1')
        $ctl.BtnTabBloat.Background      = $brushConv.ConvertFrom('#18181B')
        $ctl.BtnTabBloat.BorderBrush     = $brushConv.ConvertFrom('#3F3F46')
    })
    $ctl.BtnTabBloat.Add_Click({
        $ctl.AuditListWell.Visibility    = 'Collapsed'
        $ctl.PanelBloat.Visibility       = 'Visible'
        $ctl.BtnOpenUninstall.Visibility = 'Visible'
        $ctl.BtnTabBloat.Background      = $brushConv.ConvertFrom('#1E1B4B')
        $ctl.BtnTabBloat.BorderBrush     = $brushConv.ConvertFrom('#6366F1')
        $ctl.BtnTabAudit.Background      = $brushConv.ConvertFrom('#18181B')
        $ctl.BtnTabAudit.BorderBrush     = $brushConv.ConvertFrom('#3F3F46')
    })
    $ctl.BtnOpenUninstall.Add_Click({
        try { Start-Process 'ms-settings:appsfeatures' } catch {}
    })
    $ctl.BtnRescan.Add_Click({
        $state.LastActionTag = 'Rescan'
        & $triggerScan
    })

    $ctl.BtnCustomize.Add_Click({
        $cReader = New-Object System.Xml.XmlNodeReader ([xml]$script:CustomizeXaml)
        $dlg = [Windows.Markup.XamlReader]::Load($cReader)
        Set-WindowDarkTitleBar -Window $dlg
        $dlg.Owner = $win

        $shouldCore0 = if ($state.Snapshot -and $state.Snapshot.CpuTopology) { [bool]$state.Snapshot.CpuTopology.ShouldDefaultNoCore0 } else { Test-Is8Core16ThreadOrHigher }
        if ($script:UiLang -eq 'es') {
            $dlg.Title = & $u 'Personalizar M\u00F3dulos en 1 Clic - WinCS2Lab v3.0'
            $dlg.FindName('ModTitle').Text = & $u 'Personalizar M\u00F3dulos de Optimizaci\u00F3n (1 Clic)'
            $dlg.FindName('ModSub').Text   = if ($shouldCore0) {
                & $u 'Los 15 m\u00F3dulos \u00F3ptimos est\u00E1n marcados por defecto; desmarca cualquiera que prefieras omitir.'
            } else {
                & $u '14 mejoras universales marcadas por defecto; Core 0 OFF es opcional en tu topolog\u00EDa CPU.'
            }
            $dlg.FindName('BtnSelectAll').Content       = 'Recomendados por Defecto'
            $dlg.FindName('BtnFpsOnly').Content         = 'Solo FPS (Sin Red)'
            $dlg.FindName('BtnSaveCustomize').Content   = 'Guardar y Cerrar'
            $dlg.FindName('OptPowerAndUsb').Content     = & $u 'Plan de Energ\u00EDa, Intel Thread Director / AMD X3D, NVMe, PCIe ASPM y USB'
            $dlg.FindName('OptMouseAndKeys').Content    = & $u 'Rat\u00F3n Sin Aceleraci\u00F3n, Teclado R\u00E1pido y Sin StickyKeys'
            $dlg.FindName('OptDisplayAndGame').Content  = & $u 'Pantalla Hz M\u00E1x., MPO, HAGS, High DPI CS2, Flip-Model + VRR y Modo Juego'
            $dlg.FindName('OptCs2VideoOptimal').Content = & $u 'V\u00EDdeo \u00D3ptimo CS2, Prioridad Alta CPU (FACEIT Seguro) y Reflex'
            $dlg.FindName('SubCs2VideoOptimal').Text    = & $u 'Aplica Prioridad Alta CPU segura para FACEIT (IFEO=3 + -high), MSAA<=2x, AO/VSync/FSR=OFF, HDR=Rendimiento (si HDR Rendimiento empeora los visuales o ves el v\u00EDdeo granulado, c\u00E1mbialo a Calidad en CS2), Sombras Din\u00E1micas=Todas y Detalles Bajos. En 8C/16T+ a <=1280x960 desactiva Reflex + a\u00F1ade -noreflex.'
            $dlg.FindName('OptCleanShell').Content      = & $u 'Privacidad y Shell Win11 (115+ Pol\u00EDticas), Steam WebView, IA/Recall y Edge'
            $dlg.FindName('OptSafeDebloat').Content     = 'Limpieza Segura de Bloatware (29 Apps) y Windows Recall'
            $dlg.FindName('OptRamKernelMsi').Content    = 'RAM (Hibernar/Superfetch OFF), Kernel, PCIe MSI y Exclusiones Defender'
            $dlg.FindName('OptServicesAndTasks').Content = 'Servicios Seguros (40+, Impresora/Wi-Fi Protegidos) y 75 Tareas'
            $dlg.FindName('OptNvidiaDrs').Content       = 'Perfil Driver NVIDIA (NVAPI DRS para cs2.exe - Reflex Seguro)'
            $dlg.FindName('OptSmartGpuOc').Content      = 'Auto-OC GPU NVIDIA Persistente (Driver Nativo NVML - Sin Afterburner)'
            $dlg.FindName('OptNetworkBbr2').Content     = 'Ethernet Universal Bajo Jitter + MSI-X Prioridad Alta + Win11 BBRv2 Seguro'
            $dlg.FindName('OptCloudflareDns').Content   = 'DNS Cloudflare IPv4 e IPv6 (1.1.1.1 / 1.0.0.1)'
            $dlg.FindName('OptCleanShaderCaches').Content = 'Limpiar Todos los Shaders (DirectX, NVIDIA/AMD/Intel Arc y CS2 730)'
            $dlg.FindName('OptCore0Shortcut').Content   = if ($shouldCore0) {
                'Steam y CS2 Sin Core 0 (Consciente de Topologia 8C+ / 8P+)'
            } else {
                & $u '[Opcional - Puede no ser \u00F3ptimo en tu CPU] Abrir Steam y CS2 Sin Core 0'
            }
            $dlg.FindName('OptLockLink1Gbps').Content   = 'Negociar 1.0 Gbps Full Duplex (Menor Jitter y Bufferbloat en NICs 2.5GbE+)'
        } elseif (-not $shouldCore0) {
            $dlg.FindName('ModSub').Text = '14 universal improvements are checked by default; Core 0 exclusion is opt-in on <8C / <8P CPUs.'
            $dlg.FindName('OptCore0Shortcut').Content = '[Optional - May Not Be Optimal on Your CPU] Launch Steam & CS2 Without Core 0'
        }
        if (-not $shouldCore0) {
            $dlg.FindName('OptCore0Shortcut').Foreground = $brushConv.ConvertFrom('#FBBF24')
        }

        $map = [ordered]@{
            PowerAndUsb       = $dlg.FindName('OptPowerAndUsb')
            MouseAndKeys      = $dlg.FindName('OptMouseAndKeys')
            DisplayAndGame    = $dlg.FindName('OptDisplayAndGame')
            Cs2VideoOptimal   = $dlg.FindName('OptCs2VideoOptimal')
            CleanShell        = $dlg.FindName('OptCleanShell')
            SafeDebloat       = $dlg.FindName('OptSafeDebloat')
            RamKernelMsi      = $dlg.FindName('OptRamKernelMsi')
            ServicesAndTasks  = $dlg.FindName('OptServicesAndTasks')
            NvidiaDrs         = $dlg.FindName('OptNvidiaDrs')
            SmartGpuOc        = $dlg.FindName('OptSmartGpuOc')
            NetworkBbr2       = $dlg.FindName('OptNetworkBbr2')
            CloudflareDns     = $dlg.FindName('OptCloudflareDns')
            CleanShaderCaches = $dlg.FindName('OptCleanShaderCaches')
            Core0Shortcut     = $dlg.FindName('OptCore0Shortcut')
            LockLink1Gbps     = $dlg.FindName('OptLockLink1Gbps')
        }
        foreach ($k in $map.Keys) { $map[$k].IsChecked = [bool]$selectedOptions[$k] }

        $dlg.FindName('BtnSelectAll').Add_Click({
            $defs = Get-DefaultOptimizeOptions
            foreach ($k in $map.Keys) { $map[$k].IsChecked = [bool]$defs[$k] }
        })
        $dlg.FindName('BtnFpsOnly').Add_Click({
            foreach ($k in $map.Keys) { $map[$k].IsChecked = ($k -notin @('NetworkBbr2','CloudflareDns','LockLink1Gbps')) }
        })
        $dlg.FindName('BtnSaveCustomize').Add_Click({
            foreach ($k in $map.Keys) { $selectedOptions[$k] = [bool]$map[$k].IsChecked }
            $doneActions['Customize'] = $true
            & $syncButtonStates
            $dlg.DialogResult = $true
            $dlg.Close()
        })
        $null = $dlg.ShowDialog()
    })

    $ctl.BtnOptimizeAll.Add_Click({
        if (-not (& $ensureAdminOrElevate)) { return }
        $state.LastActionTag = 'OptimizeAll'
        $optCopy = @{}
        foreach ($k in $selectedOptions.Keys) { $optCopy[$k] = [bool]$selectedOptions[$k] }
        & $runInBackground 'Applying 1-Click Windows 11 CS2 Optimizations...' {
            param($st, $opts)
            $res = Invoke-FullCs2OptimizeAction -Options $opts -LogQueue $st.LogQueue
            $st.Snapshot = Get-SystemAuditSnapshot
            $st.SnapDirty = $true
            $st.StatusMsg = $res
        } @($state, $optCopy)
    })

    $ctl.BtnSmartOc.Add_Click({
        if (-not (& $ensureAdminOrElevate)) { return }
        $state.LastActionTag = 'SmartOc'
        & $runInBackground 'Applying Native Persistent NVIDIA Auto-OC (Zero Afterburner)...' {
            param($st)
            $res = Invoke-SmartNvidiaOverclockAction -PersistAtLogon $true -LogQueue $st.LogQueue
            $st.Snapshot = Get-SystemAuditSnapshot
            $st.SnapDirty = $true
            $st.StatusMsg = $res
        } @($state)
    })

    $ctl.BtnRevertOc.Add_Click({
        if (-not (& $ensureAdminOrElevate)) { return }
        $state.LastActionTag = 'RevertOc'
        & $runInBackground 'Reverting NVIDIA GPU to 100% Stock...' {
            param($st)
            $res = Invoke-RevertNvidiaOverclockAction -LogQueue $st.LogQueue
            $st.Snapshot = Get-SystemAuditSnapshot
            $st.SnapDirty = $true
            $st.StatusMsg = $res
        } @($state)
    })

    $ctl.BtnRevertAll.Add_Click({
        if (-not (& $ensureAdminOrElevate)) { return }
        $snapDate = ''
        $bakFileUi = Join-Path $script:DataDir 'baseline_backup.json'
        if (Test-Path $bakFileUi) {
            try {
                $bObjUi = Get-Content -Path $bakFileUi -Raw -ErrorAction SilentlyContinue | ConvertFrom-Json
                if ($bObjUi -and $bObjUi.SavedAt) { $snapDate = "`n`nLocked Pre-Tool Snapshot: $([DateTime]::Parse($bObjUi.SavedAt).ToString('yyyy-MM-dd HH:mm'))" }
            } catch {}
        }
        $ans = [Windows.MessageBox]::Show(
            "Restore every Windows setting, service, scheduled task, hibernate state, network property, CS2 config, Steam shortcut, and GPU clock back to your ORIGINAL settings captured before WinCS2Lab made any changes?$snapDate`n`n(Your original snapshot stays locked read-only and is never overwritten by repeated optimizations.)",
            'WinCS2Lab - Confirm Factory Revert to Original Baseline',
            [Windows.MessageBoxButton]::YesNo,
            [Windows.MessageBoxImage]::Question
        )
        if ($ans -ne [Windows.MessageBoxResult]::Yes) { return }
        $state.LastActionTag = 'RevertAll'
        & $runInBackground 'Reverting all settings to original baseline...' {
            param($st)
            $res = Invoke-FactoryRevertAction -LogQueue $st.LogQueue
            $st.Snapshot = Get-SystemAuditSnapshot
            $st.SnapDirty = $true
            $st.StatusMsg = $res
        } @($state)
    })

    $ctl.BtnSteamAffinity.Add_Click({
        $state.LastActionTag = 'SteamAffinity'
        & $runInBackground 'Restarting Steam cleanly without Core 0...' {
            param($st)
            $st.StatusMsg = Invoke-LaunchSteamNoCore0Action -LogQueue $st.LogQueue
        } @($state)
    })

    $ctl.BtnMatchMode.Add_Click({
        $state.LastActionTag = 'MatchMode'
        & $runInBackground 'Running CS2 Match Mode (freeing RAM & trimming idle apps)...' {
            param($st)
            $res = Invoke-MatchModeAction -LogQueue $st.LogQueue
            $st.Snapshot = Get-SystemAuditSnapshot
            $st.SnapDirty = $true
            $st.StatusMsg = $res
        } @($state)
    })

    $ctl.BtnCleanCaches.Add_Click({
        $state.LastActionTag = 'CleanCaches'
        & $runInBackground 'Cleaning GPU shader & temporary caches...' {
            param($st)
            $st.StatusMsg = Invoke-CleanCachesAction -LogQueue $st.LogQueue
        } @($state)
    })

    $ctl.BtnOpenJitterLab.Add_Click({
        try {
            $wjlDir = Join-Path $env:USERPROFILE 'WinJitterLab'
            if (-not (Test-Path $wjlDir)) { New-Item -Path $wjlDir -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null }
            Set-Content -Path (Join-Path $wjlDir 'lang.txt') -Value $script:UiLang -Encoding ASCII -Force -ErrorAction SilentlyContinue
            Start-Process -FilePath 'powershell.exe' -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm https://raw.githubusercontent.com/WinOptimusPrime/WinJitterLab/main/WinJitterLab.ps1 | iex`""
            $state.StatusMsg = if ($script:UiLang -eq 'es') { 'Abriendo WinJitterLab (Telemetria 60Hz y Bufferbloat)...' } else { 'Launching companion tool WinJitterLab (60Hz Ping & Bufferbloat)...' }
            $doneActions['OpenJitterLab'] = $true
            & $syncButtonStates
        } catch {}
    })

    # 120ms UI refresh timer
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(120)
    $timer.Add_Tick({
        # Drain log lines
        $line = $null
        $appended = $false
        while ($state.LogQueue.TryDequeue([ref]$line)) {
            $ctl.TxtLog.AppendText("$line`r`n")
            $appended = $true
        }
        if ($appended) { $ctl.TxtLog.ScrollToEnd() }

        # Check background worker completion
        if ($state.Busy -and $state.ActiveAr -and $state.ActiveAr.IsCompleted) {
            try {
                $null = $state.ActivePs.EndInvoke($state.ActiveAr)
                if ($state.ActivePs.Streams.Error.Count -gt 0) {
                    foreach ($e in $state.ActivePs.Streams.Error) {
                        $ctl.TxtLog.AppendText("[WARN] $($e.Exception.Message)`r`n")
                    }
                    $ctl.TxtLog.ScrollToEnd()
                }
            } catch {
                $ctl.TxtLog.AppendText("[ERROR] $($_.Exception.Message)`r`n")
                $ctl.TxtLog.ScrollToEnd()
            } finally {
                try { $state.ActivePs.Runspace.Close(); $state.ActivePs.Dispose() } catch {}
                $state.ActivePs = $null
                $state.ActiveAr = $null
                $state.Busy = $false
                $tagDone = [string]$state.LastActionTag
                $state.LastActionTag = ''
                if ($tagDone -and ($state.StatusMsg -notmatch '^\[(ERROR|ADMIN REQUIRED)\]')) {
                    $doneActions[$tagDone] = $true
                    if ($tagDone -eq 'OptimizeAll') { $doneActions['RevertAll'] = $false; $doneActions['RevertOc'] = $false }
                    if ($tagDone -eq 'RevertAll')   { $doneActions['OptimizeAll'] = $false; $doneActions['SmartOc'] = $false; $doneActions['RevertOc'] = $false }
                    if ($tagDone -eq 'SmartOc')     { $doneActions['RevertOc'] = $false; $doneActions['RevertAll'] = $false }
                    if ($tagDone -eq 'RevertOc')    { $doneActions['SmartOc'] = $false }
                    & $syncButtonStates
                }
            }
        }

        $ctl.TxtFooter.Text = $state.StatusMsg
        $ctl.BarBusyWrap.Visibility = if ($state.Busy) { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }

        $canClick = (-not $state.Busy)
        foreach ($btnName in @('BtnOptimizeAll','BtnCustomize','BtnRescan','BtnRevertAll','BtnSteamAffinity','BtnMatchMode','BtnCleanCaches')) {
            $ctl[$btnName].IsEnabled = $canClick
        }
        if ($state.Snapshot) {
            $ctl.BtnSmartOc.IsEnabled  = ($canClick -and $state.Snapshot.Gpu.IsNvidia)
            $ctl.BtnRevertOc.IsEnabled = ($canClick -and $state.Snapshot.Gpu.IsNvidia)
        }

        if ($state.SnapDirty) {
            $state.SnapDirty = $false
            & $applySnapshotToUi $state.Snapshot
        }
    })

    $win.Add_Closing({
        $timer.Stop()
        if ($state.ActivePs) {
            try { $state.ActivePs.Stop(); $state.ActivePs.Runspace.Close(); $state.ActivePs.Dispose() } catch {}
        }
    })

    & $applyUiLanguage $script:UiLang $false
    $ctl.TxtLog.AppendText("WinCS2Lab v$($script:Version) ready. Backups stored in: $($script:DataDir)`r`n")
    $timer.Start()
    & $triggerScan
    $null = $win.ShowDialog()
}

#endregion

#region --- CLI / Headless Entry Points ---

function Show-CliAudit {
    $s = Get-SystemAuditSnapshot
    Write-Host "`n=== WinCS2Lab v$($script:Version) System Audit (Readiness: $($s.Score)%) ===" -ForegroundColor Cyan
    Write-Host "  OS      : $($s.OsCaption)"
    Write-Host "  CPU     : $($s.CpuName) ($($s.Cores)C/$($s.Threads)T | $($s.CpuArchTag))"
    Write-Host "  GPU     : $($s.Gpu.Name) (NVIDIA=$($s.Gpu.IsNvidia) | Core=$($s.Gpu.LiveCoreMHz) | Mem=$($s.Gpu.LiveMemMHz) | Util=$($s.Gpu.LiveUtilPct)% | Temp=$($s.Gpu.LiveTempC))"
    if ($s.Gpu.IsNvidia -and $s.Gpu.OcProfile) {
        $p = $s.Gpu.OcProfile
        Write-Host "  SmartOC : [$($p.MatchedModel)] +$($p.CoreMHz) Core / +$($p.MemMHz) Mem / $($p.PowerLimit)% PL" -ForegroundColor Green
    }
    Write-Host "  RAM     : $($s.RamGb) GB ($($s.UsedRamGb) GB Used / $($s.RamUsedPct)% | $($s.FreeRamGb) GB Free) | $($s.RamType)-$($s.RamSpeed) (EXPO/XMP OK=$($s.ExpoOk)) | SSD/NVMe=$($s.HasSsd)"
    Write-Host "  Sensors : $(if ($s.RunningSensors.Count -eq 0) { 'Clean (0 polling apps)' } else { 'Active: ' + ($s.RunningSensors -join ', ') })"
    Write-Host "  CS2     : $(if ($s.Cs2.Cs2Exe) { $s.Cs2.Cs2Exe } else { 'Not found' })"
    $netLine = if ($s.Nic) { "$($s.Nic.Name) ($($s.Nic.LinkSpeed))" } elseif ($s.WifiAdapter) { "Wi-Fi: $($s.WifiAdapter.Name) ($($s.WifiAdapter.LinkSpeed)) [USE ETHERNET]" } else { 'None' }
    Write-Host "  Network : $netLine | Mode=$($s.ConnectionType) | TCP=$($s.Congestion) | LoopbackSafe=$($s.LoopbackSafe)"
    Write-Host "  Safety  : VBS/HVCI=$($s.VbsOn) | DefenderRTP=$($s.DefenderOn) | FACEIT=$($s.FaceitPresent) | PhysPrinter=$($s.HasPhysicalPrinter)"
    Write-Host ""
    foreach ($c in $s.Checklist) {
        $col = if ($c.Ok) { 'Green' } elseif ($c.Severity -eq 'WARN') { 'Red' } else { 'Yellow' }
        $tag = if ($c.Ok) { '[OK]  ' } elseif ($c.Severity -eq 'WARN') { '[WARN]' } else { '[TODO]' }
        Write-Host ("  {0} {1,-34} {2}" -f $tag, $c.Category, $c.Detail) -ForegroundColor $col
    }
    if ($s.FpsDrainAudit -and $s.FpsDrainAudit.TotalCount -gt 0) {
        $fd = $s.FpsDrainAudit
        Write-Host "`n--- Penalty Software Detected (Installed Only - Never Auto-Uninstalled) ---" -ForegroundColor Cyan
        Write-Host "  $($fd.SummaryText)" -ForegroundColor Yellow
        foreach ($app in $fd.Items) {
            $col = if ($app.State -eq 'RUNNING') { 'Yellow' } else { 'DarkYellow' }
            Write-Host ("  [{0,-9}] {1,-26} {2,-18} | {3}" -f $app.State, $app.Name, $app.Impact, $app.Action) -ForegroundColor $col
        }
    }
}

if ($AuditOnly)  { if (Test-IsAdmin) { $null = Invoke-RemediateLegacyUnsafeOcTasks }; Show-CliAudit; return }
if ($ApplyAll)   { if (Test-IsAdmin) { $null = Invoke-RemediateLegacyUnsafeOcTasks }; Write-Host (Invoke-FullCs2OptimizeAction); return }
if ($ApplyGpuOC) { if (Test-IsAdmin) { $null = Invoke-RemediateLegacyUnsafeOcTasks }; Write-Host (Invoke-SmartNvidiaOverclockAction); return }
if ($Revert)     { Write-Host (Invoke-FactoryRevertAction); return }

# Default: Launch Visual Dark-Mode WPF Dashboard
Start-WinCS2LabGui
#endregion
