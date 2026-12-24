<p align="right">
  <a href="README.md"><img src="./assets/lang-en.svg" alt="English" width="88" height="26"></a>&nbsp;<a href="README.de.md"><img src="./assets/lang-de-active.svg" alt="Deutsch" width="92" height="26"></a>
</p>

<div align="center">

<img src="./assets/banner.svg" alt="HP ENVY 5030 USB Fix — Stellt die offiziellen HP PCL-3-, WIA-Scanner- und REST-Schnittstellen unter Windows 10/11 wieder her" width="100%">

<p>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest"><img src="https://img.shields.io/github/v/release/Kinimod9/HP-ENVY-5030-Win11-USB-Fix?style=flat-square&label=release&labelColor=161b22&color=1f6feb" alt="Neuestes Release" height="26"></a>&nbsp;&nbsp;<img src="./assets/badge-ps.svg" alt="PowerShell 5.1+" width="134" height="26">&nbsp;&nbsp;<a href="LICENSE"><img src="./assets/badge-license.svg" alt="MIT-Lizenz" width="107" height="26"></a>
</p>

<p>
  <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/Fix-HP-ENVY-5030.ps1"><img src="./assets/btn-download.svg" alt="Neueste Version herunterladen (.ps1)" width="214" height="38"></a><br>
  <sub><a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/HP-ENVY-5030-Win11-USB-Fix-Windows.zip">Archiv (.zip)</a> · <a href="Fix-HP-ENVY-5030.ps1">Quellcode ansehen (.ps1)</a> · <a href="#schnellstart">Schnellstart</a> · <a href="https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases">Alle Releases</a></sub>
</p>

</div>

## Das Problem

Unter Windows 10 und Windows 11 führt das Anschließen eines **HP ENVY 5030** (`USB\VID_03F0&PID_0853`) per USB häufig zu einem Treiber- und Schnittstellenkonflikt, bei dem Windows den offiziellen HP-Treiber durch den generischen **IPP-over-USB**-Stack ersetzt:

```mermaid
flowchart TD
    USB["HP ENVY 5030 USB-Verbundgerät<br/>USB\\VID_03F0&PID_0853"]

    subgraph Broken ["Fehlerhafter Zustand (Windows IPP-over-USB-Übernahme)"]
        PI00["Schnittstelle 0: PI_00<br/>usbprint.inf + eSCL (blockiert HP WIA-Scanner)"]
        MI01_B["Schnittstelle 1: MI_01<br/>Microsoft IPP Class Driver (prnms012.inf)"]
        PI02["Schnittstelle 2: PI_02<br/>usbprint.inf (blockiert HP REST / Tintenstände)"]
        PI03["Schnittstelle 3: PI_03<br/>usbprint.inf (blockiert HP WinUSB)"]
    end

    subgraph Fixed ["Behobener Zustand (Offizielle native HP-Schnittstellen)"]
        MI00["Schnittstelle 0: MI_00<br/>HP ENVY 5000 (USB) WIA/TWAIN Scanner (HPWia_EN5000.INF)"]
        MI01_F["Schnittstelle 1: MI_01<br/>HP ENVY 5000 series PCL-3 (hpygid24_v4.inf)"]
        MI02["Schnittstelle 2: MI_02<br/>HP ENVY 5000 series(REST) (HPRestStub.INF)"]
        MI03["Schnittstelle 3: MI_03<br/>ENVY 5000 series WinUSB (HPWinUSBStub.INF)"]
    end

    USB -->|Windows lädt IPP-Deskriptoren| Broken
    USB -.->|NewInterfaceUsage=0 & UsbPrint Only=1| Fixed
```

In der Folge verlieren **HP Printer Assistant**, **HP Scan** und **HP Smart** die Verbindung über USB, Tintenstände verschwinden, das Scannen schlägt fehl (`CM_PROB_PHANTOM` auf `MI_00`) und der Einrichtungsassistent öffnet sich immer wieder, obwohl das Kabel angeschlossen ist.

## Was dieser Fix macht

| Schritt | Aktion | Details |
| :---: | :--- | :--- |
| **1** | **IPP-over-USB-Umschaltung deaktivieren** | Setzt `NewInterfaceUsage = 0` unter `HKLM:\SYSTEM\CurrentControlSet\Control\usbflags\03F00853*` (erkennt die Revision automatisch oder nutzt `03F008530314` als Fallback). |
| **2** | **Klassischen `USBPRINT`-Modus erzwingen** | Setzt `UsbPrint Only = 1` unter `HKLM:\...\Print\Monitors\USB Monitor\Ports\USB00x`, damit Windows nicht auf IPP-over-USB zurückfällt. |
| **3** | **Konfliktbehaftete PnP-Einträge bereinigen** | Entfernt veraltete `VID_03F0&PID_0853&PI_*`- und `SWD\ESCLUSB`-Geräte per `pnputil`. |
| **4** | **HP-DriverStore-INFs neu registrieren** | Registriert `HPWia_EN5000.INF`, `HPRestStub.INF`, `HPWinUSBStub.INF` und `hpygid24_v4.inf` aus `Program Files\HP\HP ENVY 5000 series\DriverStore` erneut. |
| **5** | **USB & Dienste neu initialisieren** | Startet das USB-Verbundgerät, `Spooler` und `StiSvc` (WIA) neu und weist der Druckerwarteschlange wieder `HP ENVY 5000 series PCL-3` zu. |
| **6** | **Dauerhaften Anmelde-Schutz einrichten** | Erstellt die Aufgabe `HP_ENVY_5030_Ensure_HP_Driver` (`RunLevel Highest`), die Registry-Werte prüft und automatisch zurückschaltet, falls Windows Update wieder auf IPP umstellt. |

## Schnellstart

100 % lesbares Klartext-Skript für PowerShell 5.1+ ([`Fix-HP-ENVY-5030.ps1`](Fix-HP-ENVY-5030.ps1)) — keine Drittanbieter-Abhängigkeiten, fordert bei Bedarf automatisch UAC-Administratorrechte an. `-Uninstall` entfernt die geplante Anmelde-Aufgabe; die übrigen Änderungen lassen sich manuell zurücksetzen (siehe [Rückgängig machen](#rückgängig-machen)).

### Voraussetzungen
Installiere einmalig das offizielle HP Basic- bzw. Full-Feature-Treiberpaket, sodass `HP ENVY 5000 series PCL-3` und `C:\Program Files\HP\HP ENVY 5000 series\DriverStore` auf dem System vorhanden sind.

### Option A: Skript herunterladen & ausführen
1. Lade [`Fix-HP-ENVY-5030.ps1`](https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix/releases/latest/download/Fix-HP-ENVY-5030.ps1) herunter.
2. Starte es in PowerShell (`-ExecutionPolicy Bypass` verhindert, dass Windows per Browser heruntergeladene `.ps1`-Dateien blockiert):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Fix-HP-ENVY-5030.ps1
   ```
3. Bestätige die **UAC-Administratorabfrage**.

### Option B: Klonen & mit Parametern ausführen
```powershell
git clone https://github.com/Kinimod9/HP-ENVY-5030-Win11-USB-Fix.git
cd HP-ENVY-5030-Win11-USB-Fix
.\Fix-HP-ENVY-5030.ps1
```

| Parameter | Verhalten |
| :--- | :--- |
| `-SkipTask` | Wendet den Fix einmalig an, ohne die geplante Anmelde-Aufgabe anzulegen. |
| `-Uninstall` | Entfernt nur die geplante Aufgabe `HP_ENVY_5030_Ensure_HP_Driver` (Registry-Werte, Treiber und entfernte Geräte bleiben unverändert, siehe [Rückgängig machen](#rückgängig-machen)). |
| `-NoPause` | Beendet das Skript sofort, ohne auf die Eingabetaste zu warten. |
| `-PrinterName` / `-TargetDriver` | Überschreibt den Namen der Druckerwarteschlange oder des Treibers, falls lokalisiert. |

## Rückgängig machen

Das Skript speichert den vorherigen Zustand nicht und kann ihn daher nicht automatisch wiederherstellen. Um zum Windows-Standard zurückzukehren, führe diese Schritte in einer **Administrator-PowerShell** in genau dieser Reihenfolge aus (andernfalls wendet die Anmelde-Aufgabe den Fix bei der nächsten Anmeldung erneut an):

1. **Geplante Anmelde-Aufgabe entfernen:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Fix-HP-ENVY-5030.ps1 -Uninstall
   ```
2. **USB-Flag entfernen** (Schritt 1 des Fix) für jeden Revisionsschlüssel des Druckers:
   ```powershell
   Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\usbflags' |
       Where-Object { $_.PSChildName -match '^03F00853' } |
       ForEach-Object { Remove-ItemProperty -Path $_.PSPath -Name 'NewInterfaceUsage' -ErrorAction SilentlyContinue }
   ```
3. **Port-Flag entfernen** (Schritt 2). Ersetze `USB001` durch den Port deiner Druckerwarteschlange (`Get-Printer | Select-Object Name, PortName`):
   ```powershell
   Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Print\Monitors\USB Monitor\Ports\USB001' -Name 'UsbPrint Only'
   ```
4. **Drucker abstecken, Windows neu starten, Drucker wieder anschließen.** Windows richtet daraufhin die IPP-over-USB- / eSCL-Geräte erneut ein, die in Schritt 3 entfernt wurden.
5. **Druckertreiber:** Falls Windows die Warteschlange nicht selbstständig zurückstellt, entferne den Drucker unter *Einstellungen → Bluetooth und Geräte → Drucker und Scanner* und füge ihn erneut hinzu.

Die in Schritt 4 registrierten HP-Treiberpakete bleiben im Windows-Treiberpaket-Speicher. Sie stammen aus der offiziellen HP-Installation und sollten dort bleiben, solange die HP-Software nicht deinstalliert wird.

## Über das Projekt

Entwickelt von [Kinimod9](https://github.com/Kinimod9) mit Unterstützung von **Claude** (Anthropic) und **Gemini Code Assist** (Google).

## Lizenz

Veröffentlicht unter der [MIT-Lizenz](LICENSE).
