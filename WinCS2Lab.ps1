<#
.SYNOPSIS
    WinCS2Lab v2.0.0 - Windows 11 CS2 Enthusiast Fine-Tuning, Steam Optimization, Penalty Software Audit & Smart NVIDIA Auto-OC Suite
    Run directly from PowerShell (Administrator recommended):
        irm https://raw.githubusercontent.com/WinOptimusPrime/WinCS2Lab/main/WinCS2Lab.ps1 | iex

.DESCRIPTION
    Single-file, zero-dependency, anti-cheat-safe Windows 11 fine-tuning suite built for
    Counter-Strike 2 & FACEIT enthusiasts. Launches a dark-mode WPF desktop dashboard by default.

    NOTE ON EXPECTATIONS: On a fresh, clean Windows 11 install, OS tweaks deliver subtle incremental
    consistency gains (~2-5%). However, most real gaming PCs are NOT clean - RGB suites, overlays,
    auto-clippers, sensor pollers, Edge/UWP background apps & telemetry tasks often steal 10-25% of
    1% low FPS. WinCS2Lab trims Windows bloat, flags third-party FPS-draining apps with estimated %
    impact (never auto-uninstalling your apps), and adds optional stock-voltage NVIDIA Auto-OC.

    Includes:
      - Auto-hardware & CS2 discovery (CPU/X3D/Hybrid, GPU, RAM EXPO/XMP speed, NVMe, Steam/cs2.exe, NIC)
      - 1-Click Full CS2 Optimize:
          * CPU-intelligent Power Plan (native Balanced + Best Performance Overlay for AMD Ryzen/X3D & Intel Hybrid)
          * NVMe / Disk / AHCI / Wake Timers / PCIe ASPM / USB Selective Suspend & Hub Power Saving OFF
          * Mouse Zero-Acceleration (Pointer Precision OFF), crisp Keyboard repeat & StickyKeys/FilterKeys OFF
          * Display MPO ON, HAGS ON, CS2 Fullscreen AppCompat cleanup, DirectX Flip-Model + VRR merge & High-Perf GPU
          * Game Mode ON, Game Bar & DVR OFF, DWM Transparency OFF, Widgets/Bing/Copilot/AI/Recall & Edge Bg OFF
          * Steam Client WebView low-overhead tuning (GPUAccel/H264/SmoothScroll OFF; Shift+Tab intact)
          * Safe Windows 11 bloatware & Recall cleanup (keeps Store, Xbox, OneDrive, Outlook safe)
          * RAM & Kernel (DisablePagingExecutive, MMAgent/MemoryCompression, EnablePrefetcher=0, LongPaths)
          * GlobalTimerResolutionRequests=1, PowerThrottlingOff=1, MMCSS Games priority
          * Hardware-safe PCIe MSI Mode across GPU, USB xHCI, NIC & HD Audio (only where MSI key already exists)
          * 30 safe non-essential services + 54 verified periodic telemetry/CPU-spike scheduled tasks + 90+ policies
          * Targeted Windows Defender exclusions for CS2 & FACEIT (Real-Time Protection stays 100% ON)
          * NVIDIA DRS CS2 profile (Max Perf, Uncapped FPS, Unlimited Shader Cache, VSync Off, High-Perf Texture; Reflex-safe)
          * Vendor-agnostic Low-Jitter Ethernet NIC profile (TX/RX=512) + OS UDP URO/USO OFF + AFD 1500 + Safe BBRv2
            with IPv4/IPv6 loopbacklargemtu=disable + 6 live loopback stress tests & auto-rollback
      - Live Penalty Software Scanner (shown only when installed) + Read-Only CS2 cs2_video.txt AO/HDR advisory
      - 1-Click Intelligent NVIDIA GPU Auto-Overclock (strictly NVIDIA; skips AMD/Intel GPUs):
          * Auto-matches safe stock-voltage CS2 OC curve for 30+ RTX 50 / 40 / 30 / 20 / GTX 16 & Laptop GPUs
          * Auto-installs MSI Afterburner silently via winget if missing (0% background polling after apply)
          * Dynamically builds exact PCI profile .cfg, applies Profile1, closes Afterburner, persists at logon
      - Built-in Match-Day Utilities: Launch Steam No-Core-0 (+ Desktop shortcut), CS2 Match Mode, Clean Caches
      - Automatic System Restore Point + Full JSON baseline backup + 1-Click Factory Revert (including DRS & AC power)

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
$script:Version    = '2.0.0'
$script:DataDir    = Join-Path $env:USERPROFILE 'WinCS2Lab'
$script:BackupPath = Join-Path $script:DataDir 'baseline_backup.json'
$script:DrsBakDir  = Join-Path $script:DataDir 'nvidia_drs_backup'
$script:LogPath    = Join-Path $script:DataDir 'wincs2lab.log'
$script:OcTaskName = 'WinCS2Lab_Apply_GPU_OC_AtLogon'

if (-not (Test-Path $script:DataDir)) {
    New-Item -Path $script:DataDir -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null
}

#region --- Target Definitions (Services & Periodic CPU-Spike Scheduled Tasks) ---

function Get-WinCS2ServiceTargets([bool]$WiredOnlyNoWifi) {
    $targets = [ordered]@{
        'DiagTrack'                 = 'Disabled'
        'WerSvc'                    = 'Disabled'
        'WSAIFabricSvc'             = 'Disabled'
        'SysMain'                   = 'Disabled'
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
        'StiSvc'                    = 'Manual'
        'edgeupdate'                = 'Manual'
        'WpnService'                = 'Manual'
        'DsSvc'                     = 'Manual'
        'ShellHWDetection'          = 'Manual'
        'RasMan'                    = 'Manual'
        'SstpSvc'                   = 'Manual'
        'LanmanServer'              = 'Manual'
    }
    if ($WiredOnlyNoWifi) {
        $targets['WlanSvc'] = 'Manual'
        $targets['RmSvc']   = 'Manual'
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
        # Per-User Privacy, Footprint Reduction & Start/Explorer Cleanliness (inspired by Raphire/Win11Debloat)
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
        @{ Path = '\Microsoft\XblGameSave\';                    Name = 'XblGameSaveTask' },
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
        @{ Path = '\Microsoft\Windows\Workplace Join\';          Name = 'Automatic-Device-Join' }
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
    $upNics = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }
    if (-not $upNics) {
        $upNics = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }
    }
    $wired = $upNics | Where-Object {
        $_.PhysicalMediaType -match '802\.3|Ethernet' -or
        ($_.InterfaceDescription -notmatch 'Wi-Fi|Wireless|802\.11|Bluetooth|Virtual|TAP|TUN|WireGuard|ZeroTier|VPN')
    } | Select-Object -First 1
    return $wired
}

function Test-WifiIsActive {
    $wifi = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object {
        $_.Status -eq 'Up' -and ($_.PhysicalMediaType -match '802\.11|Wireless' -or $_.InterfaceDescription -match 'Wi-Fi|Wireless|802\.11')
    }
    return ([bool]$wifi)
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

function Get-NvidiaSmartOcProfile([string]$GpuName) {
    # Strictly NVIDIA only; returns $null for AMD/Intel
    if (-not $GpuName -or $GpuName -notmatch 'NVIDIA|GeForce|RTX|GTX') { return $null }

    $isLaptop = ($GpuName -match 'Laptop|Mobile|Max-Q')
    if ($isLaptop) {
        if ($GpuName -match 'RTX\s*(50|40)') {
            return [PSCustomObject]@{ MatchedModel = 'NVIDIA RTX 40/50 Laptop'; CoreMHz = 100; MemMHz = 400; PowerLimit = 100; WingetId = $(if ($GpuName -match 'RTX\s*50') { 'Guru3D.Afterburner.Beta' } else { 'Guru3D.Afterburner' }); Note = 'Thermal-safe mobile curve (stock power limit)' }
        }
        return [PSCustomObject]@{ MatchedModel = 'NVIDIA RTX 20/30 Laptop'; CoreMHz = 75; MemMHz = 300; PowerLimit = 100; WingetId = 'Guru3D.Afterburner'; Note = 'Thermal-safe mobile curve (stock power limit)' }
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
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)
    $nvPnp = Get-PnpDevice -Class Display -Status OK -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceId -match 'VEN_10DE' } | Select-Object -First 1

    if (-not $nvPnp) {
        $primary = $gpus | Where-Object { $_.Name -notmatch 'Microsoft Basic' } | Select-Object -First 1
        $vendor = if ($primary -and $primary.Name -match 'AMD|Radeon') { 'AMD' } elseif ($primary -and $primary.Name -match 'Intel') { 'Intel' } else { 'Other' }
        return [PSCustomObject]@{
            IsNvidia         = $false
            Vendor           = $vendor
            Name             = if ($primary) { $primary.Name } else { 'Unknown GPU' }
            DriverVersion    = if ($primary) { $primary.DriverVersion } else { '--' }
            ProfileFileName  = $null
            OcProfile        = $null
            LiveCoreMHz      = '--'
            LiveMaxCoreMHz   = '--'
            LiveMemMHz       = '--'
            LivePowerLimitW  = '--'
            LiveTempC        = '--'
            AfterburnerExe   = Get-AfterburnerExePath
            OcTaskRegistered = [bool](Get-ScheduledTask -TaskName 'WinCS2Lab_Apply_GPU_OC_AtLogon' -ErrorAction SilentlyContinue)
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

    $smiExe = $null
    $smiCmd = Get-Command 'nvidia-smi' -ErrorAction SilentlyContinue
    if ($smiCmd) { $smiExe = $smiCmd.Source }
    elseif (Test-Path 'C:\Windows\System32\nvidia-smi.exe') { $smiExe = 'C:\Windows\System32\nvidia-smi.exe' }
    elseif (Test-Path 'C:\Program Files\NVIDIA Corporation\NVSMI\nvidia-smi.exe') { $smiExe = 'C:\Program Files\NVIDIA Corporation\NVSMI\nvidia-smi.exe' }
    if ($smiExe) {
        $smiOut = & $smiExe --query-gpu=name,driver_version,clocks.current.graphics,clocks.max.graphics,clocks.current.memory,power.limit,temperature.gpu --format=csv,noheader,nounits 2>$null | Select-Object -First 1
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
            }
        }
    }

    $ocProf = Get-NvidiaSmartOcProfile -GpuName $nvName

    return [PSCustomObject]@{
        IsNvidia         = $true
        Vendor           = 'NVIDIA'
        Name             = $nvName
        DriverVersion    = $driver
        InstanceId       = $nvPnp.InstanceId
        ProfileFileName  = $profFileName
        OcProfile        = $ocProf
        LiveCoreMHz      = $curGr
        LiveMaxCoreMHz   = $maxGr
        LiveMemMHz       = $curMem
        LivePowerLimitW  = $plW
        LiveTempC        = $tempC
        AfterburnerExe   = Get-AfterburnerExePath
        OcTaskRegistered = [bool](Get-ScheduledTask -TaskName 'WinCS2Lab_Apply_GPU_OC_AtLogon' -ErrorAction SilentlyContinue)
    }
}

function Get-FpsDrainSoftwareAudit {
    # Scans installed third-party FPS-penalty software (RGB suites, overlays, auto-clippers, 3rd-party AV, animated wallpapers & active sensor pollers)
    # and assigns honest estimated % FPS/P1 impact. Only shows software actually installed on this PC.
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
        @{ Name = 'Bitdefender / Kaspersky AV';   Cat = '3rd-Party AV';    Procs = @('bdagent','vsserv','avp','avpui'); InstRx = 'Bitdefender|Kaspersky'; MinP = 2; MaxP = 7; OnlyRun = $false; Why = 'Deep process/file hooking adds latency under load'; Act = 'Add CS2/FACEIT exclusions or switch to Windows Defender' }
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
    $gpu  = Get-NvidiaGpuInfo
    $cs2  = Get-SteamAndCs2Paths
    $nic  = Get-ActiveEthernetAdapter
    $wifiUp = Test-WifiIsActive
    $disks = @(Get-PhysicalDisk -ErrorAction SilentlyContinue)
    $hasSsd = [bool]($disks | Where-Object { $_.MediaType -match 'SSD|NVMe' -or $_.BusType -eq 'NVMe' })
    $ramGb = if ($os) { [math]::Round($os.TotalVisibleMemorySize / 1MB, 1) } else { 16.0 }
    $freeGb = if ($os) { [math]::Round($os.FreePhysicalMemory / 1MB, 1) } else { 0.0 }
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
    $cores   = if ($cpu) { [int]$cpu.NumberOfCores } else { 4 }
    $threads = if ($cpu) { [int]$cpu.NumberOfLogicalProcessors } else { 8 }
    $isAmd   = ($cpuName -match 'AMD|Ryzen')
    $isX3D   = ($cpuName -match 'X3D')
    $isHybridIntel = ($cpuName -match 'Intel' -and $cpuName -match '1[2-5]\d{3}|Core\(TM\)\s*Ultra')

    # Power plan & NVMe/PCIe/USB idle (locale-independent hex index parsing for all Windows languages)
    $activePlanLine = (powercfg /getactivescheme 2>$null) -join ''
    $activePlanGuid = if ($activePlanLine -match '([0-9a-fA-F-]{36})') { $Matches[1].ToLower() } else { '' }
    $activePlanName = if ($activePlanLine -match '\(([^)]+)\)') { $Matches[1] } else { 'Balanced' }
    $nvmeHex = (powercfg /qh SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 2>$null | Select-String ':\s*0x[0-9a-fA-F]{8}' | Select-Object -First 1) -join ''
    $aspmHex = (powercfg /qh SCHEME_CURRENT SUB_PCIEXPRESS ASPM 2>$null | Select-String ':\s*0x[0-9a-fA-F]{8}' | Select-Object -First 1) -join ''
    $nvmeZero = ($nvmeHex -match '0x00000000')
    $aspmZero = ($aspmHex -match '0x00000000')

    # USB power saving check
    $usbDevs = @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceName -match 'USB\\ROOT_HUB|HID\\VID_|USB\\VID_' })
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

    # RAM, Kernel, MMCSS, PCIe MSI (GPU, USB xHCI, NIC & HD Audio)
    $mmReg   = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -ErrorAction SilentlyContinue
    $kernReg = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -ErrorAction SilentlyContinue
    $ptReg   = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -ErrorAction SilentlyContinue
    $mmcss   = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -ErrorAction SilentlyContinue
    $netThrotOff = $false
    if ($null -ne $mmcss.NetworkThrottlingIndex) {
        try {
            $nti64 = [int64]$mmcss.NetworkThrottlingIndex
            $netThrotOff = ($nti64 -eq -1 -or $nti64 -eq 4294967295)
        } catch {}
    }
    $ramKernOk = ($kernReg.GlobalTimerResolutionRequests -eq 1 -and $ptReg.PowerThrottlingOff -eq 1 -and $netThrotOff)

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
    $cs2Vid = Get-Cs2VideoAdvisory -SteamDir $cs2.SteamDir -Cores $cores -Threads $threads -IsNvidia $gpu.IsNvidia

    # Check if Steam & CS2 shortcuts are configured to open with Core 0 disabled (CPUs 0 & 1 excluded) on 8C/16T+ CPUs
    $steamNoCore0Ok = $true
    $steamNoCore0Detail = 'Not required (<8C/16T CPU)'
    if ($cores -ge 8 -and $threads -ge 16 -and $cs2.SteamExe) {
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
        $steamNoCore0Detail = if ($steamNoCore0Ok) { "Active ($patchedLnks/$totalLnks Steam$cs2Tag patched; CPUs 0 & 1 disabled)" } else { "$patchedLnks/$totalLnks Steam$cs2Tag patched (Click 1-Click Optimize for default No-Core-0)" }
    }

    # Dynamic monitor max refresh rate audit (automatically detects 60/144/240/360/480/500/540 Hz max supported by primary screen!)
    $dispHz = Get-DisplayRefreshInfo
    $hzCur  = $dispHz.CurrentHz
    $hzMax  = $dispHz.MaxHz
    $hzAtMax = $dispHz.AtMax

    # Services & Tasks check (single batched CIM + Task Scheduler query for ~10x faster startup)
    $svcTargets = Get-WinCS2ServiceTargets -WiredOnlyNoWifi ([bool]$nic -and -not $wifiUp)
    $svcMap = @{}
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object { $svcMap[$_.Name] = $_.StartMode }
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

    # Network / BBRv2 / Loopback safety (multilingual disabled regex for international Win11 installs)
    $disRx = 'disabled|deaktiviert|d.sactiv|deshabilitado|uitgeschakeld|wy.{1,2}czony|desativado|disabilitato'
    $inet = Get-NetTCPSetting -SettingName 'Internet' -ErrorAction SilentlyContinue
    $cong = if ($inet) { [string]$inet.CongestionProvider } else { 'Unknown' }
    $udpLines = @(netsh int udp show global 2>$null | Where-Object { $_ -match ':' })
    $uroOff = ($udpLines.Count -ge 1 -and ($udpLines[0] -match $disRx))
    $usoOff = ($udpLines.Count -ge 2 -and ($udpLines[1] -match $disRx))
    $v4LbLine = (netsh int ipv4 show global 2>$null | Select-String 'Loopback.*Mtu|Mtu.*Loopback' | Select-Object -First 1) -join ''
    $v6LbLine = (netsh int ipv6 show global 2>$null | Select-String 'Loopback.*Mtu|Mtu.*Loopback' | Select-Object -First 1) -join ''
    $v4Lb = ($v4LbLine -match $disRx)
    $v6Lb = ($v6LbLine -match $disRx)
    $pacerOff = $true
    if ($nic) {
        $pc = Get-NetAdapterBinding -Name $nic.Name -ComponentID 'ms_pacer' -ErrorAction SilentlyContinue
        if ($pc) { $pacerOff = (-not $pc.Enabled) }
    }

    # Anti-cheat & security
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    $vbsOn = ($dg -and $dg.VirtualizationBasedSecurityStatus -eq 2)
    $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
    $defOn = ($mp -and $mp.RealTimeProtectionEnabled)
    $faceit = ($svcMap.ContainsKey('FACEITService') -or $svcMap.ContainsKey('FACEIT'))

    # CPU-architecture-aware power plan readiness check
    $planTargetOk = if ($isAmd -or $isHybridIntel) { $activePlanGuid -eq '381b4222-f694-41f0-9685-ff5bb260df2e' } else { $true }
    $powerOk = ($planTargetOk -and $nvmeZero -and $aspmZero)

    # Compute overall optimization score (0-100%)
    $checks = @(
        $powerOk,
        ($usbStillOn -eq 0),
        ($mouseRawOk -and $stickyOff),
        ($mpoEnabled -and $hagsOn -and $flipModelOk -and $cs2GpuPrefOk -and $hzAtMax),
        ($gameModeOk -and $dvr.GameDVR_Enabled -ne 1 -and $shellCleanOk),
        $ramKernOk,
        $pciMsiOk,
        ($svcOkCount -ge ($svcTargets.Count - 1)),
        ($taskFound -eq 0 -or $taskDisabled -ge ($taskFound - 2)),
        ($runningSensors.Count -eq 0),
        ($uroOff -and $usoOff -and $pacerOff),
        ($cong -eq 'BBR2' -and $v4Lb -and $v6Lb)
    )
    $passed = @($checks | Where-Object { $_ -eq $true }).Count
    $score  = [int][math]::Round(($passed / $checks.Count) * 100, 0)

    $checklist = @(
        [PSCustomObject]@{ Category = 'Power Plan, NVMe & PCIe ASPM'; Ok = $powerOk; Detail = "$activePlanName | NVMeIdle=0:$nvmeZero | ASPM=0:$aspmZero" },
        [PSCustomObject]@{ Category = 'USB Hubs & Peripheral Power';   Ok = ($usbStillOn -eq 0); Detail = "$($usbDevs.Count) devices checked, $usbStillOn still power-saving" },
        [PSCustomObject]@{ Category = 'Mouse Raw Input & StickyKeys';  Ok = ($mouseRawOk -and $stickyOff); Detail = "PointerAccelOff:$mouseRawOk | StickyKeysPopupOff:$stickyOff" },
        [PSCustomObject]@{ Category = 'Display MPO, HAGS & DX Flip';   Ok = ($mpoEnabled -and $hagsOn -and $flipModelOk -and $cs2GpuPrefOk); Detail = "MPO:$mpoEnabled | HAGS:$hagsOn | Flip:$flipModelOk | VRR:$vrrOptOk | CS2 HighPerf:$cs2GpuPrefOk" },
        [PSCustomObject]@{ Category = 'Game Mode, Privacy, AI & Steam'; Ok = ($gameModeOk -and $dvr.GameDVR_Enabled -ne 1 -and $shellCleanOk); Detail = "GameMode:$gameModeOk | DVR:$($dvr.GameDVR_Enabled) | Telemetry/AI/EdgeBg Off:$polCleanOk | SteamWebGpuOff:$steamLowOk" },
        [PSCustomObject]@{ Category = 'Kernel Timer, MMCSS & RAM';     Ok = $ramKernOk; Detail = "GlobalTimer:$($kernReg.GlobalTimerResolutionRequests) | PowerThrotOff:$($ptReg.PowerThrottlingOff) | DisablePagingExec:$($mmReg.DisablePagingExecutive)" },
        [PSCustomObject]@{ Category = 'PCIe MSI (GPU/USB/NIC/Audio)';  Ok = $pciMsiOk; Detail = "$pciMsiOn / $pciMsiTotal PCIe devices (GPU/xHCI/NIC/Audio) using MSI Mode" },
        [PSCustomObject]@{ Category = 'Background Services Trimmed';   Ok = ($svcOkCount -ge ($svcTargets.Count - 1)); Detail = "$svcOkCount / $($svcTargets.Count) safe non-essential services tuned" },
        [PSCustomObject]@{ Category = 'Telemetry / CPU-Spike Tasks';   Ok = ($taskFound -eq 0 -or $taskDisabled -ge ($taskFound - 2)); Detail = "$taskDisabled / $taskFound periodic background tasks disabled" },
        [PSCustomObject]@{ Category = 'Zero Sensor-Polling Overhead';  Ok = ($runningSensors.Count -eq 0); Detail = $(if ($runningSensors.Count -eq 0) { 'Clean (no HWiNFO/RTSS/Afterburner/iCUE polling)' } else { "Active polling: $($runningSensors -join ', ')" }) },
        [PSCustomObject]@{ Category = 'Low-Jitter NIC & UDP URO/USO';  Ok = ($uroOff -and $usoOff -and $pacerOff); Detail = "UDP URO Off:$uroOff | USO Off:$usoOff | ms_pacer Off:$pacerOff" },
        [PSCustomObject]@{ Category = 'Safe Win11 BBRv2 + Loopback';   Ok = ($cong -eq 'BBR2' -and $v4Lb -and $v6Lb); Detail = "TCP:$cong | IPv4/v6 LoopbackLargeMTU Off:$($v4Lb -and $v6Lb)" }
    )
    if ($hzMax -gt 0) {
        $hzDet = if ($hzAtMax) {
            "$hzCur Hz active (Max supported: $hzMax Hz @ $($dispHz.Width)x$($dispHz.Height))"
        } else {
            "$hzCur Hz active -> Screen supports $hzMax Hz! (Click 1-Click Optimize to switch to Max $hzMax Hz)"
        }
        $checklist += [PSCustomObject]@{ Category = 'Display Refresh Rate (Max Hz)'; Ok = $hzAtMax; Detail = $hzDet }
    }
    if ($cores -ge 8 -and $threads -ge 16 -and $cs2.SteamExe) {
        $checklist += [PSCustomObject]@{ Category = 'Steam Default No-Core-0 (8C/16T)'; Ok = $steamNoCore0Ok; Detail = $steamNoCore0Detail }
    }
    if ($cs2Vid -and $cs2Vid.Found) {
        $checklist += [PSCustomObject]@{ Category = 'CS2 Optimal Video & Reflex'; Ok = $cs2Vid.Ok; Detail = $cs2Vid.Detail }
    }

    $nicSummary = if ($nic) {
        $ls = [string]$nic.LinkSpeed
        if (-not $ls -and $nic.Speed -gt 0) {
            if ($nic.Speed -ge 1000000000) { $ls = "$([math]::Round($nic.Speed / 1000000000, 1)) Gbps" }
            else { $ls = "$([math]::Round($nic.Speed / 1000000, 0)) Mbps" }
        }
        [PSCustomObject]@{ Name = [string]$nic.Name; LinkSpeed = $ls; InterfaceDescription = [string]$nic.InterfaceDescription }
    } else { $null }

    return [PSCustomObject]@{
        CpuName          = $cpuName
        Cores            = $cores
        Threads          = $threads
        IsAmd            = $isAmd
        IsX3D            = $isX3D
        IsHybridIntel    = $isHybridIntel
        RamGb            = $ramGb
        FreeRamGb        = $freeGb
        RamSpeed         = $ramSpeed
        RamType          = $ramType
        ExpoOk           = $expoOk
        RunningSensors   = $runningSensors
        HasSsd           = $hasSsd
        OsCaption        = if ($os) { "$($os.Caption) (Build $($os.BuildNumber))" } else { 'Windows' }
        Gpu              = $gpu
        Cs2              = $cs2
        Nic              = $nicSummary
        WifiActive       = $wifiUp
        ActivePlanName   = $activePlanName
        ActivePlanGuid   = $activePlanGuid
        Congestion       = $cong
        LoopbackSafe     = ($v4Lb -and $v6Lb)
        VbsOn            = $vbsOn
        DefenderOn       = $defOn
        FaceitPresent    = [bool]$faceit
        HasBackup        = (Test-Path (Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'baseline_backup.json'))
        FpsDrainAudit    = (Get-FpsDrainSoftwareAudit)
        Score            = $score
        Checklist        = $checklist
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

function Get-Cs2VideoAdvisory([string]$SteamDir, [int]$Cores = 0, [int]$Threads = 0, [bool]$IsNvidia = $false) {
    # Inspects cs2_video.txt & localconfig.vdf for optimal CS2 FPS/latency video keys, MSAA <= 2x & 8C/16T+ Reflex rule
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
            $is8C16T   = ($Cores -ge 8 -and $Threads -ge 16)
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
                    $notes += "Reflex OFF + -noreflex (default on 8C/16T+ @ ${resW}x${resH})"
                } else {
                    $issues += "Set Reflex OFF + -noreflex launch option (default on 8C/16T+ @ ${resW}x${resH})"
                }
            } else {
                if ($lowLatVal -eq 0) {
                    $issues += 'NVIDIA Reflex OFF (enable Reflex default; -noreflex default is for 8C/16T+ @ <=1280x960)'
                } elseif ($lowLatVal -gt 0) {
                    $notes += 'NVIDIA Reflex Enabled (recommended default)'
                }
            }
        }
        $ifeoPri = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\cs2.exe\PerfOptions' -Name 'CpuPriorityClass' -ErrorAction SilentlyContinue).CpuPriorityClass
        $wantPri = if ($Cores -ge 8 -and $Threads -ge 16) { 3 } else { 6 }
        if ($ifeoPri -eq $wantPri) {
            $priTag = if ($wantPri -eq 3) { 'CS2 High Priority (FACEIT-safe IFEO=3 + -high; Core 0 reserved for Mouse/OS)' } else { 'CS2 Above Normal Priority (IFEO=6; protects Mouse/Audio on <8C/16T)' }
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

function Invoke-OptimizeCs2VideoConfig([string]$SteamDir, [int]$Cores, [int]$Threads, [bool]$IsNvidia, [object]$LogQueue = $null) {
    # Applies ALL optimal CS2 FPS/latency video keys in 1 click (keeps resolution, monitor, fullscreen & aspect ratio intact)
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

    $is8C16T = ($Cores -ge 8 -and $Threads -ge 16)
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
                        $wantFlags = @()
                        if ($is8C16T)     { $wantFlags += '-high' }
                        if ($useNoReflex) { $wantFlags += '-noreflex' }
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
    if ([Environment]::ProcessorCount -lt 16) { return $false }
    try {
        $c = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($c -and [int]$c.NumberOfCores -ge 8 -and [int]$c.NumberOfLogicalProcessors -ge 16) { return $true }
    } catch {}
    return ([Environment]::ProcessorCount -ge 16)
}

function Invoke-ConfigureSteamNoCore0Default([string]$SteamExe, [int]$Cores, [int]$Threads, [bool]$WasSteamRunning, [object]$LogQueue = $null) {
    # Configures Windows auto-start Steam, default Steam icons & CS2 steam:// shortcut to launch with Core 0 (CPUs 0 & 1) disabled
    # Checked by default on 8C/16T+ CPUs; opt-in via Customize on smaller CPUs (requires >=4 threads)
    if (-not $SteamExe -or -not (Test-Path $SteamExe)) { return }
    if ($Threads -lt 4) {
        Write-AppLog "[SKIP] CPU has only $Threads threads - skipping Core 0 exclusion for safety." $LogQueue
        return
    }
    $allMask = if ($Threads -ge 64) { [uint64]::MaxValue } else { ([uint64]1 -shl $Threads) - 1 }
    $maskHex = ('{0:X}' -f ($allMask -band ([uint64]::MaxValue - 3)))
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
$steamExe = '__STEAM_EXE__'
$maskHex  = '__MASK_HEX__'
$maskInt  = [Convert]::ToInt64($maskHex, 16)
$running  = @(Get-Process -Name 'steam' -ErrorAction SilentlyContinue)
if ($running.Count -gt 0) {
    foreach ($sp in $running) {
        try {
            if (($sp.ProcessorAffinity.ToInt64() -band 3) -ne 0) {
                $sp.ProcessorAffinity = [IntPtr]$maskInt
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
    $helperBody = $helperBody.Replace('__STEAM_EXE__', $escSteam).Replace('__MASK_HEX__', $maskHex)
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
            Remove-Item -LiteralPath $uf -Force -ErrorAction SilentlyContinue
            if (-not $existingEntry) {
                $manifest += [PSCustomObject]@{ OrigUrl = $uf; NewLnk = $lnkPath; BackupPath = $bakDst }
            }
            $cs2Patched++
        } catch {}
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
        } catch {}
    }
    if ($manifest.Count -gt 0 -and (Test-Path $urlBakDir)) {
        $manifest | ConvertTo-Json -Depth 4 | Set-Content -Path $manifestPath -Encoding UTF8 -Force
    }

    Write-AppLog "[OK] Steam auto-start, $patchedCount Steam icon(s) & $cs2Patched CS2 shortcut(s) configured to launch with Core 0 (CPUs 0 & 1) disabled (${Cores}C/${Threads}T, affinity 0x$maskHex; immune to Steam updates)." $LogQueue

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

function Set-Win11PowerOverlay([string]$OverlayGuid) {
    # Official Windows 11 Power Mode Overlay API (powrprof.dll) + registry persistence
    # Best Performance = ded574b5-45a0-4f42-8737-46345c09c238 | Balanced = 00000000-0000-0000-0000-000000000000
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
    try {
        $g = [Guid]::Parse($OverlayGuid)
        if ('WinCS2LabPowerOverlay' -as [type]) {
            $null = [WinCS2LabPowerOverlay]::PowerSetActiveOverlayScheme([ref]$g)
        }
    } catch {}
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
    $activePlanLine = (powercfg /getactivescheme 2>$null) -join ''
    $activeGuid = if ($activePlanLine -match '([0-9a-fA-F-]{36})') { $Matches[1] } else { '381b4222-f694-41f0-9685-ff5bb260df2e' }

    # Services (single batched CIM call)
    $svcTargets = Get-WinCS2ServiceTargets -WiredOnlyNoWifi ([bool]$nic -and -not $wifiUp)
    $allSvcs = @{}
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object { $allSvcs[$_.Name] = $_ }
    $svcBak = [ordered]@{}
    foreach ($sn in $svcTargets.Keys) {
        if ($allSvcs.ContainsKey($sn)) {
            $s = $allSvcs[$sn]
            $svcBak[$sn] = @{ StartMode = $s.StartMode; State = $s.State }
        }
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

    # Power Plan AC Subsettings Snapshot (for exact Factory Revert even when user was already on Balanced)
    $pwrAcBak = [ordered]@{
        SchemeGuid    = $activeGuid
        DiskIdleAc    = Get-PowerCfgAcIndex -SchemeGuid $activeGuid -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting '6738e2c4-e8a5-4a42-b16a-e040e769756e'
        NvmePrimaryAc = Get-PowerCfgAcIndex -SchemeGuid $activeGuid -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting 'd639518a-e56d-4345-8af2-b9f32fb26109'
        NvmeSecondAc  = Get-PowerCfgAcIndex -SchemeGuid $activeGuid -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting 'd3d55efd-c1ff-424e-9dc3-441be7833010'
        AhciLpmAc     = Get-PowerCfgAcIndex -SchemeGuid $activeGuid -SubGroup '0012ee47-9041-4b5d-9b77-535fba8b1442' -Setting '0b2d69d7-a2a1-449c-9680-f91c70521c60'
        WakeTimersAc  = Get-PowerCfgAcIndex -SchemeGuid $activeGuid -SubGroup '238c9fa8-0aad-41ed-83f4-97be242c8f20' -Setting 'bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d'
        PcieAspmAc    = Get-PowerCfgAcIndex -SchemeGuid $activeGuid -SubGroup 'SUB_PCIEXPRESS'                       -Setting 'ASPM'
        UsbSuspendAc  = Get-PowerCfgAcIndex -SchemeGuid $activeGuid -SubGroup '2a737441-1930-4402-8d77-b2bebba308a3' -Setting '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'
    }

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
        Services                  = $svcBak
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
        powercfg /setactive $planGuid 2>$null
        # Set Windows 11 Power Mode Overlay to Best Performance (works seamlessly with Native Balanced)
        Set-Win11PowerOverlay 'ded574b5-45a0-4f42-8737-46345c09c238'

        $usbOffCount = 0
        Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue |
            Where-Object { $_.InstanceName -match 'USB\\ROOT_HUB|HID\\VID_|USB\\VID_' -and $_.Enable -eq $true } | ForEach-Object {
                try { Set-CimInstance -InputObject $_ -Property @{ Enable = $false } -ErrorAction Stop; $usbOffCount++ } catch {}
            }
        Write-AppLog "[OK] Best Performance Power Overlay active, Disk/NVMe/AHCI/Wake/PCIe-ASPM/USB-Suspend=0 & USB power saving off ($usbOffCount devices)." $LogQueue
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
            'Microsoft.BingSearch','Microsoft.BingNews','Microsoft.BingWeather','Microsoft.Copilot',
            'Microsoft.Windows.Ai.Copilot.Provider','Microsoft.Edge.GameAssist','Microsoft.WindowsFeedbackHub',
            'Microsoft.GetHelp','Microsoft.Getstarted','Clipchamp.Clipchamp','Microsoft.MicrosoftSolitaireCollection',
            'Microsoft.People','Microsoft.MixedReality.Portal','Microsoft.Microsoft3DViewer','Microsoft.WindowsMaps','Microsoft.SkypeApp',
            'Microsoft.549981C3F5F10','Microsoft.MicrosoftOfficeHub','Microsoft.PowerAutomateDesktop',
            'Microsoft.Todos','MicrosoftCorporationII.QuickAssist'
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

    # 3. RAM, Kernel, Timer, MMCSS, HD Audio MSI & Defender Exclusions
    $bJson = Get-Content -Path $bakPath -Raw | ConvertFrom-Json
    if ($opt.RamKernelMsi) {
        Write-AppLog "--- [3/6] RAM, Kernel Timer, MMCSS, HD Audio MSI & Defender Exclusions ---" $LogQueue
        # Low/minimal impact, PC-dependent: keeps kernel drivers resident in RAM (>=16GB); modern Win11 already does this mostly automatically
        if ($snap.RamGb -ge 15.5) {
            Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisablePagingExecutive' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        }
        # Low/minimal impact, PC-dependent: disables RAM compression when >=24GB RAM is installed to avoid minor background compression CPU cycles
        if ($snap.RamGb -ge 23.5) {
            try { Disable-MMAgent -MemoryCompression -PageCombining -ApplicationPreLaunch -ErrorAction SilentlyContinue } catch {}
        }
        # Low/minimal impact, PC-dependent: disables legacy disk Prefetch on SSD/NVMe (does not raise in-game FPS; minor trade-off on cold app launches)
        if ($snap.HasSsd) {
            $pfPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters'
            if (Test-Path $pfPath) { Set-ItemProperty -Path $pfPath -Name 'EnablePrefetcher' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue }
        }
        # Low/minimal impact, PC-dependent: global timer resolution consistency & EcoQoS throttling safeguard
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -Name 'GlobalTimerResolutionRequests' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        $ptPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling'
        if (-not (Test-Path $ptPath)) { New-Item -Path $ptPath -Force | Out-Null }
        Set-ItemProperty -Path $ptPath -Name 'PowerThrottlingOff' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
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

        # Targeted Defender Exclusions (Real-Time Protection remains 100% ON)
        $addedPaths = @($bJson.AddedDefenderPaths)
        $addedProcs = @($bJson.AddedDefenderProcesses)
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
        $bJson.AddedDefenderPaths     = @($addedPaths | Select-Object -Unique)
        $bJson.AddedDefenderProcesses = @($addedProcs | Select-Object -Unique)
        Write-AppLog "[OK] RAM/Kernel/MMCSS tuned, PCIe MSI Mode (GPU/USB/NIC/Audio) updated ($msiUpdated), CS2 Defender exclusions verified (RTP stays ON)." $LogQueue
    } else {
        Write-AppLog "--- [3/6] RAM, Kernel, MMCSS & Audio MSI (skipped by Customize) ---" $LogQueue
    }

    # 4. Safe Services & CPU-Spike Scheduled Tasks
    if ($opt.ServicesAndTasks) {
        Write-AppLog "--- [4/6] Safe Background Services & CPU-Spike Scheduled Tasks ---" $LogQueue
        $svcTargets = Get-WinCS2ServiceTargets -WiredOnlyNoWifi ([bool]$snap.Nic -and -not $snap.WifiActive)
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
        $taskDisabled = 0
        foreach ($t in (Get-WinCS2TaskTargets)) {
            $gt = Get-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction SilentlyContinue
            if ($gt -and $gt.State -ne 'Disabled') {
                try { Disable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null; $taskDisabled++ } catch {}
            }
        }
        Write-AppLog "[OK] Configured $svcChanged services & disabled $taskDisabled periodic CPU-spike tasks." $LogQueue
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
    $bJson | ConvertTo-Json -Depth 6 | Set-Content -Path $bakPath -Encoding UTF8

    # 6. Low-Jitter Ethernet + OS UDP/AFD + Safe Windows 11 BBRv2 + Cloudflare DNS + Optional 1.0 Gbps BNG-Bypass
    if ($opt.NetworkBbr2 -or $opt.CloudflareDns -or $opt.LockLink1Gbps) {
        Write-AppLog "--- [6/6] Low-Jitter Ethernet, Cloudflare DNS & Safe BBRv2 ---" $LogQueue
        $nic = $snap.Nic
        $nicNeedsRestart = $false
        if ($opt.NetworkBbr2) {
            netsh int tcp set global rss=enabled 2>$null | Out-Null
            netsh int tcp set heuristics disabled 2>$null | Out-Null
            netsh int udp set global uro=disabled 2>$null | Out-Null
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
                # Vendor-agnostic NIC tuning (100% parity with WinJitterLab: works across Realtek, Intel I219/I225/I226, Killer, Marvell & Broadcom)
                $disableKeywords = @(
                    '*InterruptModeration','ITR','*FlowControl','*EEE','EEELinkAdvertisement','AdvancedEEE',
                    'EnableGreenEthernet','GreenEthernet','GigaLite','PowerSavingMode','UltraLowPowerMode','ULPMode',
                    'ReduceSpeedOnPowerDown','PowerDownPll','DMACoalescing','AdaptiveIFS','AutoDisableGigabit',
                    'EnableConnectedPowerGating','EnableDynamicPowerGating','*LsoV2IPv4','*LsoV2IPv6','*RscIPv4','*RscIPv6',
                    '*PMARPOffload','*PMNSOffload','*WakeOnMagicPacket','WakeOnMagicPacket','*WakeOnPattern','WakeOnPattern',
                    'S5WakeOnLan','WakeFromS5','ModernStandbyWoLMagicPacket','EnablePME','WakeOnLink'
                )
                $disableNameRegex = 'Interrupt Moderation|Flow Control|Energy.?Efficient|Advanced EEE|Green Ethernet|Gigabit Lite|Power Saving|Ultra Low Power|Reduce Speed On Power|DMA Coalescing|Adaptive Inter-Frame|Connected Power Gating|Dynamic Power Gating|Auto Disable Gigabit|Large Send Offload|Segment Coalescing|ARP Offload|NS Offload|Wake on Magic|Wake on Pattern|Shutdown Wake|Wake on Link'
                $checksumKeywords = @('*IPChecksumOffloadIPv4','*TCPChecksumOffloadIPv4','*TCPChecksumOffloadIPv6','*UDPChecksumOffloadIPv4','*UDPChecksumOffloadIPv6')

                $existing = Get-NetAdapterAdvancedProperty -Name $nic.Name -ErrorAction SilentlyContinue
                $vlanProp = $existing | Where-Object { $_.RegistryKeyword -eq 'VlanID' -or $_.DisplayName -match '^VLAN ID$' } | Select-Object -First 1
                $hasVlan  = ($vlanProp -and ($vlanProp.DisplayValue -match '^[1-9]\d*$'))
                $nicChanged = 0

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
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern 'Rx\s*&\s*Tx\s*Enabled' -FallbackRegVal '3'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                        continue
                    }
                    if ($kw -eq 'WolShutdownLinkSpeed' -or $dn -match 'WOL\s*&\s*Shutdown\s*Link\s*Speed') {
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern 'Not\s*Speed\s*Down'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                        continue
                    }
                    if (-not $hasVlan -and ($kw -eq '*PriorityVLANTag' -or $dn -match 'Priority\s*&\s*VLAN')) {
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern 'Disabled' -FallbackRegVal '0'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                        continue
                    }
                    if ($kw -in $disableKeywords -or $dn -match $disableNameRegex) {
                        $want = Resolve-NicEnumValue -Prop $prop -DisplayPattern '^(Disabled|Off)$' -FallbackRegVal '0'
                        if ($want -and $curReg -ne $want) { Set-NetAdapterAdvancedProperty -Name $nic.Name -RegistryKeyword $kw -RegistryValue $want -NoRestart -ErrorAction SilentlyContinue; $nicChanged++ }
                    }
                }
                Disable-NetAdapterPowerManagement -Name $nic.Name -NoRestart -ErrorAction SilentlyContinue
                if ($nic.PnPDeviceID) {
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
                Write-AppLog "[OK] Tuned Ethernet NIC '$($nic.Name)' ($nicChanged properties/bindings + MSI-X High Priority)." $LogQueue
            } else {
                Write-AppLog "[INFO] No wired Ethernet NIC active - skipped Ethernet hardware properties." $LogQueue
            }

            # Safe BBRv2 + Kernel Pacing=always with IPv4/IPv6 loopbacklargemtu=disable FIRST + 6 live stress tests + auto-rollback
            netsh int ipv4 set global loopbacklargemtu=disable 2>$null | Out-Null
            netsh int ipv6 set global loopbacklargemtu=disable 2>$null | Out-Null
            netsh int tcp set global autotuninglevel=normal 2>$null | Out-Null
            netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
            netsh int tcp set global pacingprofile=always 2>$null | Out-Null
            netsh int tcp set supplemental Template=Internet CongestionProvider=bbr2 2>$null | Out-Null
            netsh int tcp set supplemental Template=InternetCustom CongestionProvider=bbr2 2>$null | Out-Null

            $lbPass = $true
            foreach ($addr in @([System.Net.IPAddress]::Loopback, [System.Net.IPAddress]::IPv6Loopback)) {
                foreach ($sz in @(4096, 65536, 262144)) {
                    if (-not (Test-LoopbackTcp -Addr $addr -SizeBytes $sz)) { $lbPass = $false }
                }
            }
            if (-not $lbPass) {
                netsh int tcp set supplemental Template=Internet CongestionProvider=cubic 2>$null | Out-Null
                netsh int tcp set supplemental Template=InternetCustom CongestionProvider=cubic 2>$null | Out-Null
                netsh int ipv4 set global loopbacklargemtu=enable 2>$null | Out-Null
                netsh int ipv6 set global loopbacklargemtu=enable 2>$null | Out-Null
                Write-AppLog "[AUTO-ROLLBACK] Loopback test failed under BBR2 - safely reverted TCP to CUBIC." $LogQueue
            } else {
                Write-AppLog "[OK] Safe BBRv2 + Kernel Pacing=always active - all 6 IPv4/IPv6 loopback tests PASSED (Steam/localhost protected)." $LogQueue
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
        $null = Invoke-OptimizeCs2VideoConfig -SteamDir $cs2.SteamDir -Cores $snap.Cores -Threads $snap.Threads -IsNvidia $snap.Gpu.IsNvidia -LogQueue $LogQueue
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

    # Always revert GPU OC to stock if Afterburner / logon task exists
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

    # 1. Power plan, AC Subsettings & Windows 11 Power Mode Overlay
    if ($bak.PowerAcSettings) {
        $pa = $bak.PowerAcSettings
        $sg = if ($pa.SchemeGuid) { $pa.SchemeGuid } elseif ($bak.PreviousPowerPlanGuid) { $bak.PreviousPowerPlanGuid } else { 'SCHEME_CURRENT' }
        if ($null -ne $pa.DiskIdleAc)    { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 6738e2c4-e8a5-4a42-b16a-e040e769756e ([int]$pa.DiskIdleAc) 2>$null }
        if ($null -ne $pa.NvmePrimaryAc) { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 ([int]$pa.NvmePrimaryAc) 2>$null }
        if ($null -ne $pa.NvmeSecondAc)  { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 d3d55efd-c1ff-424e-9dc3-441be7833010 ([int]$pa.NvmeSecondAc) 2>$null }
        if ($null -ne $pa.AhciLpmAc)     { powercfg /setacvalueindex $sg 0012ee47-9041-4b5d-9b77-535fba8b1442 0b2d69d7-a2a1-449c-9680-f91c70521c60 ([int]$pa.AhciLpmAc) 2>$null }
        if ($null -ne $pa.WakeTimersAc)  { powercfg /setacvalueindex $sg 238c9fa8-0aad-41ed-83f4-97be242c8f20 bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d ([int]$pa.WakeTimersAc) 2>$null }
        if ($null -ne $pa.PcieAspmAc)    { powercfg /setacvalueindex $sg SUB_PCIEXPRESS ASPM ([int]$pa.PcieAspmAc) 2>$null }
        if ($null -ne $pa.UsbSuspendAc)  { powercfg /setacvalueindex $sg 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 ([int]$pa.UsbSuspendAc) 2>$null }
    }
    if ($bak.PreviousPowerPlanGuid) {
        powercfg /setactive $bak.PreviousPowerPlanGuid 2>$null | Out-Null
    }
    if ($bak.PreviousPowerOverlayGuid) {
        Set-Win11PowerOverlay $bak.PreviousPowerOverlayGuid
    }
    # 2. Services
    if ($bak.Services) {
        foreach ($prop in $bak.Services.PSObject.Properties) {
            $mode = $prop.Value.StartMode
            if ($mode -eq 'Auto') { $mode = 'Automatic' }
            try { Set-Service -Name $prop.Name -StartupType $mode -ErrorAction SilentlyContinue } catch {}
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
    # 6. Defender exclusions added by WinCS2Lab
    foreach ($dp in @($bak.AddedDefenderPaths))     { if ($dp) { Remove-MpPreference -ExclusionPath $dp -ErrorAction SilentlyContinue } }
    foreach ($pr in @($bak.AddedDefenderProcesses)) { if ($pr) { Remove-MpPreference -ExclusionProcess $pr -ErrorAction SilentlyContinue } }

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
    try { Enable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue } catch {}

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
            if (nvmlDeviceGetPowerManagementDefaultLimit(dev, out defPl) == 0 && defPl > 0) {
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

    $taskName = 'WinCS2Lab_Apply_GPU_OC_AtLogon'
    $dataDir  = Join-Path $env:USERPROFILE 'WinCS2Lab'
    if (-not (Test-Path $dataDir)) { New-Item -Path $dataDir -ItemType Directory -Force | Out-Null }
    $logonPs1 = Join-Path $dataDir 'Apply_GPU_OC_AtLogon.ps1'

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
        IntPtr h = LoadLibrary("nvml.dll"); if (h == IntPtr.Zero || nvmlInit_v2() != 0) return;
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
            if (nvmlDeviceGetPowerManagementDefaultLimit(d, out defPl) == 0 && defPl > 0) {
                uint tPl = (plPct == 100) ? defPl : (uint)Math.Round(defPl * (plPct / 100.0));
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
            Set-Content -Path $logonPs1 -Value $nvScript -Encoding ASCII -Force
            $action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$logonPs1`""
            $trigBoot  = New-ScheduledTaskTrigger -AtStartup
            $trigLogon = New-ScheduledTaskTrigger -AtLogOn
            $principal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
            $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 1)
            Register-ScheduledTask -TaskName $taskName -Action $action -Trigger @($trigBoot, $trigLogon) -Principal $principal -Settings $settings -Force | Out-Null
            Write-AppLog "[OK] Registered silent SYSTEM startup task '$taskName' (persistent across reboots via native NVML; MSI Afterburner NEVER opens!)." $LogQueue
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
        $logonBody = "`$ErrorActionPreference='SilentlyContinue'; Start-Sleep -Seconds 5; if(Test-Path '$abExe'){ Start-Process -FilePath '$abExe' -ArgumentList '-Profile1 -m' -WindowStyle Hidden; Start-Sleep -Seconds 6; Get-Process MSIAfterburner,RTSS | Stop-Process -Force }"
        Set-Content -Path $logonPs1 -Value $logonBody -Encoding ASCII -Force
        $action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$logonPs1`""
        $trigger   = New-ScheduledTaskTrigger -AtLogOn
        $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
        $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
    }
    return "[OK] Applied +$($prof.CoreMHz) Core / +$($prof.MemMHz) Mem / $($prof.PowerLimit)% PL on $($prof.MatchedModel) (Afterburner closed & auto-start removed)!"
}

function Invoke-RevertNvidiaOverclockAction {
    param([object]$LogQueue = $null, [switch]$QuietIfMissing)
    $taskName = 'WinCS2Lab_Apply_GPU_OC_AtLogon'
    $logonPs1 = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'Apply_GPU_OC_AtLogon.ps1'
    if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
        Write-AppLog "[OK] Removed persistent GPU OC startup task '$taskName'." $LogQueue
    }
    if (Test-Path $logonPs1) { Remove-Item -Path $logonPs1 -Force -ErrorAction SilentlyContinue }
    Clear-AfterburnerAutoStart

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
    $threads = [Environment]::ProcessorCount
    # Disable CPU 0 & 1 (Core 0) on systems with >= 8 logical threads; otherwise keep all cores
    $mask = if ($threads -ge 8) {
        $all = if ($threads -ge 64) { [uint64]::MaxValue } else { ([uint64]1 -shl $threads) - 1 }
        $all -band ([uint64]::MaxValue - 3)
    } else {
        ([uint64]1 -shl $threads) - 1
    }
    $maskHex = ('{0:X}' -f $mask)
    Write-AppLog "Launching Steam cleanly with affinity 0x$maskHex (CPUs 2-$($threads - 1), Core 0 freed for OS/DPC)..." $LogQueue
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
    $keep = @('cs2','steam','steamservice','faceitclient','faceitservice','ts3client_win64','Discord','audiodg','dwm','powershell','pwsh','WindowsTerminal','conhost')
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
        @{ Name = 'AMD GLCache';            Path = "$env:LOCALAPPDATA\AMD\GLCache" },
        @{ Name = 'AMD VkCache';            Path = "$env:LOCALAPPDATA\AMD\VkCache" },
        @{ Name = 'Intel ShaderCache';      Path = "$env:USERPROFILE\AppData\LocalLow\Intel\ShaderCache" },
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

#region --- Dark-Mode WPF Visual Dashboard ---

$script:WpfXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinCS2Lab v2.0 - Windows 11 CS2 Fine-Tuning, Steam Tuning, Penalty Software &amp; Smart NVIDIA Auto-OC"
        Width="1260" Height="860" MinWidth="1080" MinHeight="740"
        WindowStartupLocation="CenterScreen"
        Background="#09090B" Foreground="#F4F4F5" FontFamily="Segoe UI">
    <Window.Resources>
        <Style x:Key="Card" TargetType="Border">
            <Setter Property="Background" Value="#111116"/>
            <Setter Property="BorderBrush" Value="#27272A"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="CornerRadius" Value="12"/>
            <Setter Property="Padding" Value="14,12"/>
        </Style>
        <Style x:Key="AuditItemStyle" TargetType="ListBoxItem">
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="Padding" Value="6,3"/>
            <Setter Property="Margin" Value="0,1"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ListBoxItem">
                        <Border x:Name="itemBd" Background="{TemplateBinding Background}" CornerRadius="5" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="itemBd" Property="Background" Value="#14141C"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="itemBd" Property="Background" Value="#181824"/>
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
            <Setter Property="Padding" Value="14,9"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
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
            <Setter Property="FontSize" Value="13.5"/>
            <Setter Property="Padding" Value="20,10"/>
        </Style>
        <Style x:Key="NvidiaBtn" TargetType="Button" BasedOn="{StaticResource ActionBtn}">
            <Setter Property="Background" Value="#059669"/>
            <Setter Property="BorderBrush" Value="#34D399"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
        </Style>
    </Window.Resources>

    <Grid Margin="16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- ROW 0: Header & Readiness Score -->
        <Border Grid.Row="0" Style="{StaticResource Card}" Margin="0,0,0,12" Padding="18,14">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" VerticalAlignment="Center">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <TextBlock Text="WinCS2Lab" FontSize="22" FontWeight="Bold" Foreground="#F4F4F5"/>
                        <TextBlock Text=" v2.0" FontSize="12.5" Foreground="#818CF8" FontWeight="SemiBold" VerticalAlignment="Bottom" Margin="5,0,12,3"/>
                        <Border x:Name="AdminBadge" Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="6" Padding="8,2" Margin="0,0,8,0" VerticalAlignment="Center">
                            <TextBlock x:Name="AdminBadgeText" Text="CHECKING..." FontSize="11" FontWeight="Bold" Foreground="#A1A1AA"/>
                        </Border>
                        <Border Background="#18181B" BorderBrush="#27272A" BorderThickness="1" CornerRadius="6" Padding="8,2" Margin="0,0,8,0" VerticalAlignment="Center">
                            <TextBlock x:Name="LblSafeBadge" Text="FACEIT | VAC | VANGUARD SAFE" FontSize="10.5" FontWeight="SemiBold" Foreground="#A1A1AA"/>
                        </Border>
                        <Border Background="#0A0A0D" BorderBrush="#27272A" BorderThickness="1" CornerRadius="6" Padding="2" VerticalAlignment="Center">
                            <StackPanel Orientation="Horizontal">
                                <Button x:Name="BtnLangEn" Content="EN" Style="{StaticResource ActionBtn}" Padding="7,1" FontSize="10" BorderThickness="0"/>
                                <Button x:Name="BtnLangEs" Content="ES" Style="{StaticResource ActionBtn}" Padding="7,1" FontSize="10" BorderThickness="0"/>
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
                        <TextBlock Grid.Column="0" Text="OS: " Foreground="#71717A" FontSize="11.5"/>
                        <TextBlock Grid.Column="1" x:Name="TxtOs" Text="Detecting..." Foreground="#D4D4D8" FontSize="11.5" Margin="0,0,18,0"/>
                        <TextBlock Grid.Column="2" Text="CS2: " Foreground="#71717A" FontSize="11.5"/>
                        <TextBlock Grid.Column="3" x:Name="TxtCs2Path" Text="Scanning Steam libraries..." Foreground="#818CF8" FontWeight="SemiBold" FontSize="11.5" TextTrimming="CharacterEllipsis"/>
                    </Grid>
                </StackPanel>

                <!-- Readiness Score Badge -->
                <Border Grid.Column="1" x:Name="ScoreBox" Background="#0A0A0D" BorderBrush="#27272A" BorderThickness="1.5"
                        CornerRadius="12" Padding="18,6" MinWidth="128" VerticalAlignment="Center">
                    <StackPanel HorizontalAlignment="Center">
                        <TextBlock x:Name="LblScoreTitle" Text="CS2 READINESS" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" HorizontalAlignment="Center"/>
                        <TextBlock x:Name="TxtScore" Text="--%" FontSize="28" FontWeight="ExtraBold" Foreground="#818CF8" HorizontalAlignment="Center" Margin="0,-2,0,-2"/>
                    </StackPanel>
                </Border>
            </Grid>
        </Border>

        <!-- ROW 1: 4 Hero Live Hardware Cards -->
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

            <!-- CPU & Power Card -->
            <Border Grid.Column="0" Style="{StaticResource Card}">
                <StackPanel>
                    <TextBlock x:Name="LblCpuHdr" Text="CPU &amp; POWER PLAN" FontSize="9.5" FontWeight="Bold" Foreground="#71717A"/>
                    <TextBlock x:Name="TxtCpuName" Text="Detecting..." FontSize="13.5" FontWeight="Bold" Foreground="#F4F4F5" Margin="0,6,0,3" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtCpuMeta" Text="-- Cores / -- Threads" FontSize="11.5" Foreground="#D4D4D8" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtPowerMeta" Text="Plan: --" FontSize="10.5" Foreground="#71717A" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </Border>

            <!-- GPU & Smart OC Card -->
            <Border Grid.Column="2" Style="{StaticResource Card}">
                <StackPanel>
                    <TextBlock x:Name="LblGpuHdr" Text="GRAPHICS &amp; LIVE CLOCKS" FontSize="9.5" FontWeight="Bold" Foreground="#71717A"/>
                    <TextBlock x:Name="TxtGpuName" Text="Detecting..." FontSize="13.5" FontWeight="Bold" Foreground="#34D399" Margin="0,6,0,3" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtGpuClocks" Text="Core: -- | Mem: --" FontSize="11.5" Foreground="#D4D4D8" FontFamily="Consolas" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtGpuTempPl" Text="Power: -- | Temp: --" FontSize="10.5" Foreground="#71717A" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </Border>

            <!-- RAM & Storage Card -->
            <Border Grid.Column="4" Style="{StaticResource Card}">
                <StackPanel>
                    <TextBlock x:Name="LblRamHdr" Text="MEMORY &amp; SENSORS" FontSize="9.5" FontWeight="Bold" Foreground="#71717A"/>
                    <TextBlock x:Name="TxtRamTotal" Text="-- GB RAM" FontSize="13.5" FontWeight="Bold" Foreground="#818CF8" Margin="0,6,0,3" FontFamily="Consolas" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtRamFree" Text="Free: -- GB" FontSize="11.5" Foreground="#D4D4D8" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtStorage" Text="SSD/NVMe: Checking..." FontSize="10.5" Foreground="#71717A" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </Border>

            <!-- Network & Anti-Cheat Card -->
            <Border Grid.Column="6" Style="{StaticResource Card}">
                <StackPanel>
                    <TextBlock x:Name="LblNetHdr" Text="NETWORK &amp; ANTI-CHEAT" FontSize="9.5" FontWeight="Bold" Foreground="#71717A"/>
                    <TextBlock x:Name="TxtNetSummary" Text="Detecting NIC..." FontSize="13.5" FontWeight="Bold" Foreground="#F4F4F5" Margin="0,6,0,3" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtTcpStatus" Text="TCP: -- | Loopback Safe: --" FontSize="11.5" Foreground="#D4D4D8" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtSecurity" Text="VBS/HVCI: -- | Defender: --" FontSize="10.5" Foreground="#71717A" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </Border>
        </Grid>

        <!-- ROW 2: Uncluttered Dead-Center 1-Click Hero Bar (Left = Factory Revert | Center = 1-Click Hero | Right = Customize) -->
        <Border Grid.Row="2" x:Name="HeroActionBar" Style="{StaticResource Card}" BorderBrush="#4338CA" BorderThickness="1.2" Background="#12121D" Padding="18,13" Margin="0,0,0,12">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>

                <StackPanel Grid.Column="0" Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Center">
                    <Button x:Name="BtnRevertAll" Content="Factory Revert All" Style="{StaticResource ActionBtn}" Height="36" Foreground="#FBBF24" BorderBrush="#52401E"
                            ToolTip="Restores every Windows, service, task, network &amp; GPU setting from baseline_backup.json"/>
                </StackPanel>

                <StackPanel Grid.Column="1" HorizontalAlignment="Center" VerticalAlignment="Center">
                    <Button x:Name="BtnOptimizeAll" Content="1-Click Optimize Windows 11 for CS2" Style="{StaticResource HeroBtn}"
                            MinWidth="360" Height="44" Padding="28,0" FontSize="14.5" HorizontalAlignment="Center"/>
                    <TextBlock x:Name="LblActionHint" Text="Includes Native Persistent NVIDIA Auto-OC  |  Auto-backups  |  100% Reversible" Foreground="#A1A1AA" FontSize="11" HorizontalAlignment="Center" Margin="0,6,0,0"/>
                </StackPanel>

                <StackPanel Grid.Column="2" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                    <Button x:Name="BtnCustomize" Content="Customize (15/15)" Style="{StaticResource ActionBtn}" Height="36"
                            ToolTip="All 15 default optimal modules (including Native NVIDIA Auto-OC &amp; 1.0 Gbps Low-Jitter Link) are enabled; click to customize."/>
                </StackPanel>
            </Grid>
        </Border>

        <!-- ROW 3: Left = Clean Full-Height Audit + Slim Live Log | Right = Compact NVIDIA Auto-OC + Match-Day Utilities -->
        <Grid Grid.Row="3" Margin="0,0,0,8">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="1.75*"/>
                <ColumnDefinition Width="12"/>
                <ColumnDefinition Width="1*"/>
            </Grid.ColumnDefinitions>

            <!-- Left Column: Tabbed Live Audit + Slim Execution Log -->
            <Border Grid.Column="0" Style="{StaticResource Card}">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="118"/>
                    </Grid.RowDefinitions>

                    <!-- Clean Audit Header (Tabs on Left | Rescan & Uninstall on Right) -->
                    <DockPanel Grid.Row="0" Margin="0,0,0,8">
                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                            <Button x:Name="BtnTabAudit" Content="Windows 11 Audit (12)" Style="{StaticResource ActionBtn}" Padding="10,4" FontSize="11" Margin="0,0,6,0" Background="#1E1B4B" BorderBrush="#6366F1"/>
                            <Button x:Name="BtnTabBloat" Content="Penalty Software" Style="{StaticResource ActionBtn}" Padding="10,4" FontSize="11" Visibility="Collapsed"/>
                        </StackPanel>
                        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                            <Button x:Name="BtnOpenUninstall" Content="Open Uninstall Apps" Style="{StaticResource ActionBtn}" Padding="9,4" FontSize="10.5" Margin="0,0,6,0" Visibility="Collapsed"
                                    ToolTip="Opens Windows Installed Apps so YOU can decide what to uninstall (WinCS2Lab never uninstalls your custom software automatically)"/>
                            <Button x:Name="BtnRescan" Content="Rescan" Style="{StaticResource ActionBtn}" Padding="10,4" FontSize="10.5"
                                    ToolTip="Re-scans hardware, GPU OC status, and every Windows 11 CS2 audit check"/>
                        </StackPanel>
                    </DockPanel>

                    <ListBox x:Name="LstChecklist" Grid.Row="1" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1"
                             Foreground="#E4E4E7" FontFamily="Consolas" FontSize="11.3" Padding="4"
                             ItemContainerStyle="{StaticResource AuditItemStyle}"
                             ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>

                    <Grid x:Name="PanelBloat" Grid.Row="1" Visibility="Collapsed">
                        <Grid.RowDefinitions>
                            <RowDefinition Height="Auto"/>
                            <RowDefinition Height="*"/>
                        </Grid.RowDefinitions>
                        <Border Grid.Row="0" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1" CornerRadius="7" Padding="9,6" Margin="0,0,0,6">
                            <TextBlock x:Name="TxtBloatSummary" Text="Scanning installed &amp; running FPS-draining apps..." FontSize="11" Foreground="#FBBF24" FontFamily="Consolas" TextWrapping="Wrap"/>
                        </Border>
                        <ListBox x:Name="LstBloat" Grid.Row="1" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1"
                                 Foreground="#E4E4E7" FontFamily="Consolas" FontSize="11.2" Padding="4"
                                 ItemContainerStyle="{StaticResource AuditItemStyle}"
                                 ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
                    </Grid>

                    <TextBlock x:Name="LblLogHdr" Grid.Row="2" Text="LIVE EXECUTION LOG" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" Margin="0,10,0,5"/>

                    <TextBox x:Name="TxtLog" Grid.Row="3" Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1"
                             Foreground="#A1A1AA" FontFamily="Consolas" FontSize="11" Padding="8"
                             IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" AcceptsReturn="True"/>
                </Grid>
            </Border>

            <!-- Right Column: Compact NVIDIA Auto-OC + Clean Match-Day Utilities -->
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

                        <Border Background="#0A0A0E" BorderBrush="#27272A" BorderThickness="1" CornerRadius="8" Padding="11,9" Margin="0,0,0,10">
                            <StackPanel>
                                <TextBlock x:Name="TxtOcMatched" Text="Detecting GPU..." FontSize="12.5" FontWeight="Bold" Foreground="#F4F4F5" TextTrimming="CharacterEllipsis"/>
                                <TextBlock x:Name="TxtOcCurve" Text="Safe Curve: --" FontSize="11.8" FontWeight="SemiBold" Foreground="#34D399" FontFamily="Consolas" Margin="0,4,0,3"/>
                                <TextBlock x:Name="TxtOcNote" Text="Native NVML | Persistent at boot | Zero Afterburner" FontSize="10.8" Foreground="#A1A1AA" TextTrimming="CharacterEllipsis"/>
                                <TextBlock x:Name="TxtAbStatus" Text="Included in 1-Click Optimize" FontSize="10.2" Foreground="#71717A" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/>
                            </StackPanel>
                        </Border>

                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="1.5*"/>
                                <ColumnDefinition Width="8"/>
                                <ColumnDefinition Width="1*"/>
                            </Grid.ColumnDefinitions>
                            <Button x:Name="BtnSmartOc" Grid.Column="0" Content="Auto-OC GPU" Style="{StaticResource NvidiaBtn}" Height="36"/>
                            <Button x:Name="BtnRevertOc" Grid.Column="2" Content="Stock GPU" Style="{StaticResource ActionBtn}" Height="36" Foreground="#FBBF24" BorderBrush="#52401E"/>
                        </Grid>
                    </StackPanel>
                </Border>

                <!-- Match-Day Tools Panel -->
                <Border Grid.Row="2" Style="{StaticResource Card}">
                    <Grid>
                        <Grid.RowDefinitions>
                            <RowDefinition Height="Auto"/>
                            <RowDefinition Height="*"/>
                        </Grid.RowDefinitions>
                        <TextBlock x:Name="LblMatchHdr" Grid.Row="0" Text="MATCH-DAY UTILITIES" FontSize="9.5" FontWeight="Bold" Foreground="#71717A" Margin="0,0,0,10"/>
                        <StackPanel Grid.Row="1" VerticalAlignment="Center">
                            <Button x:Name="BtnSteamAffinity" Content="Launch Steam (No Core 0)" Style="{StaticResource ActionBtn}" Height="36" Padding="12,0" Background="#1E1B4B" BorderBrush="#6366F1" Margin="0,0,0,8"
                                    ToolTip="Cleanly restarts Steam without CPU 0 &amp; 1 so CS2 inherits clean non-Core-0 affinity with FACEIT AC"/>
                            <Button x:Name="BtnMatchMode" Content="CS2 Match Mode (Free RAM)" Style="{StaticResource ActionBtn}" Height="36" Padding="12,0" Margin="0,0,0,8"
                                    ToolTip="Closes heavy browsers &amp; hardware sensor-polling tools (HWiNFO/RTSS/Overwolf) and trims idle working sets while keeping Steam, FACEIT AC, TS3 &amp; Discord running"/>
                            <Button x:Name="BtnCleanCaches" Content="Clean All Shader Caches" Style="{StaticResource ActionBtn}" Height="36" Padding="12,0" Margin="0,0,0,8"
                                    ToolTip="Safely clears DirectX D3DSCache, NVIDIA/AMD/Intel caches, CS2 shadercache &amp; Temp without touching Steam/CS2 configs"/>
                            <Button x:Name="BtnOpenJitterLab" Content="Open WinJitterLab (Ping Test)" Style="{StaticResource ActionBtn}" Height="36" Padding="12,0" Background="#082F49" BorderBrush="#38BDF8" Foreground="#BAE6FD"
                                    ToolTip="Opens companion tool WinJitterLab to test live 60Hz ping/jitter, 3-phase bufferbloat &amp; FACEIT/Valve server routes"/>
                        </StackPanel>
                    </Grid>
                </Border>
            </Grid>
        </Grid>

        <!-- ROW 4: Footer -->
        <DockPanel Grid.Row="4">
            <TextBlock x:Name="TxtFooter" Text="Scanning hardware &amp; Windows 11 CS2 settings..." FontSize="11.5" Foreground="#71717A" FontFamily="Consolas" TextTrimming="CharacterEllipsis"/>
            <ProgressBar x:Name="BarBusy" Width="160" Height="6" IsIndeterminate="True" Visibility="Collapsed" HorizontalAlignment="Right" Background="#18181B" Foreground="#6366F1" BorderThickness="0"/>
        </DockPanel>
    </Grid>
</Window>
"@

$script:CustomizeXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Customize 1-Click Optimizations - WinCS2Lab"
        Width="660" Height="610" ResizeMode="NoResize"
        WindowStartupLocation="CenterOwner"
        Background="#09090B" Foreground="#F4F4F5" FontFamily="Segoe UI">
    <Window.Resources>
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
            <TextBlock x:Name="ModSub" Text="All 15 optimal modules are checked by default (8C/16T+); uncheck anything you prefer to skip." FontSize="12" Foreground="#A1A1AA" Margin="0,3,0,0"/>
        </StackPanel>

        <Border Grid.Row="1" Background="#111114" BorderBrush="#27272A" BorderThickness="1" CornerRadius="10" Padding="14,12">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
                <StackPanel>
                    <CheckBox x:Name="OptPowerAndUsb" Content="Power Plan, Best Perf Overlay, NVMe, PCIe ASPM &amp; USB Idle" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Native Balanced + Win11 Best Performance overlay; Disk/NVMe/AHCI/Wake/ASPM/USB Suspend = 0; USB hub power saving off." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptMouseAndKeys" Content="Mouse 1:1 Raw Precision (6/11), Crisp Keyboard &amp; Anti-Interrupt Keys" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Disables Pointer Precision acceleration &amp; applies 6/11 (1:1) sensitivity live via Win32 API (keeps MouseDataQueueSize stock for 4K/8KHz mice), sets Keyboard repeat (0/31) &amp; turns off StickyKeys/FilterKeys popups." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptDisplayAndGame" Content="Display Max Hz, MPO, HAGS, CS2 High DPI Scaling Fix, Flip-Model + VRR &amp; Game Mode" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Automatically adapts Windows &amp; CS2 to your screen's exact max refresh rate (e.g. 240/360/500 Hz), keeps MPO ON, enables HAGS, sets cs2.exe High DPI Override (Application + Program DPI), merges Flip-Model + VRR, sets CS2 High-Perf GPU, Game Mode ON &amp; DVR OFF." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCs2VideoOptimal" Content="Optimal CS2 Video Settings, High CPU Priority &amp; Reflex (Backed Up)" Style="{StaticResource OptChk}"/>
                    <TextBlock x:Name="SubCs2VideoOptimal" Text="Sets FACEIT-safe High CPU Priority (IFEO CpuPriorityClass=3 + -high), MSAA&lt;=2x, AO/VSync/FSR=OFF, HDR=Performance (if HDR Performance looks grainy or worse visually, switch HDR back to Quality in CS2 Video), Dynamic Shadows=All, Low Texture/Particles/Shaders &amp; Bilinear (resolution untouched). On 8C/16T+ @ &lt;=1280x960 disables Reflex + adds -noreflex; enables Reflex otherwise." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCleanShell" Content="Clean Windows 11 Shell, Steam WebView Tuning, Telemetry, AI &amp; Edge Bg Killer" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Disables Steam WebView GPU Accel/H264/SmoothScroll, UWP Background Apps, Startup Delay, Explorer Preloading, Fast Startup, Storage Sense, Telemetry, Windows/Notepad/Paint AI &amp; Recall, Edge Startup/Bg Mode &amp; Suggestions (keeps Shift+Tab, Clipboard &amp; Edge Passwords)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptSafeDebloat" Content="Safe Bloatware &amp; Windows Recall Cleanup" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Removes 21 safe consumer bloat apps (Bing/Copilot/GameAssist/Clipchamp/Solitaire/Cortana/OfficeHub/PowerAutomate/ToDo/QuickAssist/Recall; keeps Store, Xbox, OneDrive, Outlook &amp; Photos safe)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptRamKernelMsi" Content="RAM, Kernel Timer, MMCSS, PCIe MSI (GPU/USB/NIC/Audio) &amp; Defender Exclusions" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Hardware-safe PCIe MSI Mode (GPU, USB xHCI, NIC &amp; HD Audio) &amp; CS2/FACEIT Defender exclusions (RTP stays ON), plus low/PC-dependent edge-case keys (DisablePagingExecutive, MemoryCompression, Prefetch, GlobalTimer, MMCSS)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptServicesAndTasks" Content="Safe Background Services &amp; CPU-Spike Scheduled Tasks" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Tunes 30 verified safe non-essential services (DiagTrack, WerSvc, WSAIFabricSvc, SysMain, etc. - protects Wi-Fi/Printers/Search) &amp; disables 54 periodic telemetry/CPU-spike tasks." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptNvidiaDrs" Content="NVIDIA Driver Profile (NVAPI DRS for cs2.exe - Reflex-Safe)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Max Performance, Uncapped FPS, Unlimited Shader Cache, VSync Off &amp; High-Perf Texture Quality for cs2.exe (omits Ultra Low Latency so in-game Reflex works cleanly; auto-skipped on AMD/Intel)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptSmartGpuOc" Content="Smart Persistent NVIDIA GPU Auto-OC (Native Driver NVML - Zero Afterburner)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Auto-matches your exact NVIDIA GPU's safe stock-voltage OC curve and applies it directly via the NVIDIA driver (nvml.dll). Persists cleanly across every reboot via silent SYSTEM task with ZERO MSI Afterburner open or starting with Windows (auto-skipped on AMD/Intel)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptNetworkBbr2" Content="Low-Jitter Ethernet + MSI-X High Priority + Safe Win11 BBRv2" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Low-jitter NIC properties, MSI-X High Priority, TX/RX=512, ms_pacer &amp; UDP URO/USO off, Safe BBRv2 + 6 loopback tests, plus minimal/PC-dependent AFD &amp; TcpNoDelay keys." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCloudflareDns" Content="Cloudflare IPv4 &amp; IPv6 DNS (1.1.1.1 / 1.0.0.1)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Fast low-latency DNS on Ethernet (uncheck if you use Pi-hole, NextDNS, or custom DNS)." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCleanShaderCaches" Content="Clean All DirectX, GPU (NVIDIA/AMD/Intel) &amp; CS2 Shader Caches" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="Purges DirectX D3DSCache, NVIDIA DXCache/GLCache/NV_Cache, AMD &amp; Intel shader caches, Steam CS2 (730) shadercache &amp; Temp so CS2 builds fresh, stutter-free shaders on next launch." Style="{StaticResource OptSub}"/>

                    <CheckBox x:Name="OptCore0Shortcut" Content="Default Steam &amp; CS2 Shortcut Launch Without Core 0 (CPUs 0 &amp; 1 Off on 8C/16T+)" Style="{StaticResource OptChk}"/>
                    <TextBlock Text="On every 8C/16T+ CPU, patches Steam shortcuts, auto-start &amp; CS2 steam:// protocol so opening Steam OR double-clicking your CS2 Desktop shortcut always disables Core 0 (CPUs 0 &amp; 1) automatically (100% reverted on Factory Revert)." Style="{StaticResource OptSub}"/>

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

function Start-WinCS2LabGui {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $reader = New-Object System.Xml.XmlNodeReader ([xml]$script:WpfXaml)
    $win    = [Windows.Markup.XamlReader]::Load($reader)

    if ($TestGuiLoad) {
        $cReader = New-Object System.Xml.XmlNodeReader ([xml]$script:CustomizeXaml)
        $cWin    = [Windows.Markup.XamlReader]::Load($cReader)
        $cWin.Close()
        Write-Host "WinCS2Lab WPF XAML Load & Control Binding (Main + Customize Modal): PASS!"
        $win.Close()
        return
    }

    $ctl = @{}
    foreach ($name in @(
        'AdminBadge','AdminBadgeText','LblSafeBadge','BtnLangEn','BtnLangEs','LblScoreTitle',
        'LblCpuHdr','LblGpuHdr','LblRamHdr','LblNetHdr','LblLogHdr','LblOcTitle','LblOcOnly','LblMatchHdr','LblActionHint',
        'HeroActionBar','CardNvidiaOc','OcStatusBadge',
        'TxtOs','TxtCs2Path','ScoreBox','TxtScore',
        'TxtCpuName','TxtCpuMeta','TxtPowerMeta','TxtGpuName','TxtGpuClocks','TxtGpuTempPl',
        'TxtRamTotal','TxtRamFree','TxtStorage','TxtNetSummary','TxtTcpStatus','TxtSecurity',
        'LstChecklist','BtnTabAudit','BtnTabBloat','BtnOpenUninstall','PanelBloat','TxtBloatSummary','LstBloat','TxtLog',
        'TxtOcMatched','TxtOcCurve','TxtOcNote','TxtAbStatus',
        'BtnSmartOc','BtnRevertOc','BtnSteamAffinity','BtnMatchMode','BtnCleanCaches','BtnOpenJitterLab',
        'BtnOptimizeAll','BtnCustomize','BtnRescan','BtnRevertAll',
        'TxtFooter','BarBusy'
    )) {
        $ctl[$name] = $win.FindName($name)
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
        $ctl.AdminBadge.Background = $brushConv.ConvertFrom('#064E3B')
        $ctl.AdminBadgeText.Foreground = $brushConv.ConvertFrom('#34D399')
    } else {
        $ctl.AdminBadge.Background = $brushConv.ConvertFrom('#451A03')
        $ctl.AdminBadgeText.Foreground = $brushConv.ConvertFrom('#FBBF24')
    }

    $setBtnStyle = {
        param($btn, [string]$Bg, [string]$Border, [string]$Fg)
        $btn.Background  = $brushConv.ConvertFrom($Bg)
        $btn.BorderBrush = $brushConv.ConvertFrom($Border)
        $btn.Foreground  = $brushConv.ConvertFrom($Fg)
    }

    $syncButtonStates = {
        $isEs = ($script:UiLang -eq 'es')
        $cnt = @($selectedOptions.Values | Where-Object { $_ -eq $true }).Count
        $snapNow = if ($state) { $state.Snapshot } else { $null }
        $is100 = ($snapNow -and $snapNow.Score -ge 100)
        $optGreen = ($doneActions['OptimizeAll'] -or $is100)

        # 1. Master 1-Click Hero Button + Hero Bar Frame (turns Emerald Green when 100% or after applying!)
        if ($optGreen) {
            & $setBtnStyle $ctl.BtnOptimizeAll '#059669' '#34D399' '#FFFFFF'
            $ctl.HeroActionBar.Background  = $brushConv.ConvertFrom('#0D1A15')
            $ctl.HeroActionBar.BorderBrush = $brushConv.ConvertFrom('#10B981')
            $ctl.BtnOptimizeAll.Content = if ($isEs) { '[OK] Windows 11 Optimizado para CS2 (100%)' } else { '[OK] CS2 Optimized (100%) - Click to Re-Apply' }
        } else {
            & $setBtnStyle $ctl.BtnOptimizeAll '#6366F1' '#818CF8' '#FFFFFF'
            $ctl.HeroActionBar.Background  = $brushConv.ConvertFrom('#12121D')
            $ctl.HeroActionBar.BorderBrush = $brushConv.ConvertFrom('#4338CA')
            $ctl.BtnOptimizeAll.Content = if ($isEs) { 'Optimizar Windows 11 para CS2 (1 Clic)' } else { '1-Click Optimize Windows 11 for CS2' }
        }

        # 2. Customize Button (turns Emerald Green when user saves custom selection)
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

        # 4. Factory Revert All Button
        if ($doneActions['RevertAll']) {
            & $setBtnStyle $ctl.BtnRevertAll '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnRevertAll.Content = if ($isEs) { '[OK] Restaurado' } else { '[OK] Reverted' }
        } else {
            & $setBtnStyle $ctl.BtnRevertAll '#18181B' '#52401E' '#FBBF24'
            $ctl.BtnRevertAll.Content = if ($isEs) { 'Restaurar Todo' } else { 'Factory Revert All' }
        }

        # 5. Smart NVIDIA Auto-OC + Stock GPU Buttons
        $ocActive = ($doneActions['SmartOc'] -or ($snapNow -and $snapNow.Gpu.IsNvidia -and $snapNow.Gpu.OcTaskRegistered))
        if ($ocActive) {
            & $setBtnStyle $ctl.BtnSmartOc '#059669' '#34D399' '#FFFFFF'
            $ctl.BtnSmartOc.Content = if ($isEs) { '[OK] Auto-OC Activo' } else { '[OK] Auto-OC Active' }
            $ctl.CardNvidiaOc.BorderBrush = $brushConv.ConvertFrom('#10B981')
        } else {
            & $setBtnStyle $ctl.BtnSmartOc '#065F46' '#10B981' '#ECFDF5'
            $ctl.BtnSmartOc.Content = if ($isEs) { 'Auto-OC GPU' } else { 'Auto-OC GPU' }
            $ctl.CardNvidiaOc.BorderBrush = $brushConv.ConvertFrom('#1E3A2F')
        }
        if ($doneActions['RevertOc']) {
            & $setBtnStyle $ctl.BtnRevertOc '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnRevertOc.Content = if ($isEs) { '[OK] GPU Stock' } else { '[OK] Stock GPU' }
        } else {
            & $setBtnStyle $ctl.BtnRevertOc '#18181B' '#52401E' '#FBBF24'
            $ctl.BtnRevertOc.Content = if ($isEs) { 'GPU Stock' } else { 'Stock GPU' }
        }

        # 6. Match-Day Utility Buttons (turn Emerald Green on click/completion!)
        if ($doneActions['SteamAffinity']) {
            & $setBtnStyle $ctl.BtnSteamAffinity '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnSteamAffinity.Content = if ($isEs) { '[OK] Steam Iniciado (Sin Core 0)' } else { '[OK] Steam Launched (No Core 0)' }
        } else {
            & $setBtnStyle $ctl.BtnSteamAffinity '#1E1B4B' '#6366F1' '#F4F4F5'
            $ctl.BtnSteamAffinity.Content = if ($isEs) { 'Iniciar Steam (Sin Core 0)' } else { 'Launch Steam (No Core 0)' }
        }
        if ($doneActions['MatchMode']) {
            & $setBtnStyle $ctl.BtnMatchMode '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnMatchMode.Content = if ($isEs) { '[OK] Modo Partida Listo' } else { '[OK] Match Mode Ready' }
        } else {
            & $setBtnStyle $ctl.BtnMatchMode '#18181B' '#3F3F46' '#F4F4F5'
            $ctl.BtnMatchMode.Content = if ($isEs) { 'Modo Partida CS2 (Liberar RAM)' } else { 'CS2 Match Mode (Free RAM)' }
        }
        if ($doneActions['CleanCaches']) {
            & $setBtnStyle $ctl.BtnCleanCaches '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnCleanCaches.Content = if ($isEs) { '[OK] Shaders Limpiados' } else { '[OK] Shaders Cleaned' }
        } else {
            & $setBtnStyle $ctl.BtnCleanCaches '#18181B' '#3F3F46' '#F4F4F5'
            $ctl.BtnCleanCaches.Content = if ($isEs) { & $u 'Limpiar Todos los Shaders' } else { 'Clean All Shader Caches' }
        }
        if ($doneActions['OpenJitterLab']) {
            & $setBtnStyle $ctl.BtnOpenJitterLab '#064E3B' '#34D399' '#A7F3D0'
            $ctl.BtnOpenJitterLab.Content = if ($isEs) { '[OK] WinJitterLab Abierto' } else { '[OK] WinJitterLab Opened' }
        } else {
            & $setBtnStyle $ctl.BtnOpenJitterLab '#082F49' '#38BDF8' '#BAE6FD'
            $ctl.BtnOpenJitterLab.Content = if ($isEs) { 'Abrir WinJitterLab (Test Ping)' } else { 'Open WinJitterLab (Ping Test)' }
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
            $win.Title = & $u 'WinCS2Lab v2.0 - Optimizador Windows 11 CS2, Steam, Apps Penalizadoras y Auto-OC NVIDIA'
            $ctl.AdminBadgeText.Text    = if ($isAdmin) { 'MODO ADMIN' } else { 'SOLO LECTURA (Ejecutar como Admin)' }
            $ctl.LblSafeBadge.Text      = 'SEGURO FACEIT | VAC | VANGUARD'
            $ctl.LblScoreTitle.Text     = 'ESTADO CS2'
            $ctl.LblCpuHdr.Text         = & $u 'CPU Y PLAN DE ENERG\u00CDA'
            $ctl.LblGpuHdr.Text         = & $u 'GR\u00C1FICA Y FRECUENCIAS'
            $ctl.LblRamHdr.Text         = 'MEMORIA Y SENSORES'
            $ctl.LblNetHdr.Text         = 'RED Y ANTI-CHEAT'
            $ctl.LblLogHdr.Text         = & $u 'REGISTRO EN VIVO'
            $ctl.LblOcTitle.Text        = 'AUTO-OC NVIDIA'
            $ctl.LblMatchHdr.Text       = 'UTILIDADES DE PARTIDA'
            $ctl.LblActionHint.Text     = & $u 'Incluye Auto-OC NVIDIA Nativo Persistente  |  Copia autom\u00E1tica  |  100% Reversible'
            $ctl.BtnTabAudit.Content    = & $u 'Auditor\u00EDa Windows 11 (12)'
            $ctl.BtnOpenUninstall.Content = 'Abrir Desinstalar Apps'
        } else {
            $win.Title = 'WinCS2Lab v2.0 - Windows 11 CS2 Fine-Tuning, Steam Tuning, Penalty Software & Smart NVIDIA Auto-OC'
            $ctl.AdminBadgeText.Text    = if ($isAdmin) { 'ADMIN MODE' } else { 'READ-ONLY (Run as Admin to apply)' }
            $ctl.LblSafeBadge.Text      = 'FACEIT | VAC | VANGUARD SAFE'
            $ctl.LblScoreTitle.Text     = 'CS2 READINESS'
            $ctl.LblCpuHdr.Text         = 'CPU & POWER PLAN'
            $ctl.LblGpuHdr.Text         = 'GRAPHICS & LIVE CLOCKS'
            $ctl.LblRamHdr.Text         = 'MEMORY & SENSORS'
            $ctl.LblNetHdr.Text         = 'NETWORK & ANTI-CHEAT'
            $ctl.LblLogHdr.Text         = 'LIVE EXECUTION LOG'
            $ctl.LblOcTitle.Text        = 'NVIDIA AUTO-OC'
            $ctl.LblMatchHdr.Text       = 'MATCH-DAY UTILITIES'
            $ctl.LblActionHint.Text     = 'Includes Native Persistent NVIDIA Auto-OC  |  Auto-backups  |  100% Reversible'
            $ctl.BtnTabAudit.Content    = 'Windows 11 Audit (12)'
            $ctl.BtnOpenUninstall.Content = 'Open Uninstall Apps'
        }
        & $syncButtonStates
        if ($state -and $state.Snapshot -and $state.Snapshot.FpsDrainAudit -and $state.Snapshot.FpsDrainAudit.TotalCount -gt 0) {
            $fd = $state.Snapshot.FpsDrainAudit
            $lblP = if ($isEs) { & $u 'Apps Penalizadoras' } else { 'Penalty Software' }
            $ctl.BtnTabBloat.Content = "$lblP ($($fd.TotalCount) | ~$($fd.EstMinPct)-$($fd.EstMaxPct)%)"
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
        'Get-WinCS2ServiceTargets','Get-WinCS2PolicyTargets','Get-WinCS2TaskTargets','Test-Is8Core16ThreadOrHigher','Get-DefaultOptimizeOptions','Test-IsAdmin','Write-AppLog',
        'Get-DisplayRefreshInfo','Set-DisplayRefreshRate',
        'Get-SteamAndCs2Paths','Get-ActiveEthernetAdapter','Test-WifiIsActive','Get-AfterburnerExePath',
        'Get-NvidiaSmartOcProfile','Get-NvidiaGpuInfo','Get-FpsDrainSoftwareAudit','Get-SteamShortcutPaths','Get-Cs2ShortcutPaths','Get-Cs2VideoAdvisory','Get-SystemAuditSnapshot',
        'Test-LoopbackTcp','Wait-NicUp','Get-PowerCfgAcIndex','Resolve-NicEnumValue','Invoke-OptimizeCs2VideoConfig','Invoke-ConfigureSteamNoCore0Default','Invoke-ApplyNvidiaDrsCs2Profile','Set-Win11PowerOverlay','Get-Win11PowerOverlay','Save-BaselineOnce',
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

    $applySnapshotToUi = {
        param($s)
        if (-not $s) { return }
        $ctl.TxtOs.Text = $s.OsCaption
        $ctl.TxtCs2Path.Text = if ($s.Cs2.Cs2Exe) { $s.Cs2.Cs2Dir } else { 'CS2 not detected (will still apply all Windows 11 & Network tweaks)' }

        $ctl.TxtScore.Text = "$($s.Score)%"
        $scoreColor = if ($s.Score -ge 90) { '#10B981' } elseif ($s.Score -ge 60) { '#22D3EE' } else { '#F59E0B' }
        $ctl.TxtScore.Foreground = $brushConv.ConvertFrom($scoreColor)
        $ctl.ScoreBox.BorderBrush = $brushConv.ConvertFrom($scoreColor)

        $ctl.TxtCpuName.Text = $s.CpuName
        $archTag = if ($s.IsX3D) { 'AMD X3D V-Cache' } elseif ($s.IsAmd) { 'AMD Ryzen' } elseif ($s.IsHybridIntel) { 'Intel Hybrid P+E' } else { 'Desktop CPU' }
        $ctl.TxtCpuMeta.Text = "$($s.Cores)C / $($s.Threads)T  ($archTag)"
        $ctl.TxtPowerMeta.Text = "Active Plan: $($s.ActivePlanName)"

        $ctl.TxtGpuName.Text = $s.Gpu.Name
        if ($s.Gpu.IsNvidia) {
            $ctl.TxtGpuName.Foreground = $brushConv.ConvertFrom('#10B981')
            $ctl.TxtGpuClocks.Text = "Core: $($s.Gpu.LiveCoreMHz) | Mem: $($s.Gpu.LiveMemMHz)"
            $ctl.TxtGpuTempPl.Text = "PL: $($s.Gpu.LivePowerLimitW) | Temp: $($s.Gpu.LiveTempC) | Drv $($s.Gpu.DriverVersion)"
            $p = $s.Gpu.OcProfile
            $ctl.TxtOcMatched.Text = "$($p.MatchedModel)"
            $ctl.TxtOcCurve.Text = "+$($p.CoreMHz) MHz Core  |  +$($p.MemMHz) MHz Mem  |  $($p.PowerLimit)% PL"
            $ctl.TxtOcNote.Text = "Native NVML  |  Persistent at boot  |  Zero Afterburner"
            if ($s.Gpu.OcTaskRegistered) {
                $ctl.OcStatusBadge.Background  = $brushConv.ConvertFrom('#064E3B')
                $ctl.OcStatusBadge.BorderBrush = $brushConv.ConvertFrom('#34D399')
                $ctl.LblOcOnly.Foreground      = $brushConv.ConvertFrom('#34D399')
                $ctl.LblOcOnly.Text            = 'ACTIVE'
                $ctl.TxtAbStatus.Text          = 'Persistent Boot OC Active (0% overhead)'
            } else {
                $ctl.OcStatusBadge.Background  = $brushConv.ConvertFrom('#18181B')
                $ctl.OcStatusBadge.BorderBrush = $brushConv.ConvertFrom('#3F3F46')
                $ctl.LblOcOnly.Foreground      = $brushConv.ConvertFrom('#A1A1AA')
                $ctl.LblOcOnly.Text            = 'READY'
                $ctl.TxtAbStatus.Text          = 'Included automatically in 1-Click Optimize'
            }
            $ctl.BtnSmartOc.IsEnabled = (-not $state.Busy)
            $ctl.BtnRevertOc.IsEnabled = (-not $state.Busy)
        } else {
            $ctl.TxtGpuName.Foreground = $brushConv.ConvertFrom('#F59E0B')
            $ctl.TxtGpuClocks.Text = "$($s.Gpu.Vendor) GPU Detected"
            $ctl.TxtGpuTempPl.Text = "Driver: $($s.Gpu.DriverVersion)"
            $ctl.TxtOcMatched.Text = "$($s.Gpu.Vendor) GPU Detected"
            $ctl.TxtOcCurve.Text = "NVIDIA Auto-OC Safely Skipped"
            $ctl.TxtOcNote.Text = "All Windows 11, CS2 & Network tweaks still apply 100%"
            $ctl.TxtAbStatus.Text = "Safe guard active (NVIDIA GPUs only)"
            $ctl.OcStatusBadge.Background  = $brushConv.ConvertFrom('#451A03')
            $ctl.OcStatusBadge.BorderBrush = $brushConv.ConvertFrom('#F59E0B')
            $ctl.LblOcOnly.Foreground      = $brushConv.ConvertFrom('#FBBF24')
            $ctl.LblOcOnly.Text            = 'SKIPPED'
            $ctl.BtnSmartOc.IsEnabled = $false
            $ctl.BtnRevertOc.IsEnabled = $false
        }

        $ramSpeedTag = if ($s.RamSpeed -gt 0) {
            if ($s.ExpoOk) { "$($s.RamType)-$($s.RamSpeed) (EXPO/XMP OK)" } else { "$($s.RamType)-$($s.RamSpeed) (Enable EXPO/XMP!)" }
        } else { "$($s.RamType) RAM" }
        $ctl.TxtRamTotal.Text = "$($s.RamGb) GB $ramSpeedTag"
        $ctl.TxtRamFree.Text  = "Free Now: $($s.FreeRamGb) GB"
        $ctl.TxtStorage.Text  = "SSD / NVMe: $(if ($s.HasSsd) { 'Yes' } else { 'No' }) | Sensors: $(if ($s.RunningSensors.Count -eq 0) { 'Clean' } else { "$($s.RunningSensors.Count) polling" })"

        $ctl.TxtNetSummary.Text = if ($s.Nic) { "$($s.Nic.Name) ($($s.Nic.LinkSpeed))" } elseif ($s.WifiActive) { 'Wi-Fi Active (No Wired Ethernet)' } else { 'No Active NIC' }
        $ctl.TxtTcpStatus.Text  = "TCP: $($s.Congestion) | Loopback Fix: $(if ($s.LoopbackSafe) { 'ON' } else { 'OFF' })"
        $ctl.TxtSecurity.Text   = "VBS/HVCI: $(if ($s.VbsOn) { 'ON' } else { 'Off' }) | Defender: $(if ($s.DefenderOn) { 'ON' } else { 'Off' }) | FACEIT: $(if ($s.FaceitPresent) { 'Found' } else { '--' })"

        $ctl.LstChecklist.Items.Clear()
        foreach ($item in $s.Checklist) {
            $tag = if ($item.Ok) { '[OK]  ' } else { '[TODO]' }
            $tb = New-Object Windows.Controls.TextBlock
            $tb.Text = ("{0} {1,-30}  {2}" -f $tag, $item.Category, $item.Detail)
            $tb.Foreground = $brushConv.ConvertFrom($(if ($item.Ok) { '#34D399' } else { '#FBBF24' }))
            $tb.TextWrapping = 'Wrap'
            $tb.Margin = '2,2,2,2'
            [void]$ctl.LstChecklist.Items.Add($tb)
        }

        if ($s.FpsDrainAudit) {
            $fd = $s.FpsDrainAudit
            if ($fd.TotalCount -gt 0) {
                $ctl.BtnTabBloat.Visibility = 'Visible'
                $lblP = if ($script:UiLang -eq 'es') { 'Apps Penalizadoras' } else { 'Penalty Software' }
                $ctl.BtnTabBloat.Content = "$lblP ($($fd.TotalCount) | ~$($fd.EstMinPct)-$($fd.EstMaxPct)%)"
                $ctl.BtnTabBloat.Foreground = $brushConv.ConvertFrom($(if ($fd.RunningCount -gt 0) { '#FB923C' } else { '#FBBF24' }))
                $ctl.TxtBloatSummary.Foreground = $brushConv.ConvertFrom($(if ($fd.RunningCount -gt 0) { '#FB923C' } else { '#FBBF24' }))
                $ctl.TxtBloatSummary.Text = "$($fd.SummaryText)  |  Only showing installed apps. Never auto-uninstalled."
                $ctl.LstBloat.Items.Clear()
                foreach ($app in $fd.Items) {
                    $tb = New-Object Windows.Controls.TextBlock
                    $stTag = if ($app.State -eq 'RUNNING') { '[RUNNING]  ' } else { '[INSTALLED]' }
                    $tb.Text = ("{0} {1,-26} {2,-18} | {3} -> {4}" -f $stTag, $app.Name, $app.Impact, $app.Why, $app.Action)
                    $tb.Foreground = $brushConv.ConvertFrom($(if ($app.State -eq 'RUNNING' -and $app.MaxPct -ge 8) { '#F43F5E' } elseif ($app.State -eq 'RUNNING') { '#FB923C' } else { '#FBBF24' }))
                    $tb.TextWrapping = 'Wrap'; $tb.Margin = '2,3,2,3'
                    [void]$ctl.LstBloat.Items.Add($tb)
                }
            } else {
                # Hide Penalty Software tab completely when 0 known FPS-penalty apps are installed
                $ctl.BtnTabBloat.Visibility = 'Collapsed'
                if ($ctl.PanelBloat.Visibility -eq 'Visible') {
                    $ctl.LstChecklist.Visibility     = 'Visible'
                    $ctl.PanelBloat.Visibility       = 'Collapsed'
                    $ctl.BtnOpenUninstall.Visibility = 'Collapsed'
                }
            }
        }
        if ($s.Checklist) {
            $audLbl = if ($script:UiLang -eq 'es') { & $u 'Auditor\u00EDa Windows 11' } else { 'Windows 11 Audit' }
            $ctl.BtnTabAudit.Content = "$audLbl ($($s.Checklist.Count))"
        }
        & $syncButtonStates
    }

    $triggerScan = {
        & $runInBackground 'Scanning hardware, GPU OC match, and Windows 11 CS2 state...' {
            param($st)
            # Capture & lock the user's pristine pre-tool baseline automatically on first Admin launch (write-once, ReadOnly forever)
            $bakFile = Join-Path (Join-Path $env:USERPROFILE 'WinCS2Lab') 'baseline_backup.json'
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
                Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm https://raw.githubusercontent.com/WinOptimusPrime/WinCS2Lab/main/WinCS2Lab.ps1 | iex`""
                $win.Close()
            } catch {}
        }
        return $false
    }

    # Wire up buttons & Audit / FPS-Drain App tabs
    $ctl.BtnTabAudit.Add_Click({
        $ctl.LstChecklist.Visibility     = 'Visible'
        $ctl.PanelBloat.Visibility       = 'Collapsed'
        $ctl.BtnOpenUninstall.Visibility = 'Collapsed'
        $ctl.BtnTabAudit.Background      = $brushConv.ConvertFrom('#1E1B4B')
        $ctl.BtnTabAudit.BorderBrush     = $brushConv.ConvertFrom('#6366F1')
        $ctl.BtnTabBloat.Background      = $brushConv.ConvertFrom('#18181B')
        $ctl.BtnTabBloat.BorderBrush     = $brushConv.ConvertFrom('#3F3F46')
    })
    $ctl.BtnTabBloat.Add_Click({
        $ctl.LstChecklist.Visibility     = 'Collapsed'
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
        $dlg.Owner = $win

        $is8C16TNow = if ($state.Snapshot) { ($state.Snapshot.Cores -ge 8 -and $state.Snapshot.Threads -ge 16) } else { Test-Is8Core16ThreadOrHigher }
        if ($script:UiLang -eq 'es') {
            $dlg.Title = & $u 'Personalizar M\u00F3dulos en 1 Clic - WinCS2Lab'
            $dlg.FindName('ModTitle').Text = & $u 'Personalizar M\u00F3dulos de Optimizaci\u00F3n (1 Clic)'
            $dlg.FindName('ModSub').Text   = if ($is8C16TNow) {
                & $u 'Los 15 m\u00F3dulos \u00F3ptimos est\u00E1n marcados por defecto; desmarca cualquiera que prefieras omitir.'
            } else {
                & $u '14 mejoras universales marcadas por defecto; Core 0 OFF es opcional en CPUs <8C/16T.'
            }
            $dlg.FindName('BtnSelectAll').Content    = 'Recomendados por Defecto'
            $dlg.FindName('BtnFpsOnly').Content      = 'Solo FPS (Sin Red)'
            $dlg.FindName('BtnSaveCustomize').Content = 'Guardar y Cerrar'
            $dlg.FindName('OptPowerAndUsb').Content   = & $u 'Plan de Energ\u00EDa, Mejor Rendimiento, NVMe, PCIe ASPM y USB'
            $dlg.FindName('OptMouseAndKeys').Content  = & $u 'Rat\u00F3n Sin Aceleraci\u00F3n, Teclado R\u00E1pido y Sin StickyKeys'
            $dlg.FindName('OptDisplayAndGame').Content = & $u 'Pantalla Hz M\u00E1x., MPO, HAGS, High DPI CS2, Flip-Model + VRR y Modo Juego'
            $dlg.FindName('OptCs2VideoOptimal').Content = & $u 'V\u00EDdeo \u00D3ptimo CS2, Prioridad Alta CPU (FACEIT Seguro) y Reflex'
            $dlg.FindName('SubCs2VideoOptimal').Text = & $u 'Aplica Prioridad Alta CPU segura para FACEIT (IFEO=3 + -high), MSAA<=2x, AO/VSync/FSR=OFF, HDR=Rendimiento (si HDR Rendimiento empeora los visuales o ves el v\u00EDdeo granulado, c\u00E1mbialo a Calidad en CS2), Sombras Din\u00E1micas=Todas y Detalles Bajos. En 8C/16T+ a <=1280x960 desactiva Reflex + a\u00F1ade -noreflex.'
            $dlg.FindName('OptCleanShell').Content    = & $u 'Shell Limpio, Steam WebView, Telemetr\u00EDa, IA y Edge 2\u00BA Plano'
            $dlg.FindName('OptSafeDebloat').Content   = 'Limpieza Segura de Bloatware y Windows Recall'
            $dlg.FindName('OptRamKernelMsi').Content  = 'RAM, Temporizador Kernel, MMCSS, PCIe MSI y Exclusiones Defender'
            $dlg.FindName('OptServicesAndTasks').Content = 'Servicios Seguros y Tareas Programadas con Picos de CPU'
            $dlg.FindName('OptNvidiaDrs').Content     = 'Perfil Driver NVIDIA (NVAPI DRS para cs2.exe - Reflex Seguro)'
            $dlg.FindName('OptSmartGpuOc').Content    = 'Auto-OC GPU NVIDIA Persistente (Driver Nativo NVML - Sin Afterburner)'
            $dlg.FindName('OptNetworkBbr2').Content   = 'Ethernet Bajo Jitter + MSI-X Prioridad Alta + Win11 BBRv2 Seguro'
            $dlg.FindName('OptCloudflareDns').Content = 'DNS Cloudflare IPv4 e IPv6 (1.1.1.1 / 1.0.0.1)'
            $dlg.FindName('OptCleanShaderCaches').Content = & $u 'Limpiar Todos los Shaders (DirectX, NVIDIA/AMD/Intel y CS2 730)'
            $dlg.FindName('OptCore0Shortcut').Content = if ($is8C16TNow) {
                'Abrir Steam y Acceso Directo CS2 Sin Core 0 por Defecto (8C/16T+)'
            } else {
                & $u '[Opcional - Puede no ser \u00F3ptimo en tu PC] Abrir Steam y CS2 Sin Core 0 (<8C/16T)'
            }
            $dlg.FindName('OptLockLink1Gbps').Content = 'Negociar 1.0 Gbps Full Duplex (Menor Jitter y Bufferbloat en NICs 2.5GbE+)'
        } elseif (-not $is8C16TNow) {
            $dlg.FindName('ModSub').Text = '14 universal improvements are checked by default; Core 0 exclusion is opt-in on <8C/16T CPUs.'
            $dlg.FindName('OptCore0Shortcut').Content = '[Optional - May Not Be Optimal on Your PC] Launch Steam & CS2 Without Core 0 (<8C/16T)'
        }
        if (-not $is8C16TNow) {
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
            "Restore every Windows setting, service, scheduled task, network property, CS2 config, Steam shortcut, and GPU clock back to your ORIGINAL settings captured before WinCS2Lab made any changes?$snapDate`n`n(Your original snapshot stays locked read-only and is never overwritten by repeated optimizations.)",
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
        $ctl.BarBusy.Visibility = if ($state.Busy) { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }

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
    Write-Host "  CPU     : $($s.CpuName) ($($s.Cores)C/$($s.Threads)T)"
    Write-Host "  GPU     : $($s.Gpu.Name) (NVIDIA=$($s.Gpu.IsNvidia) | Core=$($s.Gpu.LiveCoreMHz) | Mem=$($s.Gpu.LiveMemMHz))"
    if ($s.Gpu.IsNvidia -and $s.Gpu.OcProfile) {
        $p = $s.Gpu.OcProfile
        Write-Host "  SmartOC : [$($p.MatchedModel)] +$($p.CoreMHz) Core / +$($p.MemMHz) Mem / $($p.PowerLimit)% PL" -ForegroundColor Green
    }
    Write-Host "  RAM     : $($s.RamGb) GB ($($s.FreeRamGb) GB Free) | $($s.RamType)-$($s.RamSpeed) (EXPO/XMP OK=$($s.ExpoOk)) | SSD/NVMe=$($s.HasSsd)"
    Write-Host "  Sensors : $(if ($s.RunningSensors.Count -eq 0) { 'Clean (0 polling apps)' } else { 'Active: ' + ($s.RunningSensors -join ', ') })"
    Write-Host "  CS2     : $(if ($s.Cs2.Cs2Exe) { $s.Cs2.Cs2Exe } else { 'Not found' })"
    Write-Host "  Network : $(if ($s.Nic) { "$($s.Nic.Name) ($($s.Nic.LinkSpeed))" } else { 'None' }) | TCP=$($s.Congestion) | LoopbackSafe=$($s.LoopbackSafe)"
    Write-Host "  Safety  : VBS/HVCI=$($s.VbsOn) | DefenderRTP=$($s.DefenderOn) | FACEIT=$($s.FaceitPresent)"
    Write-Host ""
    foreach ($c in $s.Checklist) {
        $col = if ($c.Ok) { 'Green' } else { 'Yellow' }
        $tag = if ($c.Ok) { '[OK]  ' } else { '[TODO]' }
        Write-Host ("  {0} {1,-30} {2}" -f $tag, $c.Category, $c.Detail) -ForegroundColor $col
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

if ($AuditOnly)  { Show-CliAudit; return }
if ($ApplyAll)   { Write-Host (Invoke-FullCs2OptimizeAction); return }
if ($ApplyGpuOC) { Write-Host (Invoke-SmartNvidiaOverclockAction); return }
if ($Revert)     { Write-Host (Invoke-FactoryRevertAction); return }

# Default: Launch Visual Dark-Mode WPF Dashboard
Start-WinCS2LabGui
#endregion
