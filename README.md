<p align="right">
  <a href="README.md"><img src="./assets/lang-en-active.svg" alt="English" width="88" height="26"></a>&nbsp;<a href="README.de.md"><img src="./assets/lang-de.svg" alt="Deutsch" width="92" height="26"></a>
</p>

<div align="center">

<img src="./assets/banner.svg" alt="HP ENVY 5030 USB Fix — Restores official HP PCL-3, WIA scanner and REST interfaces on Windows 10/11" width="100%">

<p>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest"><img src="https://img.shields.io/github/v/release/Kinimod9/HP-ENVY-5030-Win11-USB-Fix?style=flat-square&label=release&labelColor=161b22&color=1f6feb" alt="Latest release" height="26"></a>&nbsp;&nbsp;<img src="./assets/badge-ps.svg" alt="PowerShell 5.1+" width="134" height="26">&nbsp;&nbsp;<a href="LICENSE"><img src="./assets/badge-license.svg" alt="MIT License" width="107" height="26"></a>
</p>

<p>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/Fix-HP-ENVY-5030.ps1"><img src="./assets/btn-download.svg" alt="Download latest (.ps1)" width="214" height="38"></a><br>
  <sub><a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/HP-ENVY-5030-Win11-USB-Fix-Windows.zip">Archive (.zip)</a> · <a href="Fix-HP-ENVY-5030.ps1">View Source (.ps1)</a> · <a href="#quick-start">Quick Start</a> · <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases">All Releases</a></sub>
</p>

</div>

## The Problem

On Windows 10 and Windows 11, connecting an **HP ENVY 5030** (`USB\VID_03F0&PID_0853`) via USB often triggers a driver/interface conflict where Windows overrides the official HP driver with the generic **IPP-over-USB** stack:

```mermaid
flowchart TD
    USB["HP ENVY 5030 USB Composite Device<br/>USB\\VID_03F0&PID_0853"]

    subgraph Broken ["Broken State (Windows IPP-over-USB Hijack)"]
        PI00["Interface 0: PI_00<br/>usbprint.inf + eSCL (Blocks HP WIA Scanner)"]
        MI01_B["Interface 1: MI_01<br/>Microsoft IPP Class Driver (prnms012.inf)"]
        PI02["Interface 2: PI_02<br/>usbprint.inf (Blocks HP REST / Ink Levels)"]
        PI03["Interface 3: PI_03<br/>usbprint.inf (Blocks HP WinUSB)"]
    end

    subgraph Fixed ["Fixed State (Official HP Native Interfaces)"]
        MI00["Interface 0: MI_00<br/>HP ENVY 5000 (USB) WIA/TWAIN Scanner (HPWia_EN5000.INF)"]
        MI01_F["Interface 1: MI_01<br/>HP ENVY 5000 series PCL-3 (hpygid24_v4.inf)"]
        MI02["Interface 2: MI_02<br/>HP ENVY 5000 series(REST) (HPRestStub.INF)"]
        MI03["Interface 3: MI_03<br/>ENVY 5000 series WinUSB (HPWinUSBStub.INF)"]
    end

    USB -->|Windows loads IPP descriptors| Broken
    USB -.->|NewInterfaceUsage=0 & UsbPrint Only=1| Fixed
```

As a result, **HP Printer Assistant**, **HP Scan**, and **HP Smart** lose communication over USB, ink levels disappear, scanning fails (`CM_PROB_PHANTOM` on `MI_00`), and the setup wizard keeps popping up even though the cable is plugged in.

## What This Fix Does

| Step | Action | Details |
| :---: | :--- | :--- |
| **1** | **Disable IPP-over-USB switching** | Sets `NewInterfaceUsage = 0` under `HKLM:\SYSTEM\CurrentControlSet\Control\usbflags\03F00853*` (auto-detecting revision or defaulting to `03F008530314`). |
| **2** | **Force classic `USBPRINT` mode** | Sets `UsbPrint Only = 1` under `HKLM:\...\Print\Monitors\USB Monitor\Ports\USB00x` so Windows does not revert to IPP-over-USB. |
| **3** | **Clean conflicting PnP nodes** | Removes stale `VID_03F0&PID_0853&PI_*` and `SWD\ESCLUSB` nodes via `pnputil`. |
| **4** | **Re-register HP DriverStore INFs** | Re-adds `HPWia_EN5000.INF`, `HPRestStub.INF`, `HPWinUSBStub.INF`, and `hpygid24_v4.inf` from `Program Files\HP\HP ENVY 5000 series\DriverStore`. |
| **5** | **Reinitialize USB & services** | Restarts the USB composite device, `Spooler`, and `StiSvc` (WIA), and restores `HP ENVY 5000 series PCL-3` on the queue. |
| **6** | **Install persistent logon guard** | Creates `HP_ENVY_5030_Ensure_HP_Driver` (`RunLevel Highest`) to verify registry keys and switch back automatically if Windows Update reverts to IPP. |

## Quick Start

100% readable plain-text PowerShell 5.1+ ([`Fix-HP-ENVY-5030.ps1`](Fix-HP-ENVY-5030.ps1)) — zero third-party dependencies, prompts for UAC Administrator rights when needed. `-Uninstall` removes the logon task; the other changes can be undone by hand (see [Undo](#undo)).

### Prerequisites
Install the official HP Basic / Full Feature driver package once (so `HP ENVY 5000 series PCL-3` and `C:\Program Files\HP\HP ENVY 5000 series\DriverStore` exist on your system).

### Option A: Download & Run Script
1. Download [`Fix-HP-ENVY-5030.ps1`](https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/Fix-HP-ENVY-5030.ps1).
2. Run it from PowerShell (using `-ExecutionPolicy Bypass` avoids Windows blocking browser-downloaded `.ps1` files):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Fix-HP-ENVY-5030.ps1
   ```
3. Confirm the **UAC Administrator prompt**.

### Option B: Clone & Run with Parameters
```powershell
git clone https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix.git
cd HP-ENVY-5030-Win11-USB-Fix
.\Fix-HP-ENVY-5030.ps1
```

| Parameter | Behavior |
| :--- | :--- |
| `-SkipTask` | Apply the fix once without creating the logon scheduled task. |
| `-Uninstall` | Remove the `HP_ENVY_5030_Ensure_HP_Driver` scheduled task only (registry values, driver and removed devices are left as they are, see [Undo](#undo)). |
| `-NoPause` | Exit immediately without waiting for Enter. |
| `-PrinterName` / `-TargetDriver` | Override queue or driver name if localized. |

## Undo

The script does not save the previous state, so it cannot restore it automatically. To go back to the Windows default, run these steps in an **Administrator PowerShell** and in this order (the logon task would otherwise re-apply the fix at the next sign-in):

1. **Remove the logon task:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Fix-HP-ENVY-5030.ps1 -Uninstall
   ```
2. **Remove the USB flag** (step 1 of the fix) for every printer revision key:
   ```powershell
   Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\usbflags' |
       Where-Object { $_.PSChildName -match '^03F00853' } |
       ForEach-Object { Remove-ItemProperty -Path $_.PSPath -Name 'NewInterfaceUsage' -ErrorAction SilentlyContinue }
   ```
3. **Remove the port flag** (step 2). Replace `USB001` with the port of your printer queue (`Get-Printer | Select-Object Name, PortName`):
   ```powershell
   Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Print\Monitors\USB Monitor\Ports\USB001' -Name 'UsbPrint Only'
   ```
4. **Unplug the printer, restart Windows, plug it back in.** Windows should then set up the IPP-over-USB / eSCL devices again that step 3 of the fix removed.
5. **Printer driver:** if Windows does not switch the queue back by itself, remove the printer under *Settings → Bluetooth & devices → Printers & scanners* and add it again.

The HP driver packages that step 4 of the fix registered stay in the Windows driver store. They come from the official HP installation; leave them in place unless you uninstall the HP software.

## About

Built by [Kinimod9](https://github.com/Kinimod9) with the help of **Claude** (Anthropic) and **Gemini Code Assist** (Google).

## License

Licensed under the [MIT License](LICENSE).
