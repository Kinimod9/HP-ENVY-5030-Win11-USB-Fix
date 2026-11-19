#Requires -Version 5.1
<#
.SYNOPSIS
    Fixes HP ENVY 5030 / 5000 series USB driver & interface hijacking under Windows 10/11.

.DESCRIPTION
    Resolves the Windows 10/11 IPP-over-USB conflict where Windows binds the printer to
    "Microsoft IPP Class Driver" and switches USB interfaces to PI_xx descriptors, blocking
    official HP software (HP Printer Assistant, HP Scan / WIA, REST status & ink levels).

    What this script does:
      1. Sets NewInterfaceUsage = 0 under HKLM usbflags for VID_03F0 & PID_0853.
      2. Sets UsbPrint Only = 1 on the active USB print monitor port (e.g. USB001).
      3. Removes conflicting IPP-over-USB (PI_xx) and SWD\ESCLUSB PnP device nodes.
      4. Registers official HP DriverStore INF files (WIA Scanner, REST, WinUSB, PCL-3).
      5. Restarts the HP USB composite device (if connected) and restarts Spooler / StiSvc.
      6. Switches the printer queue back to "HP ENVY 5000 series PCL-3".
      7. Registers a logon scheduled task ("HP_ENVY_5030_Ensure_HP_Driver") to protect
         these settings against future Windows Updates.

.PARAMETER PrinterName
    Windows printer queue name. Default: "HP ENVY 5000 series".

.PARAMETER TargetDriver
    Official HP printer driver name. Default: "HP ENVY 5000 series PCL-3".

.PARAMETER SkipTask
    Skip creating the logon protection scheduled task.

.PARAMETER Uninstall
    Remove the logon protection scheduled task and exit.

.PARAMETER NoPause
    Do not wait for Enter before exiting when run interactively.
#>
[CmdletBinding()]
param(
    [string]$PrinterName = 'HP ENVY 5000 series',
    [string]$TargetDriver = 'HP ENVY 5000 series PCL-3',
    [switch]$SkipTask,
    [switch]$Uninstall,
    [switch]$NoPause
)

$ErrorActionPreference = 'Continue'
$TaskName = 'HP_ENVY_5030_Ensure_HP_Driver'
$DefaultUsbFlagsKey = '03F008530314'

# Self-elevate to Administrator if needed
$principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($PrinterName -ne 'HP ENVY 5000 series') { $argList += @('-PrinterName', "`"$PrinterName`"") }
    if ($TargetDriver -ne 'HP ENVY 5000 series PCL-3') { $argList += @('-TargetDriver', "`"$TargetDriver`"") }
    if ($SkipTask) { $argList += '-SkipTask' }
    if ($Uninstall) { $argList += '-Uninstall' }
    if ($NoPause) { $argList += '-NoPause' }

    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

function Resolve-UsbFlagsKeys {
    $keys = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    [void]$keys.Add($DefaultUsbFlagsKey)

    $usbFlagsRoot = 'HKLM:\SYSTEM\CurrentControlSet\Control\usbflags'
    if (Test-Path $usbFlagsRoot) {
        Get-ChildItem -Path $usbFlagsRoot -ErrorAction SilentlyContinue |
            Where-Object { $_.PSChildName -match '^03F00853' } |
            ForEach-Object { [void]$keys.Add($_.PSChildName) }
    }

    $connected = Get-PnpDevice -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceId -match '^USB\\VID_03F0&PID_0853\\' }
    foreach ($dev in $connected) {
        foreach ($hwId in $dev.HardwareID) {
            if ($hwId -match 'REV_([0-9A-Fa-f]{4})') {
                [void]$keys.Add("03F00853$($Matches[1].ToUpperInvariant())")
            }
        }
    }

    return @($keys)
}

function Resolve-UsbPrinterPort {
    param([string]$QueueName)

    $printer = Get-Printer -Name $QueueName -ErrorAction SilentlyContinue
    if ($printer -and $printer.PortName -match '^USB\d+$') {
        return $printer.PortName
    }
    return 'USB001'
}

$logPath = Join-Path $env:TEMP 'HP_ENVY_5030_Fix.log'
Start-Transcript -Path $logPath -Force | Out-Null

try {
    Write-Host '=== HP ENVY 5030 Windows 10/11 USB Driver Fix ===' -ForegroundColor Cyan

    if ($Uninstall) {
        Write-Host "[Uninstall] Removing scheduled task '$TaskName'..." -ForegroundColor Yellow
        if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
            Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
            Write-Host "  OK: Scheduled task '$TaskName' removed." -ForegroundColor Green
        } else {
            Write-Host "  Info: Scheduled task '$TaskName' was not present." -ForegroundColor DarkYellow
        }
        return
    }

    # 1. Registry flags against Windows IPP-over-USB hijacking
    Write-Host '[1/6] Configuring USB and USBPRINT registry flags...' -ForegroundColor Yellow
    $usbFlagsKeys = Resolve-UsbFlagsKeys
    foreach ($flagKey in $usbFlagsKeys) {
        $usbFlagsPath = "HKLM:\SYSTEM\CurrentControlSet\Control\usbflags\$flagKey"
        if (-not (Test-Path $usbFlagsPath)) {
            New-Item -Path $usbFlagsPath -Force | Out-Null
        }
        New-ItemProperty -Path $usbFlagsPath -Name 'NewInterfaceUsage' -Value 0 -PropertyType DWord -Force | Out-Null
        Write-Host "  OK: $usbFlagsPath -> NewInterfaceUsage = 0"
    }

    $usbPortName = Resolve-UsbPrinterPort -QueueName $PrinterName
    $usbMonPortPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Print\Monitors\USB Monitor\Ports\$usbPortName"
    if (-not (Test-Path $usbMonPortPath)) {
        New-Item -Path $usbMonPortPath -Force | Out-Null
    }
    New-ItemProperty -Path $usbMonPortPath -Name 'UsbPrint Only' -Value 1 -PropertyType DWord -Force | Out-Null
    Write-Host "  OK: $usbMonPortPath -> UsbPrint Only = 1"

    # 2. Remove conflicting IPP-over-USB (PI_xx) and eSCL PnP nodes
    Write-Host '[2/6] Checking for conflicting IPP-over-USB / eSCL PnP nodes...' -ForegroundColor Yellow
    $conflictDevices = Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object {
        $_.InstanceId -match 'VID_03F0&PID_0853&PI_|^SWD\\ESCLUSB'
    }
    if ($conflictDevices) {
        foreach ($dev in $conflictDevices) {
            Write-Host "  Removing: $($dev.FriendlyName) ($($dev.InstanceId))"
            & pnputil.exe /remove-device "$($dev.InstanceId)" | Out-Host
        }
    } else {
        Write-Host '  No conflicting IPP-over-USB / eSCL devices found.'
    }

    # 3. Install / re-register official HP DriverStore INF drivers
    Write-Host '[3/6] Registering official HP DriverStore INF packages...' -ForegroundColor Yellow
    $driverStoreCandidates = @(
        (Join-Path $env:ProgramFiles 'HP\HP ENVY 5000 series\DriverStore'),
        (Join-Path ${env:ProgramFiles(x86)} 'HP\HP ENVY 5000 series\DriverStore')
    ) | Where-Object { $_ -and (Test-Path $_) }

    $driverStoreRoot = $driverStoreCandidates | Select-Object -First 1
    $infFiles = @(
        'NGScanDriver\HPWia_EN5000.INF',
        'HPRestStub\HPRestStub.INF',
        'HPWinUSBStub\HPWinUSBStub.INF',
        'YetiV4\hpygid24_v4.inf'
    )
    if ($driverStoreRoot) {
        foreach ($relInf in $infFiles) {
            $fullInf = Join-Path $driverStoreRoot $relInf
            if (Test-Path $fullInf) {
                Write-Host "  Adding INF: $relInf"
                & pnputil.exe /add-driver "$fullInf" /install | Out-Host
            } else {
                Write-Host "  Skipped (not found): $fullInf" -ForegroundColor DarkYellow
            }
        }
    } else {
        Write-Host '  Note: Official HP DriverStore directory not found. Install the HP Full Feature / Basic Driver package first if needed.' -ForegroundColor DarkYellow
    }

    # 4. Restart connected HP ENVY USB composite device so MI_xx interfaces enumerate
    Write-Host '[4/6] Checking connected HP ENVY USB composite device...' -ForegroundColor Yellow
    $usbComposite = Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object {
        $_.InstanceId -match '^USB\\VID_03F0&PID_0853\\' -and $_.Status -eq 'OK'
    }
    if ($usbComposite) {
        foreach ($usbDev in $usbComposite) {
            Write-Host "  Restarting USB composite device: $($usbDev.InstanceId)"
            Disable-PnpDevice -InstanceId $usbDev.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
            Enable-PnpDevice -InstanceId $usbDev.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
        }
        & pnputil.exe /scan-devices | Out-Null
        Start-Sleep -Seconds 3
    } else {
        Write-Host '  Printer is not currently connected via USB (registry settings remain active).'
    }

    # 5. Restart Spooler & Windows Image Acquisition (WIA) and switch printer driver
    Write-Host '[5/6] Restarting Spooler & StiSvc and verifying printer driver...' -ForegroundColor Yellow
    Restart-Service -Name 'Spooler' -Force -ErrorAction SilentlyContinue
    Restart-Service -Name 'StiSvc' -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2

    $printer = Get-Printer -Name $PrinterName -ErrorAction SilentlyContinue
    $hasTargetDriver = $null -ne (Get-PrinterDriver -Name $TargetDriver -ErrorAction SilentlyContinue)

    if ($printer) {
        Write-Host "  Current driver for '$PrinterName': $($printer.DriverName)"
        if ($printer.DriverName -ne $TargetDriver) {
            if ($hasTargetDriver) {
                Set-Printer -Name $PrinterName -DriverName $TargetDriver
                Write-Host "  Switched driver to: $TargetDriver" -ForegroundColor Green
            } else {
                Write-Host "  Warning: Driver '$TargetDriver' is not registered in Windows yet." -ForegroundColor Red
            }
        } else {
            Write-Host "  OK: Already using '$TargetDriver'." -ForegroundColor Green
        }
    } else {
        Write-Host "  Note: Printer queue '$PrinterName' not found yet." -ForegroundColor DarkYellow
    }

    # 6. Register logon protection task (protects USB flags, port monitor, and printer driver)
    if (-not $SkipTask) {
        Write-Host "[6/6] Registering logon protection task '$TaskName'..." -ForegroundColor Yellow
        $flagKeyLiterals = ($usbFlagsKeys | ForEach-Object { "'$($_.Replace("'", "''"))'" }) -join ','
        $escapedPort = $usbPortName.Replace("'", "''")
        $escapedPrinter = $PrinterName.Replace("'", "''")
        $escapedDriver = $TargetDriver.Replace("'", "''")
        $taskCmd = "@($flagKeyLiterals) | ForEach-Object { `$u='HKLM:\SYSTEM\CurrentControlSet\Control\usbflags\' + `$_; if (-not (Test-Path `$u)) { New-Item -Path `$u -Force | Out-Null }; New-ItemProperty -Path `$u -Name 'NewInterfaceUsage' -Value 0 -PropertyType DWord -Force | Out-Null }; `$p='HKLM:\SYSTEM\CurrentControlSet\Control\Print\Monitors\USB Monitor\Ports\$escapedPort'; if (Test-Path `$p) { New-ItemProperty -Path `$p -Name 'UsbPrint Only' -Value 1 -PropertyType DWord -Force | Out-Null }; if ((Get-Printer -Name '$escapedPrinter' -ErrorAction SilentlyContinue).DriverName -eq 'Microsoft IPP Class Driver') { Set-Printer -Name '$escapedPrinter' -DriverName '$escapedDriver' }"

        $taskAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -Command `"$taskCmd`""
        $currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
        $taskTrigger = New-ScheduledTaskTrigger -AtLogOn -User $currentUser
        Register-ScheduledTask -TaskName $TaskName -Action $taskAction -Trigger $taskTrigger -RunLevel Highest -Description 'Ensures HP ENVY 5030 keeps official HP PCL-3 driver and USBPRINT flags instead of Microsoft IPP Class Driver.' -Force | Out-Null
        Write-Host "  OK: Scheduled task '$TaskName' registered (RunLevel: Highest) for '$currentUser'." -ForegroundColor Green
    } else {
        Write-Host '[6/6] Skipped scheduled task registration (-SkipTask).' -ForegroundColor DarkYellow
    }

    Write-Host "`nDone! Transcript saved to: $logPath" -ForegroundColor Cyan
}
finally {
    Stop-Transcript | Out-Null
}

if (-not $NoPause -and [Environment]::UserInteractive) {
    Write-Host ''
    Read-Host 'Press Enter to exit'
}
