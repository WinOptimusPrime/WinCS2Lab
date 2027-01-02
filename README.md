<div align="center">

# WinCS2Lab

**Universal Windows 11 CS2 Optimizer, Privacy Suite, Low-Jitter Network & Native NVIDIA Auto-OC**

[![Version](https://img.shields.io/badge/version-v3.0.2-6366F1?style=flat-square)](https://github.com/WinOptimusPrime/WinCS2Lab)
[![Platform](https://img.shields.io/badge/Windows_11_23H2--25H2-PowerShell_5.1%2B-18181B?style=flat-square&logo=windows11&logoColor=white)](https://winoptimusprime.github.io/WinCS2Lab/)
[![Hardware](https://img.shields.io/badge/Intel_%7C_AMD_%7C_NVIDIA_%7C_Ethernet-Universal-38BDF8?style=flat-square)](#what-1-click-optimize-delivers)
[![Anti-Cheat](https://img.shields.io/badge/FACEIT_%7C_VAC_%7C_Vanguard-100%25_Safe-10B981?style=flat-square)](#safety--anti-cheat-guarantees)
[![License](https://img.shields.io/badge/License-MIT-27272A?style=flat-square)](LICENSE)

**[Launch Installer Website](https://winoptimusprime.github.io/WinCS2Lab/)** &nbsp;&middot;&nbsp; **[Inspect Source Code](WinCS2Lab.ps1)** &nbsp;&middot;&nbsp; **[WinJitterLab (Network &amp; Ping Plots)](https://winoptimusprime.github.io/WinJitterLab/)**

</div>

---

## Quick Launch (Zero Install)

Press **Win + X** &rarr; **Terminal (Admin)** and run:

```powershell
irm https://raw.githubusercontent.com/WinOptimusPrime/WinCS2Lab/main/WinCS2Lab.ps1 | iex
```

> **v3.0 Studio Dashboard:** Unified Top Hero Command Deck with live **Circular Readiness Ring Gauge**, real-time **CPU/GPU/RAM telemetry meters**, **Ethernet vs Wi-Fi competitive guard**, structured Audit cards, dark-mode rounded scrollbars, and **15 default optimal modules** (including **Native Persistent NVIDIA GPU Auto-OC** via `nvml.dll` with zero Afterburner). Click **Customize (15/15)** anytime to toggle any module. Auto-creates a System Restore Point + immutable Read-Only JSON & CS2 config backup with **1-Click Factory Revert**.

> **v3.0.2 Security fix:** The persistent NVIDIA Auto-OC startup task no longer runs a script from `%USERPROFILE%\WinCS2Lab\`. The boot/logon script now lives in admin-only `C:\Program Files\WinCS2Lab\Apply_GPU_OC_AtLogon.ps1` with explicit `SYSTEM`/`Administrators`-only write ACLs (inheritance disabled). Launching WinCS2Lab as Administrator, or using **Factory Revert**, automatically removes any leftover v3.0.x user-writable `WinCS2Lab_Apply_GPU_OC_AtLogon` task and `%USERPROFILE%\WinCS2Lab\Apply_GPU_OC_AtLogon.ps1`. Re-run **1-Click Optimize** or **Smart NVIDIA Auto-OC** after upgrading if you want boot persistence restored.

---

## Realistic Expectations — Real-World PCs vs. Clean Windows 11

Let's be completely upfront about what to expect:
- **On a brand-new, totally clean Windows 11 install**, OS fine-tuning delivers subtle, incremental gains (~2–5% consistency, cleaner frametimes, sub-ms NIC pacing).
- **However, most real gaming PCs are NOT clean.** Over time, PCs accumulate RGB bloatware (`Armoury Crate`, `iCUE`, `NZXT CAM`, `MSI Center`, `GCC`, `L-Connect`), overlays & auto-clippers (`Overwolf`, `Medal.tv`, `SteelSeries Moments`, `Discord Overlay`, `OBS`), sensor pollers (`HWiNFO`, `RTSS`, `Afterburner`), third-party antivirus suites (`Norton`, `McAfee`, `Avast`), background Edge/UWP apps, and 50+ Windows telemetry tasks — which **cumulatively can steal 10–25% of your CS2 1% low FPS** and cause mid-match stutters.
- **How WinCS2Lab helps safely:** It cleans the Windows 11 footprint, **scans & flags 26+ known FPS-draining third-party apps with an estimated `% FPS / 1% Low` impact** (so **YOU** can decide what to close or uninstall — WinCS2Lab **never** auto-uninstalls your personal software!), and adds optional stock-voltage NVIDIA Auto-OC (`+4–8%` when GPU-bound).
- **Zero hidden tricks:** Every module is readable PowerShell, toggleable in **`Customize (15/15)`**, and 100% reversible with **`Factory Revert`**.

### Expected Impact Breakdown (Measurable vs. Low / Minimal / PC-Dependent)

| Category | Expected Impact | Technical Explanation & Trade-Off |
| :--- | :--- | :--- |
| **Penalty Software Audit (RGB / Overlays / AV / Clippers)** | **Up to +10–25% P1 FPS (on bloated PCs)** | Appears **only if you have installed penalty software** (`Overwolf`, `Medal`, `Armoury Crate`, `iCUE`, `Discord`, `Wallpaper Engine`, `Norton/McAfee`, etc.), showing each app's estimated `%` drain + 1-click shortcut to Windows Uninstall Apps. Never auto-uninstalls user apps. |
| **Smart Native NVIDIA Stock-Voltage Auto-OC** *(Included in 1-Click)* | **High (+4–8% GPU FPS)** | Auto-matches your exact NVIDIA GPU curve and applies it directly through the **native NVIDIA driver (`nvml.dll`)** — persistent across every reboot via a silent SYSTEM task that runs an admin-locked script in `C:\Program Files\WinCS2Lab\` with **ZERO MSI Afterburner open or starting with Windows** (0% overhead). Auto-skipped safely on AMD/Intel GPUs. |
| **Sensor-Polling Guard & Match Mode** | **Moderate (1% Lows / Stutters)** | Stopping background hardware polling (`HWiNFO`, `RTSS`, `Afterburner`, `Overwolf`, `iCUE`) and heavy browsers removes real PCIe/SMBus frametime hitches. |
| **Display MPO ON, Flip-Model, Raw Mouse & Balanced Power Plan** | **Real Hygiene / Anti-Stutter** | Fixes common misconfigurations (like broken "Ultimate Performance" plans on AMD X3D / Intel Hybrid CPUs, Pointer Precision acceleration, Game DVR, or disabled MPO). |
| **Safe Services, Scheduled Tasks & Debloat** | **Small / Consistency** | Won't raise average FPS; prevents random mid-match background telemetry/update CPU wakes and saves ~50–150 MB RAM. |
| **Low-Jitter NIC (`TX=512`, IntMod/EEE Off) & Safe Win11 `BBRv2`** | **Small / Sub-ms Consistency** | Cuts ~0.2–1.0 ms NIC coalescing jitter (tiny CPU interrupt trade-off on 1G loads). `BBRv2` tames *background TCP traffic* (CS2 itself uses UDP), with 6 loopback tests & auto-rollback. |
| **1.0 Gbps Full Duplex Link Negotiation** *(Default on 2.5GbE+ NICs)* | **Lower Loaded Jitter & Bufferbloat** | Caps 2.5GbE+ Ethernet ports to 1.0 Gbps Full Duplex by default to prevent bursty ISP/router queuing and reduce jitter. **Disable for >1 Gbps internet speed — test your bufferbloat with this option ON vs OFF (recommended).** Auto-skipped on &le;1G NICs. |
| **`DisablePagingExecutive`, `Prefetch=0`, `MMCSS`, `AFD=1500`, `TcpAckFrequency`, `TCPNoDelay`, `GlobalTimer`, `PowerThrottling`, `NoCore0`** | **Low / Minimal / PC-Dependent** | Kept for enthusiast completeness & edge cases (clearly commented in code and toggleable in **Customize**). Modern Windows 11 handles most of these well already, and CS2 uses UDP (`<1024 B`), so don't expect dramatic gains from these alone — benchmark on your own PC! |

**What we deliberately NEVER touch (Anti-Breakage Policy):** Never disables VBS, HVCI (Memory Integrity), Secure Boot, TPM 2.0, Windows Defender Real-Time Protection, Windows 11 MPO, Store/Xbox/OneDrive, or audio devices.

---

## What 1-Click Optimize Delivers

<table align="center" width="100%">
  <tr>
    <td width="50%" valign="top">
      <h3>Universal CPU Topology, Power &amp; Zero-Wake Latency</h3>
      <ul>
        <li><strong>Intel Hybrid / Arrow Lake &amp; AMD Ryzen / Dual-CCD X3D Aware:</strong> Activates native Windows <code>Balanced</code> + Windows 11 <strong>Best Performance</strong> power overlay, tunes Intel Thread Director (<code>HeteroPolicy=4</code>, <code>SchedPolicy=2</code>) on Hybrid CPUs, and verifies <code>amd3dvcacheSvc</code> on Dual-CCD X3D chips</li>
        <li>Sets Disk Turn Off, NVMe Primary &amp; Secondary Idle, AHCI LPM, Wake Timers, PCIe ASPM &amp; USB Selective Suspend to <code>0</code></li>
        <li>Disables USB power saving on all USB Root Hubs &amp; gaming peripherals dynamically</li>
        <li><strong>Topology-Aware Steam &amp; CS2 Launch Without Core 0:</strong> Uses real Win32 CPU topology (<code>GetLogicalProcessorInformationEx</code>) to exclude Core 0 cleanly on 8C+ / 8P+ CPUs (protects 6P Intel Hybrid CPUs and handles non-SMT Arrow Lake Core 0 automatically; 100% restored on Factory Revert)</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Raw Input, Display MPO, HAGS &amp; Optimal CS2 Video</h3>
      <ul>
        <li>Disables Windows Mouse Acceleration (<code>Pointer Precision OFF</code>) &amp; live-applies exact <code>6/11</code> (1:1) sensitivity (keeps <code>MouseDataQueueSize</code> stock for 4K/8KHz mice), crisp Keyboard repeat (<code>0/31</code>) &amp; StickyKeys / FilterKeys popups OFF</li>
        <li>Keeps Windows 11 <strong>MPO</strong> ON, enables <strong>HAGS</strong> (<code>HwSchMode=2</code>), sets <code>cs2.exe</code> <strong>High DPI Scaling Override</strong> (<code>PERPROCESSSYSTEMDPIFORCEOFF HIGHDPIAWARE</code> while removing <code>DISABLEDXMAXIMIZEDWINDOWEDMODE</code>), merges DirectX <strong>Flip-Model + VRR Optimization</strong> &amp; sets CS2 High-Performance GPU</li>
        <li><strong>Optimal CS2 Video, Anti-Mouse-Lag Priority &amp; Reflex (1-Click, Backed Up):</strong> Sets native FACEIT-safe <strong>High CPU Priority</strong> (<code>IFEO=3 + -high</code>) on <strong>8C/16T+</strong> (where Core 0 stays free for Raw Input/USB/Audio/FACEIT AC) or <strong>Above Normal</strong> (<code>IFEO=6</code>) on <code>&lt;8C/16T</code> so mouse &amp; Discord never stutter; caps <code>MSAA &le; 2x</code> and sets <code>AO=OFF</code>, <code>HDR=Performance</code> <em>(switch back to Quality in CS2 if visuals look grainy)</em>, <code>VSync=OFF</code>, <code>FSR=OFF</code>, <code>Dynamic Shadows=All</code>, Low Details &amp; Bilinear; on <strong>8C/16T+ @ &le;1280x960</strong> disables Reflex + adds <code>-noreflex</code> (enables Reflex otherwise)</li>
        <li><strong>Steam Client Low-Overhead Tuning:</strong> Disables Steam WebView GPU acceleration (<code>GPUAccelWebViewsV3=0</code>), H.264 hardware decoding (<code>H264HWAccel=0</code>), smooth scrolling &amp; extra overlay scaling so <code>steamwebhelper.exe</code> stops stealing GPU/DWM cycles while keeping Shift+Tab &amp; invites working</li>
        <li><strong>Win11 23H2–25H2 Privacy &amp; Footprint Reduction (115+ Policies):</strong> Disables Background UWP Apps, Startup Serialization Delay, Explorer Background Preloading, Fast Startup (Hiberboot), Storage Sense scans, Windows Suggestions/Lockscreen Tips/Search Highlights/Input Personalization, Telemetry/CEIP/WER, Copilot/Recall/Click-to-Do/Notepad/Paint AI, and Edge Startup Boost &amp; Background Mode (preserves Edge passwords, Chrome &amp; Clipboard History)</li>
        <li>Removes <strong>29 safe consumer bloat apps</strong> &amp; Recall (<strong>never touches</strong> Store, Xbox, OneDrive, Outlook, Photos, Snipping Tool, Printers, Local Search, or Hello)</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>RAM Footprint, Kernel, PCIe MSI &amp; NVIDIA DRS</h3>
      <ul>
        <li>Disables hibernation (<code>powercfg /h off</code>, freeing 6–16 GB &amp; enforcing clean cold boots), <code>EnableSuperfetch=0</code> &amp; <code>EnablePrefetcher=0</code> on SSD/NVMe, <code>DisablePagingExecutive=1</code> (&ge;16 GB), and Memory Compression OFF (&ge;24 GB) — all 100% reverted on Factory Revert</li>
        <li><code>GlobalTimerResolutionRequests=1</code>, <code>PowerThrottlingOff=1</code>, MMCSS Games High Priority, and <strong>hardware-safe PCIe MSI Mode across GPU, USB xHCI Host Controllers, NIC &amp; HD Audio</strong> (only where the device already exposes MSI support)</li>
        <li>Trims <strong>40+ safe background services</strong> (smart physical-printer check protects <code>Spooler</code> when a real printer exists; strict Wi-Fi guard protects <code>WlanSvc</code>) &amp; disables <strong>75 periodic telemetry/CPU-spike scheduled tasks</strong></li>
        <li>Tunes <code>cs2.exe</code> NVIDIA DRS profile (Max Perf, Uncapped FPS, Unlimited Shader Cache, VSync Off &amp; High-Perf Texture Quality — deliberately Reflex-safe, with full <code>nvdrsdb*.bin</code> backup &amp; revert) &amp; adds CS2/FACEIT Defender exclusions</li>
        <li><strong>Automatic Fresh Universal Shader Cache Rebuild:</strong> Automatically purges DirectX (<code>D3DSCache</code>), NVIDIA, full AMD Radeon &amp; Intel Arc/iGPU shader caches, Steam CS2 (<code>shadercache/730</code>) &amp; Temp caches during 1-Click Optimize</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Universal Low-Jitter Network, Wi-Fi Guard &amp; Safe BBRv2</h3>
      <ul>
        <li><strong>100% Vendor-Agnostic Network Parity with WinJitterLab:</strong> Works across Realtek, Intel I219/I225/I226, Killer, Marvell &amp; Broadcom — disables Interrupt Moderation, Flow Control, EEE, SIPS, Green Ethernet, GigaLite, Modern Standby, Power Saving, LSOv2, RSC, ARP/NS Offload, Wake-on-LAN, OS Power Management &amp; <code>ms_pacer</code> while keeping HW Checksums ON</li>
        <li><strong>Explicit Ethernet vs Wi-Fi Competitive Guard:</strong> Flags a <code>WARN</code> in Live Audit &amp; the Network KPI card if you are gaming on Wi-Fi instead of wired Ethernet, while <strong>NEVER disabling Wi-Fi/WlanSvc</strong> when Wi-Fi is active</li>
        <li>Sets optimal <code>TX=512 / RX=512</code>, NIC <strong>MSI-X Mode &amp; High IRQ Priority</strong>, <code>PowerDownPll=0</code>, <code>PnPCapabilities=24</code>, <code>AFD=1500</code>, <code>TcpAckFrequency=1</code>, <code>TCPNoDelay=1</code> &amp; Cloudflare IPv4/IPv6 DNS</li>
        <li><strong>Safe BBRv2 + Kernel Pacing (<code>always</code>):</strong> Disables IPv4/IPv6 <code>loopbacklargemtu</code> first, runs <strong>6 live loopback stress tests</strong>, and auto-rolls back to CUBIC if anything fails</li>
        <li><strong>1.0 Gbps Full Duplex Link Negotiation (Default on 2.5GbE+ NICs):</strong> Caps multi-gig Ethernet NICs to 1.0 Gbps Full Duplex by default to tame bursty router/ISP queuing and keep loaded jitter low. <strong>Disable for &gt;1 Gbps internet speed — test your bufferbloat with this option ON vs OFF (recommended)</strong> (auto-skipped on &le;1G NICs; 100% restored on Factory Revert)</li>
      </ul>
    </td>
  </tr>
</table>

---

## Native 1-Click NVIDIA GPU Auto-Overclock (Zero Afterburner)

Built strictly for **modern NVIDIA GPUs** (automatically detects and skips AMD Radeon &amp; Intel Arc/iGPU cards so nothing incompatible is ever touched).

1. **Auto-Detects Your Exact NVIDIA Card** (desktop vs laptop/mobile) via `nvidia-smi` &amp; PCI PnP properties.
2. **Applies Directly via Native NVIDIA Driver (`nvml.dll`):** Sets your card's safe **stock-voltage** core/memory offset &amp; power limit with **ZERO MSI Afterburner open, installed, or running in the background (0% sensor-polling overhead)**.
3. **Silent Boot Persistence:** Registers a lightweight SYSTEM scheduled task that re-applies your exact NVML offsets at boot/logon and exits in milliseconds. The task runs `C:\Program Files\WinCS2Lab\Apply_GPU_OC_AtLogon.ps1`, which only Administrators and SYSTEM can write.
4. **1-Click Stock GPU** resets clocks &amp; power limit to 100% stock natively via NVML and removes the startup task plus both the protected and legacy OC scripts.

<details>
<summary><strong>View All Supported NVIDIA GPU Profiles (35+ Desktop &amp; Laptop Models)</strong></summary>

| Series | Models Covered | Core / Mem / Power Limit | Notes |
| :--- | :--- | :--- | :--- |
| **RTX 50** | 5090 | `+200` / `+1500` / `100%` | Blackwell GDDR7 (stock 100% PL for 12V-2x6 safety) |
| **RTX 50** | 5080, 5070 Ti | `+250` / `+1500` / `105%` | Blackwell GDDR7 safe stock-voltage curve |
| **RTX 50** | 5070, 5060 Ti, 5060, 5050 | `+175` to `+225` / `+1000` to `+1500` / `105%` | Blackwell safe stock-voltage curve |
| **RTX 40** | 4090 | `+150` / `+1000` / `100%` | Ada Lovelace (stock 100% PL for 12VHPWR safety) |
| **RTX 40** | 4080S, 4080, 4070 Ti S, 4070 Ti, 4070S, 4070 | `+150` to `+175` / `+1000` to `+1200` / `102–103%` | Ada Lovelace safe stock-voltage curve |
| **RTX 40** | 4060 Ti, 4060 | `+150` / `+900` / `105%` | Ada Lovelace GDDR6 safe stock-voltage curve |
| **RTX 30** | 3090 Ti, 3090 | `+90` / `+600` / `100%` | Ampere GDDR6X (stock 100% PL for VRAM thermals) |
| **RTX 30** | 3080 Ti, 3080, 3070 Ti, 3070, 3060 Ti, 3060, 3050 | `+100` to `+125` / `+650` to `+850` / `102–105%` | Ampere safe stock-voltage curve |
| **RTX 20 / GTX 16** | 2080 Ti–2060, 1660 Ti–1650 | `+90` to `+105` / `+500` to `+700` / `100–104%` | Turing safe stock-voltage curve |
| **Laptop / Mobile** | RTX 50 / 40 / 30 / 20 Laptop &amp; Max-Q | `+75` to `+100` / `+300` to `+400` / `100%` | Thermal-safe mobile curve (stock power limit) |

</details>

---

## Minimalistic BIOS Checklist (What Windows Tools Cannot Do)

Windows scripts **cannot** modify BIOS settings — yet BIOS memory & CPU tuning is one of the **biggest real levers for CS2 1% low FPS** (often worth **+10% to +25% P1 FPS** on CPU-bound systems, far more than any Windows registry tweak).

1. **Update BIOS & Chipset Drivers:** Flash the latest stable motherboard BIOS (newer AGESA / Intel microcode reduces memory latency and fixes scheduling bugs).
2. **Enable EXPO (AMD) or XMP (Intel):** Never run DDR4/DDR5 at stock JEDEC (`4800 MT/s` / `2133 MT/s`) — WinCS2Lab's Live Audit automatically warns you if EXPO/XMP is off.
3. **Enable Resizable BAR (`ReBAR`) & `Above 4G Decoding`:** Free GPU/VRAM efficiency on modern NVIDIA/AMD/Intel cards.
4. **AMD Ryzen — Enable PBO + Conservative Curve Optimizer:**
   - Enable **Precision Boost Overdrive (PBO)** and apply a conservative negative **Curve Optimizer** offset (start at `-10` to `-15`, test stability with **OCCT** or **CoreCycler**, and verify clocks in HWiNFO so you don't cause clock-stretching).
5. **Tighten RAM Secondary / Tertiary Timings (Biggest Untapped CS2 P1 Lever):**
   - Stock EXPO/XMP profiles leave secondary timings (`tREFI`, `tRFC`, `tRRDS/L`, `tFAW`, `tWR`) very loose. Tightening them on Hynix DDR5 or B-die/Rev-E DDR4 cuts memory latency dramatically — always stability-test afterward (e.g., **TestMem5 / OCCT / Karhu**).

### Recommended Community Guides & Videos
- **DDR5 Hynix Easy Timings (Video):** [Actually Hardcore Overclocking (Buildzoid) — Easy Memory Timings for Hynix DDR5 with Ryzen](https://www.youtube.com/watch?v=dlYxmRcdLVw)
- **DDR4 Complete OC Bible (Written):** [integralfx / MemTestHelper — DDR4 OC Guide (GitHub)](https://github.com/integralfx/MemTestHelper/blob/oc-guide/DDR4%20OC%20Guide.md)
- **AMD PBO2 & Curve Optimizer (Video):** [Optimum — Fixing Ryzen 7000: PBO2 & Curve Optimizer Tune](https://www.youtube.com/watch?v=FaOYYHNGlLs)
- **Deep Technical Ryzen X3D Tuning (Written):** [SkatterBencher #82 — Ryzen 7 9800X3D (PBO, Curve Optimizer & Curve Shaper)](https://skatterbencher.com/2024/11/06/skatterbencher-82-ryzen-7-9800x3d-overclocked-to-5750-mhz/) · [SkatterBencher #60 — Ryzen 7 7800X3D Guide](https://skatterbencher.com/2023/04/05/skatterbencher-60-amd-ryzen-7-7800x3d-overclocked-to-5400-mhz/)

---

## How WinCS2Lab &amp; WinJitterLab Work Together

**WinCS2Lab** and **[WinJitterLab](https://winoptimusprime.github.io/WinJitterLab/)** are designed as two halves of the same CS2 optimization ecosystem — with **100% shared network parity** and **zero conflicts**:

| Tool | Role | What It Does |
| :--- | :--- | :--- |
| **[WinCS2Lab](https://winoptimusprime.github.io/WinCS2Lab/)** *(this tool)* | **Full PC, FPS &amp; System Optimizer** | Optimizes Windows 11 (Intel Hybrid / AMD X3D scheduling, NVMe/USB/PCIe MSI, Max Hz + MPO/HAGS/VRR, Steam WebView, 115+ privacy policies, 40+ services, 75 tasks, Penalty Software audit, Native NVML NVIDIA Auto-OC) **and includes 100% of WinJitterLab's network stack + Wi-Fi Guard**. |
| **[WinJitterLab](https://winoptimusprime.github.io/WinJitterLab/)** *(companion)* | **60Hz Live Telemetry, Bufferbloat Test &amp; Network-Only Tool** | Benchmarks live Unloaded &rarr; Download &rarr; Upload ping, jitter, packet loss &amp; 22 FACEIT/Valve server routes, detects PON fiber DBA &amp; ~1G ISP BNG bloat, and works standalone if you only want network tuning. |

**Recommended 3-Step Workflow:**
1. **Measure Baseline in WinJitterLab:** Check your unloaded ping/jitter, loaded bufferbloat, and closest FACEIT/Valve relays before changing anything.
2. **Optimize in WinCS2Lab:** Run **1-Click Optimize** (covers OS, Steam, PCIe MSI, GPU + the full network profile) and optionally run **Smart NVIDIA Auto-OC**.
3. **Verify in WinJitterLab:** Click **Launch WinJitterLab** right inside WinCS2Lab's Match-Day Utilities panel to compare your before/after 60Hz plots. *(Safe rollback guarantee: WinJitterLab's `Restore` only reverts network keys and never undoes WinCS2Lab's OS/GPU tweaks.)*

---

## Built-In Match-Day Utilities &amp; Safety Guarantees

- **Launch Steam (No Core 0 Affinity):** Dynamically excludes Core 0 (CPU 0 &amp; 1) and saves a 1-click Desktop shortcut.
- **CS2 Match Mode &amp; Live Sensor-Polling Guard:** Detects and closes background hardware sensor-polling tools (`HWiNFO`, `RTSS`, `Afterburner`, `Overwolf`, `OpenHardwareMonitor`) + heavy browsers and trims idle RAM while keeping Steam, FACEIT AC, TeamSpeak 3, and Discord running.
- **Clean Shader &amp; Temp Caches:** Safely clears NVIDIA `DXCache`/`GLCache`/`NV_Cache`, DirectX `D3DSCache`, `%TEMP%`, and `CrashDumps` without touching Steam or CS2 configs.
- **Live RAM EXPO / XMP Audit:** Reads real configured DDR4/DDR5 speed and flags sticks running at stock JEDEC.

### Safety &amp; Anti-Cheat Guarantees
- **Zero Sketchy Binaries:** 100% pure readable PowerShell using native Windows APIs. Zero telemetry.
- **Anti-Cheat Requirements Preserved:** Never disables VBS, HVCI (Memory Integrity), Secure Boot, TPM 2.0, Windows Defender Real-Time Protection, or any audio device. Safe with **FACEIT AC, VAC, Vanguard, EAC, and BattlEye**.
- **Least-privilege GPU OC persistence:** Elevated startup/logon tasks only execute the admin-locked script under `C:\Program Files\WinCS2Lab\`. Ordinary users cannot modify that file. Upgrades and Factory Revert remove any leftover user-profile OC task/script from earlier versions.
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
  <sub>MIT License &middot; Sister project: <a href="https://winoptimusprime.github.io/WinJitterLab/">WinJitterLab</a> (Live Bufferbloat &amp; Sub-ms Jitter Dashboard)</sub>
</div>
