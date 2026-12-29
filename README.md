<div align="center">

# WinCS2Lab

**All-in-One 1-Click Windows 11 CS2 FPS, Latency, Low-Jitter Network & Smart NVIDIA Auto-OC Suite**

[![Version](https://img.shields.io/badge/version-v1.4.0-6366F1?style=flat-square)](https://github.com/WinOptimusPrime/WinCS2Lab)
[![Platform](https://img.shields.io/badge/Windows_11-PowerShell_5.1%2B-18181B?style=flat-square&logo=windows11&logoColor=white)](https://winoptimusprime.github.io/WinCS2Lab/)
[![Anti-Cheat](https://img.shields.io/badge/FACEIT_%7C_VAC_%7C_Vanguard-100%25_Safe-10B981?style=flat-square)](#safety--anti-cheat-guarantees)
[![License](https://img.shields.io/badge/License-MIT-27272A?style=flat-square)](LICENSE)

**[Launch Installer Website](https://winoptimusprime.github.io/WinCS2Lab/)** &nbsp;&middot;&nbsp; **[Inspect Source Code](WinCS2Lab.ps1)** &nbsp;&middot;&nbsp; **[WinJitterLab (Bufferbloat Tester)](https://github.com/WinOptimusPrime/WinJitterLab)**

</div>

---

## Quick Launch (Zero Install)

Press **Win + X** &rarr; **Terminal (Admin)** and run:

```powershell
irm https://raw.githubusercontent.com/WinOptimusPrime/WinCS2Lab/main/WinCS2Lab.ps1 | iex
```

> All **11 proven optimization modules** are enabled by default for instant **1-Click Optimize** — or click **Customize (11/11)** anytime to uncheck anything you prefer to skip (such as Cloudflare DNS or Network). Auto-creates a System Restore Point + JSON baseline backup with **1-Click Factory Revert**.

---

## What 1-Click Optimize Delivers

<table align="center" width="100%">
  <tr>
    <td width="50%" valign="top">
      <h3>CPU, Power &amp; Zero-Wake Latency</h3>
      <ul>
        <li><strong>AMD Ryzen / X3D &amp; Intel Hybrid Aware:</strong> Activates native Windows <code>Balanced</code> so AMD PPM / V-Cache &amp; Intel Thread Director work properly</li>
        <li>Sets Disk Turn Off, NVMe Primary &amp; Secondary Idle, AHCI LPM, Wake Timers, PCIe ASPM &amp; USB Selective Suspend to <code>0</code></li>
        <li>Disables USB power saving on all USB Root Hubs &amp; gaming peripherals dynamically</li>
        <li>Auto-creates <strong>Launch_Steam_CS2_NoCore0.bat</strong> on your Desktop (excludes Core 0 / CPU 0 &amp; 1 for maximum 1% lows with FACEIT AC)</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Raw Input, Display MPO &amp; Clean Shell</h3>
      <ul>
        <li>Disables Windows Mouse Acceleration (<code>Pointer Precision OFF</code>) &amp; StickyKeys / FilterKeys mid-clutch popups</li>
        <li>Keeps Windows 11 <strong>MPO</strong> ON, removes <code>DISABLEDXMAXIMIZEDWINDOWEDMODE</code>, enables DirectX Flip-Model &amp; CS2 High-Performance GPU</li>
        <li>Game Mode ON, Game Bar &amp; DVR OFF, DWM Transparency OFF, Widgets / Bing Search / Copilot / silent BitLocker auto-encrypt OFF</li>
        <li>Removes safe consumer bloat &amp; Recall (<strong>never touches</strong> Store, Xbox, OneDrive, Outlook, Photos, Snipping Tool, or Hello)</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>RAM, Kernel, Services &amp; NVIDIA DRS</h3>
      <ul>
        <li><code>DisablePagingExecutive=1</code> (&ge;16 GB), disables Memory Compression (&ge;24 GB) &amp; legacy disk Prefetch on SSD/NVMe</li>
        <li><code>GlobalTimerResolutionRequests=1</code>, <code>PowerThrottlingOff=1</code>, MMCSS Games High Priority, HD Audio PCI MSI Mode</li>
        <li>Trims <strong>21 safe background services</strong> (protects Wi-Fi on laptops) &amp; disables <strong>43 periodic CPU-spike scheduled tasks</strong></li>
        <li>Tunes <code>cs2.exe</code> NVIDIA DRS profile (Max Perf, Uncapped FPS, Unlimited Shader Cache, VSync Off) &amp; adds CS2/FACEIT Defender exclusions</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Low-Jitter Network &amp; Safe Win11 BBRv2</h3>
      <ul>
        <li>Disables NIC Interrupt Moderation, Flow Control, EEE, Green Ethernet, GigaLite, Power Saving, LSOv2, RSC &amp; <code>ms_pacer</code> while keeping HW Checksums ON</li>
        <li>Sets optimal <code>TX=512</code>, <code>PowerDownPll=0</code>, <code>PnPCapabilities=24</code>, <code>AFD=1500</code>, <code>TcpAckFrequency=1</code>, <code>TCPNoDelay=1</code> &amp; Cloudflare IPv4/IPv6 DNS</li>
        <li><strong>Safe BBRv2 + Kernel Pacing (<code>always</code>):</strong> Disables IPv4/IPv6 <code>loopbacklargemtu</code> first, runs <strong>6 live loopback stress tests</strong>, and auto-rolls back to CUBIC if anything fails</li>
      </ul>
    </td>
  </tr>
</table>

---

## Smart 1-Click NVIDIA GPU Auto-Overclock

Built strictly for **modern NVIDIA GPUs** (automatically detects and skips AMD Radeon &amp; Intel Arc/iGPU cards so nothing incompatible is ever touched).

1. **Auto-Detects Your Exact NVIDIA Card** (desktop vs laptop/mobile) via `nvidia-smi` &amp; PCI PnP properties.
2. **Auto-Installs MSI Afterburner Silently** via `winget` (`Guru3D.Afterburner.Beta` for RTX 50 Blackwell; `Guru3D.Afterburner` for RTX 40 / 30 / 20 / GTX 16) if missing.
3. **Dynamically Writes Your Exact PCI Profile** (`VEN_10DE&DEV_...&BUS_...&DEV_...&FN_....cfg`), applies a safe **stock-voltage** CS2 curve (`Profile1`), **immediately closes Afterburner (0% background polling)**, and registers silent logon persistence.
4. **1-Click Stock GPU** restores `Profile2` (100% stock) and removes the logon task.

<details>
<summary><strong>View All Supported NVIDIA GPU Profiles (30+ Desktop &amp; Laptop Models)</strong></summary>

| Series | Models Covered | Core / Mem / Power Limit | Notes |
| :--- | :--- | :--- | :--- |
| **RTX 50** | 5090 | `+200` / `+1500` / `100%` | Blackwell GDDR7 (stock 100% PL for 12V-2x6 safety) |
| **RTX 50** | 5080, 5070 Ti | `+250` / `+1500` / `105%` | Blackwell GDDR7 safe stock-voltage curve |
| **RTX 50** | 5070, 5060 Ti, 5060 | `+200` to `+225` / `+1200` to `+1500` / `105%` | Blackwell GDDR7 safe stock-voltage curve |
| **RTX 40** | 4090 | `+150` / `+1000` / `100%` | Ada Lovelace (stock 100% PL for 12VHPWR safety) |
| **RTX 40** | 4080S, 4080, 4070 Ti S, 4070 Ti, 4070S, 4070 | `+150` to `+175` / `+1000` to `+1200` / `102–103%` | Ada Lovelace safe stock-voltage curve |
| **RTX 40** | 4060 Ti, 4060 | `+150` / `+900` / `105%` | Ada Lovelace GDDR6 safe stock-voltage curve |
| **RTX 30** | 3090 Ti, 3090 | `+90` / `+600` / `100%` | Ampere GDDR6X (stock 100% PL for VRAM thermals) |
| **RTX 30** | 3080 Ti, 3080, 3070 Ti, 3070, 3060 Ti, 3060, 3050 | `+100` to `+125` / `+650` to `+850` / `102–105%` | Ampere safe stock-voltage curve |
| **RTX 20 / GTX 16** | 2080 Ti–2060, 1660 Ti–1650 | `+90` to `+105` / `+500` to `+700` / `100–104%` | Turing safe stock-voltage curve |
| **Laptop / Mobile** | RTX 50 / 40 / 30 / 20 Laptop &amp; Max-Q | `+75` to `+100` / `+300` to `+400` / `100%` | Thermal-safe mobile curve (stock power limit) |

</details>

---

## Built-In Match-Day Utilities &amp; Safety Guarantees

- **Launch Steam (No Core 0 Affinity):** Dynamically excludes Core 0 (CPU 0 &amp; 1) and saves a 1-click Desktop shortcut.
- **CS2 Match Mode &amp; Live Sensor-Polling Guard:** Detects and closes background hardware sensor-polling tools (`HWiNFO`, `RTSS`, `Afterburner`, `Overwolf`, `OpenHardwareMonitor`) + heavy browsers and trims idle RAM while keeping Steam, FACEIT AC, TeamSpeak 3, and Discord running.
- **Clean Shader &amp; Temp Caches:** Safely clears NVIDIA `DXCache`/`GLCache`/`NV_Cache`, DirectX `D3DSCache`, `%TEMP%`, and `CrashDumps` without touching Steam or CS2 configs.
- **Live RAM EXPO / XMP Audit:** Reads real configured DDR4/DDR5 speed and flags sticks running at stock JEDEC.

### Safety &amp; Anti-Cheat Guarantees
- **Zero Sketchy Binaries:** 100% pure readable PowerShell using native Windows APIs. Zero telemetry.
- **Anti-Cheat Requirements Preserved:** Never disables VBS, HVCI (Memory Integrity), Secure Boot, TPM 2.0, Windows Defender Real-Time Protection, or any audio device. Safe with **FACEIT AC, VAC, Vanguard, EAC, and BattlEye**.
- **1-Click Factory Revert:** Automatically saves your full pre-optimization state to `%USERPROFILE%\WinCS2Lab\baseline_backup.json` and restores everything on demand.

<details>
<summary><strong>CLI Flags (Optional Headless Mode)</strong></summary>

- `.\WinCS2Lab.ps1` — Launches the dark-mode WPF dashboard (default)
- `.\WinCS2Lab.ps1 -AuditOnly` — Prints live hardware, CS2, EXPO/XMP, sensor, and network audit in terminal
- `.\WinCS2Lab.ps1 -ApplyAll` — Runs 1-Click Full CS2 + Network Optimization headless
- `.\WinCS2Lab.ps1 -ApplyGpuOC` — Runs 1-Click Smart NVIDIA Auto-OC headless
- `.\WinCS2Lab.ps1 -Revert` — Runs 1-Click Full Factory Revert headless

</details>

---

<div align="center">
  <sub>MIT License &middot; Sister project: <a href="https://github.com/WinOptimusPrime/WinJitterLab">WinJitterLab</a> (Live Bufferbloat &amp; Sub-ms Jitter Dashboard)</sub>
</div>
