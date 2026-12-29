# WinCS2Lab — All-in-One Windows 11 CS2 FPS, Latency & Smart NVIDIA Auto-OC Suite

[![License: MIT](https://img.shields.io/badge/License-MIT-cyan.svg)](LICENSE)
[![Platform: Windows 11](https://img.shields.io/badge/Platform-Windows%2011-0078D4.svg)](#quick-start-one-liner)
[![Anti-Cheat Safe](https://img.shields.io/badge/FACEIT%20%7C%20VAC%20%7C%20Vanguard-100%25%20Safe-10B981.svg)](#safety--anti-cheat-guarantees)

**Single-file, zero-bloat dark-mode Windows 11 optimization dashboard built specifically for Counter-Strike 2 & FACEIT.**

Automatically detects your CPU, GPU, RAM, NVMe, Steam/CS2 install path, and Ethernet NIC — then applies every proven FPS, 1% low, frametime, and low-jitter network tweak in **one click**, plus an **intelligent 1-click NVIDIA GPU Auto-Overclock** that automatically installs MSI Afterburner, matches a safe stock-voltage OC profile for your exact NVIDIA card, applies it, and closes Afterburner completely (**0% background polling**).

Website & Installer: **[https://winoptimusprime.github.io/WinCS2Lab/](https://winoptimusprime.github.io/WinCS2Lab/)**

---

## Quick Start (One-Liner)

Open **PowerShell as Administrator** (Win + X -> Terminal (Admin)) and run:

```powershell
irm https://raw.githubusercontent.com/WinOptimusPrime/WinCS2Lab/main/WinCS2Lab.ps1 | iex
```

> Standard (non-admin) PowerShell also works for live read-only auditing and hardware detection.

---

## What 1-Click Optimize Does

Before changing a single setting, WinCS2Lab automatically creates a **Windows System Restore Point** and saves your complete original configuration to `%USERPROFILE%\WinCS2Lab\baseline_backup.json` (never overwritten) for **1-Click Factory Revert**.

### 1. CPU-Intelligent Power Plan, NVMe & USB Idle Latency
- **AMD Ryzen / X3D & Intel Hybrid (12th–15th Gen):** Activates native Windows **Balanced** (`381b4222-...`) so AMD PPM / CPPC and Intel Thread Director schedule cores properly without breaking V-Cache or P/E-core parking.
- **Zero-Wake Storage & Bus Latency:** Sets Disk Turn Off = `0`, NVMe Primary & Secondary Idle Timeouts = `0`, AHCI Link Power Management = `0`, Wake Timers = `0`, PCIe ASPM = `0`, and USB Selective Suspend = `0`.
- **USB Power Saving Off:** Dynamically disables *"Allow the computer to turn off this device to save power"* on all USB Root Hubs and connected USB HID/gaming peripherals.

### 2. Mouse Raw Precision, Display MPO, DirectX Flip-Model & Clean Shell
- **Mouse Zero-Acceleration & Anti-Interrupt Keys:** Disables Windows *"Enhance pointer precision"* (`MouseSpeed/Threshold1/Threshold2 = 0`) and disables StickyKeys / FilterKeys / ToggleKeys shortcut popups so 5x Shift never tabs you out mid-clutch.
- **Windows 11 MPO Enabled:** Removes legacy `OverlayTestMode` overrides for lower compositing latency.
- **CS2 Fullscreen Compatibility Cleanup:** Removes `DISABLEDXMAXIMIZEDWINDOWEDMODE` from `cs2.exe` AppCompat Layers while keeping DPI flags intact.
- **Windowed Flip-Model & High-Perf GPU:** Enables `SwapEffectUpgradeEnable=1` and explicitly assigns your auto-detected `cs2.exe` to **High Performance GPU** (`GpuPreference=2`).
- **Windows Game Mode ON / Clean Desktop Shell:** Enables Game Mode (`AllowAutoGameMode=1`, `AutoGameModeEnabled=1`) while keeping Game Bar & Game DVR off (`0`), disables DWM Transparency, Widgets/News, Bing Search web spikes, Windows Copilot, Chat auto-install, `ContentDeliveryManager` suggestions, `GoogleUpdater` logon wakeups, background Device Metadata polling, and silent BitLocker auto-encryption (`LongPathsEnabled=1`).
- **Safe Bloatware & Recall Cleanup:** Safely removes non-essential consumer bloat (`BingSearch`, `BingNews`, `BingWeather`, `Copilot`, `Edge GameAssist`, `FeedbackHub`, `Clipchamp`, `Solitaire`, `People`, `Maps`, `3DViewer`, `Recall`) while **never touching** Microsoft Store, Xbox/Gaming Services, OneDrive, Outlook, Snipping Tool, Photos, or Windows Hello.

### 3. RAM, Kernel, Timer, MMCSS & Audio MSI Mode
- **RAM & NVMe Intelligent Tuning:** Sets `DisablePagingExecutive=1` (on >= 16 GB RAM), disables `MMAgent` Memory Compression / Page Combining / AppPreLaunch (on >= 24 GB RAM), and sets `EnablePrefetcher=0` on SSD/NVMe drives.
- **Timer & Scheduling:** Enables `GlobalTimerResolutionRequests=1`, `PowerThrottlingOff=1`, disables Windows Delivery Optimization P2P (`DODownloadMode=0`), disables MMCSS `NetworkThrottlingIndex` (`0xFFFFFFFF`), sets `SystemResponsiveness=10`, and tunes `MMCSS\Tasks\Games` (`GPU Priority=8`, `Priority=6`, `High`).
- **HD Audio MSI Mode:** Enables Message Signaled Interrupts (`MSISupported=1`) on all PCI High Definition Audio controllers.
- **Targeted Defender Exclusions:** Adds exclusions only for your discovered CS2 folder, `cs2.exe`, and FACEIT AC folder (if installed) while keeping **Windows Defender Real-Time Protection 100% ON**.

### 4. Background Services & CPU-Spike Scheduled Tasks
- Trims **21 verified safe non-essential background services** (`SysMain`, `DusmSvc`, `DPS`, `WdiSystemHost`, `PcaSvc`, `InventorySvc`, `TrkWks`, `whesvc`, `DisplayEnhancementService`, `SSDPSRV`, `lmhosts` -> `Disabled`; `StiSvc`, `edgeupdate`, `WpnService`, `DsSvc`, `ShellHWDetection`, `RasMan`, `SstpSvc`, `LanmanServer` -> `Manual`; `WlanSvc` & `RmSvc` -> `Manual` **only** when on wired Ethernet with Wi-Fi disconnected).
- Disables **43 verified periodic telemetry, flighting, diagnostic, and maintenance scheduled tasks** that cause mid-match CPU/frametime spikes.

### 5. NVIDIA Driver Profile (NVAPI DRS)
- Backs up NVIDIA DRS once, then tunes the `cs2.exe` profile: **Power Management = Prefer Maximum Performance**, **Max Frame Rate = Uncapped (`0`)**, **Shader Cache Size = Unlimited**, **VSync = Off**.

### 6. Low-Jitter Ethernet & Safe Windows 11 BBRv2
- Disables NIC `Interrupt Moderation`, `Flow Control`, `EEE`, `Advanced EEE`, `Green Ethernet`, `GigaLite`, `Power Saving`, `LSOv2 (v4/v6)`, and `RSC (v4/v6)` while keeping hardware Checksum Offloads enabled; sets optimal `TX=512` (when supported), `PowerDownPll=0`, `PnPCapabilities=24`, and disables `ms_lldp`, `ms_lltdio`, `ms_rspndr`, and `ms_pacer`.
- Disables OS `UDP URO` & `UDP USO`, `TCP RSC`, `Teredo/ISATAP/6to4`, and NetBIOS; sets `AFD FastSend/FastCopyRecv=1500`, `TcpAckFrequency=1`, and `TCPNoDelay=1`.
- **Safe BBRv2 + Kernel Pacing (`pacingprofile=always`):** Disables IPv4 & IPv6 `loopbacklargemtu` **first** (prevents the Win11 24H2/25H2 loopback crash affecting Steam `steamwebhelper` and local IPC apps), enables `BBR2`, runs **6 live IPv4/IPv6 loopback stress tests**, and **auto-rolls back to CUBIC** if anything fails.
- **Cloudflare DNS:** Applies Cloudflare IPv4 & IPv6 DNS (`1.1.1.1` / `1.0.0.1` + IPv6) cleanly (restored on Factory Revert).

---

## Intelligent 1-Click NVIDIA GPU Auto-Overclock

Built strictly for **modern NVIDIA GPUs** (automatically detects and skips AMD Radeon & Intel Arc/iGPU cards so nothing incompatible is ever touched).

1. **Auto-Detects Your Exact NVIDIA Card** (desktop vs laptop/mobile) via `nvidia-smi` & PCI PnP properties.
2. **Auto-Installs MSI Afterburner Silently** via `winget` (`Guru3D.Afterburner.Beta` for RTX 50-series Blackwell; `Guru3D.Afterburner` for RTX 40 / 30 / 20 / GTX 16) if not already installed, and kills RTSS/background polling immediately.
3. **Dynamically Builds Your Exact PCI Profile File** (`VEN_10DE&DEV_...&BUS_...&DEV_...&FN_....cfg`), writes `Profile1` (card-specific **stock-voltage** safe CS2 OC) & `Profile2` (100% Stock), applies `-Profile1 -m`, and **immediately closes MSI Afterburner** (**0% background CPU/polling overhead**).
4. **Silent Logon Persistence:** Registers a lightweight Windows logon task that applies `Profile1` and exits cleanly after every reboot.
5. **1-Click Revert GPU to Stock:** Restores `Profile2` (100% stock clocks & power limit) and removes the logon task.

| Series | Models Covered | Strategy |
| :--- | :--- | :--- |
| **RTX 50 Series** | 5090, 5080, 5070 Ti, 5070, 5060 Ti, 5060 | Blackwell GDDR7 safe stock-voltage curve (`+200` to `+250` Core / `+1200` to `+1500` Mem) |
| **RTX 40 Series** | 4090, 4080S, 4080, 4070 Ti S, 4070 Ti, 4070S, 4070, 4060 Ti, 4060 | Ada Lovelace safe curve (`+150` to `+175` Core / `+900` to `+1200` Mem; 4090 stays at 100% PL) |
| **RTX 30 Series** | 3090 Ti, 3090, 3080 Ti, 3080, 3070 Ti, 3070, 3060 Ti, 3060, 3050 | Ampere safe curve (`+90` to `+125` Core / `+600` to `+850` Mem; 3090 stays at 100% PL) |
| **RTX 20 / GTX 16** | 2080 Ti–2060, 1660 Ti–1650 | Turing safe curve (`+90` to `+105` Core / `+600` to `+700` Mem) |
| **RTX Laptop / Mobile** | RTX 50/40/30/20 Laptop & Max-Q | Thermal-safe mobile curve (`+75` to `+100` Core / `+300` to `+400` Mem, **100% stock PL**) |

---

## Built-In Match-Day Utilities & Live Audits

- **Launch Steam (No Core 0) + Desktop Shortcut:** Dynamically calculates your CPU's thread mask excluding Core 0 (CPU 0 & 1), restarts Steam cleanly so `cs2.exe` inherits clean non-Core-0 affinity with FACEIT AC, and drops a 1-click `Launch_Steam_CS2_NoCore0.bat` shortcut on your Desktop.
- **CS2 Match Mode & Live Sensor-Polling Detector:** Detects and closes background hardware sensor-polling tools (`HWiNFO`, `RTSS`, `Afterburner`, `Overwolf`, `OpenHardwareMonitor`) + heavy browsers and trims idle working sets to eliminate 1% low frametime spikes while keeping Steam, CS2, FACEIT AC, TeamSpeak 3, and Discord running.
- **Live RAM EXPO / XMP Speed Check:** Reads real configured DDR4/DDR5 clock speed and flags sticks stuck at stock JEDEC speeds.
- **Clean Shader & Temp Caches:** Safely clears NVIDIA `DXCache`/`GLCache`/`NV_Cache`, DirectX `D3DSCache`, `%TEMP%`, and `CrashDumps` without touching Steam or CS2 configs.

---

## Safety & Anti-Cheat Guarantees

- **100% Open-Source PowerShell:** Zero compiled closed-source binaries, zero custom kernel drivers, zero telemetry.
- **Preserves All Anti-Cheat Requirements:** Never disables VBS, HVCI (Memory Integrity), Secure Boot, TPM 2.0, or Windows Defender Real-Time Protection. Safe with **FACEIT AC, VAC, Vanguard, EAC, and BattlEye**.
- **100% Reversible:** Automatic System Restore Point + JSON baseline backup + 1-Click Factory Revert.

---

## CLI Flags (Optional)

- `.\WinCS2Lab.ps1` — Launches the visual dark-mode WPF dashboard (default)
- `.\WinCS2Lab.ps1 -AuditOnly` — Prints hardware, CS2, network, and GPU audit in terminal
- `.\WinCS2Lab.ps1 -ApplyAll` — Runs 1-Click Full Optimization headless
- `.\WinCS2Lab.ps1 -ApplyGpuOC` — Runs 1-Click Intelligent NVIDIA Auto-OC headless
- `.\WinCS2Lab.ps1 -Revert` — Restores saved baseline & stock GPU clocks headless

## Related Project

- **[WinJitterLab](https://github.com/WinOptimusPrime/WinJitterLab)** — Visual Live Bufferbloat, Sub-ms Jitter, Packet Loss & Speedtest Dashboard.

## License

[MIT](LICENSE)
