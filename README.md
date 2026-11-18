<div align="center">

# 🖨️ HP ENVY 5030 Windows 11 USB Fix

**Stops Windows 10/11 from hijacking your USB-connected HP ENVY 5030 / 5000 series printer with `Microsoft IPP Class Driver` (`PI_xx`), restoring the official HP PCL-3 driver, WIA scanner, and HP REST status/ink monitoring.**

<p>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest">
    <img src="https://img.shields.io/github/v/release/Kinimod9/HP-ENVY-5030-Win11-USB-Fix?style=flat-square&logo=github&label=Release&color=2563eb" alt="Latest Release">
  </a>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases">
    <img src="https://img.shields.io/github/downloads/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/total?style=flat-square&logo=github&label=Downloads&color=16a34a" alt="Total Downloads">
  </a>
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-5391fe?style=flat-square&logo=powershell&logoColor=white" alt="PowerShell 5.1+">
  <img src="https://img.shields.io/badge/Windows-10_%2F_11-0078d4?style=flat-square&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0id2hpdGUiPjxwYXRoIGQ9Ik0zIDNoOC41djguNUgzVjN6bTkuNSAwSDIxdjguNWgtOC41VjN6TTMgMTIuNWg4LjVWMjFIM3YtOC41em05LjUgMEgyMVYyMWgtOC41di04LjV6Ii8%2BPC9zdmc%2B" alt="Windows 10 / 11">
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-eab308?style=flat-square" alt="License: MIT">
  </a>
</p>

*(🇩🇪 [Deutsche Beschreibung & Direkt-Download weiter unten](#-deutsche-beschreibung))*

---

### 📥 Direct Download

Single PowerShell script — prompts automatically for Administrator privileges (UAC) when needed.

<p>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/Fix-HP-ENVY-5030.ps1">
    <img src="https://img.shields.io/badge/Download-Fix--HP--ENVY--5030.ps1-16a34a?style=for-the-badge&labelColor=1f2937&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0id2hpdGUiPjxwYXRoIGQ9Ik0zIDNoOC41djguNUgzVjN6bTkuNSAwSDIxdjguNWgtOC41VjN6TTMgMTIuNWg4LjVWMjFIM3YtOC41em05LjUgMEgyMVYyMWgtOC41di04LjV6Ii8%2BPC9zdmc%2B" alt="Download Fix-HP-ENVY-5030.ps1" height="34">
  </a>
  &nbsp;
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/HP-ENVY-5030-Win11-USB-Fix-Windows.zip">
    <img src="https://img.shields.io/badge/Download-Archive_.zip-0284c7?style=for-the-badge&labelColor=1f2937&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0id2hpdGUiPjxwYXRoIGQ9Ik0yMCA2aC04bC0yLTJINGMtMS4xIDAtMiAuOS0yIDJ2MTJjMCAxLjEuOSAyIDIgMmgxNmMxLjEgMCAyLS45IDItMlY4YzAtMS4xLS45LTItMi0yem0tMiA2aC0ydjJoMnYyaC0ydjJoLTJ2LTJoMnYtMmgtMnYtMmgydi0yaC0yVjhoMnYyaDJ2MnoiLz48L3N2Zz4%3D" alt="Download ZIP Archive" height="34">
  </a>
</p>

<sub>Pure PowerShell 5.1+ • Zero third-party dependencies • <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases">All Releases</a></sub>

</div>

---

## 💡 The Problem

On Windows 10 and Windows 11, connecting an **HP ENVY 5030** (`USB\VID_03F0&PID_0853`) via USB often triggers a driver/interface conflict where Windows overrides the official HP driver with the generic **IPP-over-USB** stack:

```mermaid
flowchart TD
    USB["HP ENVY 5030 USB Composite Device\nUSB\\VID_03F0&PID_0853"]

    subgraph Broken ["Broken State (Windows IPP-over-USB Hijack)"]
        PI00["Interface 0: PI_00\nusbprint.inf + eSCL (Blocks HP WIA Scanner)"]
        MI01_B["Interface 1: MI_01\nMicrosoft IPP Class Driver (prnms012.inf)"]
        PI02["Interface 2: PI_02\nusbprint.inf (Blocks HP REST / Ink Levels)"]
        PI03["Interface 3: PI_03\nusbprint.inf (Blocks HP WinUSB)"]
    end

    subgraph Fixed ["Fixed State (Official HP Native Interfaces)"]
        MI00["Interface 0: MI_00\nHP ENVY 5000 (USB) WIA/TWAIN Scanner (HPWia_EN5000.INF)"]
        MI01_F["Interface 1: MI_01\nHP ENVY 5000 series PCL-3 (hpygid24_v4.inf)"]
        MI02["Interface 2: MI_02\nHP ENVY 5000 series(REST) (HPRestStub.INF)"]
        MI03["Interface 3: MI_03\nENVY 5000 series WinUSB (HPWinUSBStub.INF)"]
    end

    USB -->|Windows loads IPP descriptors| Broken
    USB -.->|NewInterfaceUsage=0 & UsbPrint Only=1| Fixed
```

As a result, **HP Printer Assistant**, **HP Scan**, and **HP Smart** lose communication over USB, ink levels disappear, scanning fails (`CM_PROB_PHANTOM` on `MI_00`), and the setup wizard keeps popping up even though the cable is plugged in.

---

## ✨ What This Fix Does

1. **Disables IPP-over-USB descriptor switching (`NewInterfaceUsage = 0`):**  
   Sets `NewInterfaceUsage = 0` under `HKLM:\SYSTEM\CurrentControlSet\Control\usbflags\03F00853*` (auto-detecting the connected revision or defaulting to `03F008530314`).
2. **Forces classic `USBPRINT` port mode (`UsbPrint Only = 1`):**  
   Configures `HKLM:\SYSTEM\CurrentControlSet\Control\Print\Monitors\USB Monitor\Ports\USB00x` so the Windows USB print monitor does not revert to IPP-over-USB.
3. **Cleans up conflicting PnP nodes:**  
   Removes stale `VID_03F0&PID_0853&PI_*` and `SWD\ESCLUSB` nodes via `pnputil`.
4. **Re-registers official HP DriverStore INF drivers:**  
   Adds `HPWia_EN5000.INF`, `HPRestStub.INF`, `HPWinUSBStub.INF`, and `hpygid24_v4.inf` if installed under `Program Files\HP\HP ENVY 5000 series\DriverStore`.
5. **Reinitializes USB & Windows Print/Scan services:**  
   Restarts the connected USB composite device, `Spooler`, and `StiSvc` (WIA), and sets the printer queue back to `HP ENVY 5000 series PCL-3`.
6. **Persistent logon guard (`HP_ENVY_5030_Ensure_HP_Driver`):**  
   Creates a `RunLevel Highest` logon scheduled task that verifies `NewInterfaceUsage = 0`, `UsbPrint Only = 1`, and switches the queue back immediately if a Windows Update reverts it to `Microsoft IPP Class Driver`.

---

## 🚀 Quick Start

### Prerequisites
Install the official HP Basic / Full Feature driver package once (so `HP ENVY 5000 series PCL-3` and `C:\Program Files\HP\HP ENVY 5000 series\DriverStore` exist on your system).

### Option A: Download & Run Script
1. Download [`Fix-HP-ENVY-5030.ps1`](https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/Fix-HP-ENVY-5030.ps1).
2. Right-click the file → **Run with PowerShell** (or run from PowerShell):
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

Optional parameters:
- `-SkipTask` — Apply the fix once without creating the logon scheduled task.
- `-Uninstall` — Remove the `HP_ENVY_5030_Ensure_HP_Driver` scheduled task.
- `-NoPause` — Exit immediately without waiting for Enter.
- `-PrinterName` / `-TargetDriver` — Override queue or driver name if localized.

---

## 🇩🇪 Deutsche Beschreibung

### 💡 Das Problem
Unter Windows 10 und Windows 11 kapert Windows bei per USB angeschlossenen **HP ENVY 5030** Druckern (`USB\VID_03F0&PID_0853`) häufig die USB-Schnittstellen für seinen generischen **IPP-over-USB-Treiber** (`PI_00`, `PI_02`, `PI_03` + `Microsoft IPP Class Driver`).

Die Folge:
- **HP Scan / WIA** findet keinen Scanner mehr (`MI_00` hängt als Phantomgerät fest).
- **HP Printer Assistant / HP Smart** zeigt den Drucker trotz USB-Kabel als getrennt an oder startet immer wieder den Einrichtungsassistenten (`MI_02` REST-Kanal blockiert).
- Tintenfüllstände und Wartungsfunktionen funktionieren nicht mehr.

---

<div align="center">

### 📥 Direkt-Download

Einzelnes PowerShell-Skript — fordert bei Bedarf automatisch Administratorrechte (UAC) an.

<p>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/Fix-HP-ENVY-5030.ps1">
    <img src="https://img.shields.io/badge/Herunterladen-Fix--HP--ENVY--5030.ps1-16a34a?style=for-the-badge&labelColor=1f2937&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0id2hpdGUiPjxwYXRoIGQ9Ik0zIDNoOC41djguNUgzVjN6bTkuNSAwSDIxdjguNWgtOC41VjN6TTMgMTIuNWg4LjVWMjFIM3YtOC41em05LjUgMEgyMVYyMWgtOC41di04LjV6Ii8%2BPC9zdmc%2B" alt="Fix-HP-ENVY-5030.ps1 herunterladen" height="34">
  </a>
  &nbsp;
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/HP-ENVY-5030-Win11-USB-Fix-Windows.zip">
    <img src="https://img.shields.io/badge/Herunterladen-Archiv_.zip-0284c7?style=for-the-badge&labelColor=1f2937&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0id2hpdGUiPjxwYXRoIGQ9Ik0yMCA2aC04bC0yLTJINGMtMS4xIDAtMiAuOS0yIDJ2MTJjMCAxLjEuOSAyIDIgMmgxNmMxLjEgMCAyLS45IDItMlY4YzAtMS4xLS45LTItMi0yem0tMiA2aC0ydjJoMnYyaC0ydjJoLTJ2LTJoMnYtMmgtMnYtMmgydi0yaC0yVjhoMnYyaDJ2MnoiLz48L3N2Zz4%3D" alt="ZIP-Archiv herunterladen" height="34">
  </a>
</p>

<sub>Reines PowerShell 5.1+ • Keine Zusatzprogramme nötig • <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases">Alle Releases</a></sub>

</div>

---

### ✨ Was das Skript repariert
1. **USB-Flags setzen (`NewInterfaceUsage = 0`):** Verhindert, dass Windows das USB-Verbundgerät in den IPP-over-USB-Modus (`PI_xx`) schaltet.
2. **USB-Druckport schützen (`UsbPrint Only = 1`):** Hält den Port `USB001` (bzw. den erkannten USB-Port) im nativen `USBPRINT`-Modus.
3. **Konfliktknoten entfernen & HP-Treiber aktivieren:** Bereinigt blockierende `PI_xx`-/`ESCLUSB`-Geräte, bindet die offiziellen HP-INF-Treiber (`WIA`, `REST`, `WinUSB`, `PCL-3`) ein und stellt die Druckwarteschlange zurück auf **`HP ENVY 5000 series PCL-3`**.
4. **Dauerhafter Logon-Schutz (`HP_ENVY_5030_Ensure_HP_Driver`):** Richtet eine geplante Aufgabe mit höchsten Rechten (`RunLevel Highest`) ein, die beim Anmelden `NewInterfaceUsage=0`, `UsbPrint Only=1` und den PCL-3-Treiber automatisch wiederherstellt, falls ein Windows-Update sie zurücksetzt.

### Anwendung
1. Voraussetzung: Das offizielle HP Basistreiber-Paket für den HP ENVY 5000 / 5030 muss einmalig installiert sein.
2. Skript herunterladen, Rechtsklick → **Mit PowerShell ausführen** (oder in PowerShell `.\Fix-HP-ENVY-5030.ps1` starten) und UAC bestätigen.
3. Zum Entfernen der Schutzaufgabe: `.\Fix-HP-ENVY-5030.ps1 -Uninstall`.

---

## 📄 License

Licensed under the [MIT License](LICENSE).
