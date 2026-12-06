# Create a local backup of HONOR PC Manager files, registry, services and config.
# Run as Administrator.
# The default destination is <repo>/backups, which is ignored by Git.
# This script does not stop services; some locked files may be skipped.
# Drivers are only partially copied (INF + readable DriverStore folders).

param(
    [string]$Destination = (Join-Path (Split-Path -Parent $PSScriptRoot) 'backups'),
    [switch]$Archive
)

$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as Administrator.'
}

$uninstall = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$app = Get-ItemProperty $uninstall -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -eq '荣耀电脑管家' } |
    Select-Object -First 1
$version = if ($app) { $app.DisplayVersion } else { 'unknown' }
$date = Get-Date -Format 'yyyy-MM-dd'
$root = Join-Path $Destination "HONOR-PCManager-$version`_$date"
if (Test-Path $root) {
    $root = "HONOR-PCManager-$version`_$date`_$(Get-Date -Format 'HHmmss')"
    $root = Join-Path $Destination $root
}

$files = Join-Path $root 'files'
$registry = Join-Path $root 'registry'
$config = Join-Path $root 'config'
$drivers = Join-Path $root 'drivers'
New-Item -ItemType Directory -Path $root, $files, $registry, $config, $drivers -Force | Out-Null
$summary = Join-Path $config 'robocopy-summary.txt'
"Backup started: $(Get-Date -Format o)" | Out-File $summary -Encoding UTF8

function Copy-Tree {
    param([string]$Source, [string]$Dest, [string]$LogName)
    if (-not (Test-Path $Source)) {
        Add-Content $summary "SKIP (missing): $Source"
        return
    }
    New-Item -ItemType Directory -Path $Dest -Force | Out-Null
    $log = Join-Path $config $LogName
    robocopy $Source $Dest /E /R:1 /W:1 /XJ /NFL /NDL /NJH /NJS /NP /LOG:$log | Out-Null
    Add-Content $summary "$Source -> $Dest : exit $LASTEXITCODE"
}

Copy-Tree 'C:\Program Files\HONOR' (Join-Path $files 'Program Files\HONOR') 'robocopy-honor.log'
Copy-Tree 'C:\Program Files (x86)\qianxin\ifl' (Join-Path $files 'Program Files (x86)\qianxin\ifl') 'robocopy-qax-ifl.log'
Copy-Tree 'C:\ProgramData\HONOR' (Join-Path $files 'ProgramData\HONOR') 'robocopy-programdata-honor.log'
Copy-Tree 'C:\ProgramData\QI-ANXIN Tianqing' (Join-Path $files 'ProgramData\QI-ANXIN Tianqing') 'robocopy-programdata-qax.log'
Copy-Tree (Join-Path $env:APPDATA 'PCManager') (Join-Path $files 'UserAppData\Roaming\PCManager') 'robocopy-appdata-pcmanager.log'

$regExports = @(
    @('HKLM\SOFTWARE\HONOR', 'HKLM-SOFTWARE-HONOR.reg'),
    @('HKLM\SOFTWARE\WOW6432Node\HONOR', 'HKLM-SOFTWARE-WOW6432Node-HONOR.reg'),
    @('HKCU\SOFTWARE\HONOR', 'HKCU-SOFTWARE-HONOR.reg'),
    @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM-Run.reg'),
    @('HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKCU-Run.reg')
)
foreach ($entry in $regExports) {
    reg.exe export $entry[0] (Join-Path $registry $entry[1]) /y 2>&1 | Out-Null
}

$apps = Get-ItemProperty $uninstall -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -match '荣耀|HONOR|OSD|奇安信|QiAnXin|PCManager' }
$apps | Select-Object DisplayName, DisplayVersion, Publisher, InstallDate, PSPath, InstallLocation, UninstallString |
    Export-Csv (Join-Path $config 'installed-apps.csv') -NoTypeInformation -Encoding UTF8
foreach ($item in $apps) {
    $key = $item.PSPath -replace '^Microsoft.PowerShell.Core\\Registry::', ''
    $safe = $item.DisplayName -replace '[^\w\u4e00-\u9fa5.-]+', '_'
    reg.exe export $key (Join-Path $registry "Uninstall-$safe.reg") /y 2>&1 | Out-Null
}

$services = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object {
    $_.Name -ne 'hns' -and (
        $_.Name -match 'OSD|Hn|HONOR|MBA|PCManager|QAX|Qax|Dokan|Guard' -or
        $_.DisplayName -match 'HONOR|荣耀|QiAnXin|奇安信'
    )
}
$services | Select-Object Name, DisplayName, State, StartMode, PathName, StartName |
    Export-Csv (Join-Path $config 'services.csv') -NoTypeInformation -Encoding UTF8

$drvList = Get-CimInstance Win32_SystemDriver -ErrorAction SilentlyContinue | Where-Object {
    $_.Name -match 'Hn|HONOR|Dokan|QAX|Qax|OSD|Oray|Guard|LCD'
}
$drvList | Select-Object Name, DisplayName, State, StartMode, PathName |
    Export-Csv (Join-Path $config 'drivers.csv') -NoTypeInformation -Encoding UTF8

$scOut = Join-Path $config 'sc-qc.txt'
"SC QC EXPORT $(Get-Date -Format o)" | Out-File $scOut -Encoding UTF8
$allServices = @($services.Name) + @($drvList.Name) | Sort-Object -Unique
foreach ($name in $allServices) {
    "`n=== $name ===" | Out-File $scOut -Append -Encoding UTF8
    sc.exe qc $name 2>&1 | Out-File $scOut -Append -Encoding UTF8
    reg.exe export "HKLM\SYSTEM\CurrentControlSet\Services\$name" (Join-Path $registry "Service-$name.reg") /y 2>&1 | Out-Null
}

Get-Process -ErrorAction SilentlyContinue | Where-Object {
    $_.Name -match 'HONOR|PCManager|MBA|Hn|Qax|QAX|OSD|Oray|Guard|LCD'
} | Select-Object Name, Id, Path, StartTime, CPU, WorkingSet64 |
    Export-Csv (Join-Path $config 'processes.csv') -NoTypeInformation -Encoding UTF8

Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
    $_.Name -match 'HONOR|PCManager|MBA|Hn|Qax|QAX|OSD|Oray|Guard|LCD'
} | Select-Object Name, ProcessId, ExecutablePath, CommandLine |
    Export-Csv (Join-Path $config 'process-commandlines.csv') -NoTypeInformation -Encoding UTF8

Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
    $_.TaskPath -match 'HONOR|PCManager|Hn|QAX|Qax|Guard' -or
    $_.TaskName -match 'HONOR|PCManager|Hn|QAX|Qax|OSD|Guard'
} | Select-Object TaskName, TaskPath, State |
    Export-Csv (Join-Path $config 'scheduled-tasks.csv') -NoTypeInformation -Encoding UTF8

Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue | Where-Object {
    $_.Name -match 'HONOR|PCManager|MBA|Hn|QAX|Qax|OSD|Guard'
} | Select-Object Name, Location, Command |
    Export-Csv (Join-Path $config 'startup.csv') -NoTypeInformation -Encoding UTF8

powercfg /getactivescheme | Out-File (Join-Path $config 'power.txt') -Encoding UTF8
powercfg /a | Out-File (Join-Path $config 'power.txt') -Append -Encoding UTF8
pnputil.exe /enum-drivers 2>&1 | Out-File (Join-Path $config 'pnputil-enum-drivers.txt') -Encoding UTF8

$infMatches = Get-ChildItem 'C:\Windows\INF' -Filter 'oem*.inf' -File -ErrorAction SilentlyContinue | Where-Object {
    Select-String -Path $_.FullName -Pattern 'HONOR|Honor|QiAnXin|QAX|Oray' -Quiet -ErrorAction SilentlyContinue
}
foreach ($inf in $infMatches) {
    Copy-Item $inf.FullName (Join-Path $drivers $inf.Name) -Force -ErrorAction SilentlyContinue
}
Get-ChildItem 'C:\Windows\System32\DriverStore\FileRepository' -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match 'honor|virtualdisplay|oray|qax|qianxin' } |
    ForEach-Object { Copy-Item $_.FullName (Join-Path $drivers $_.Name) -Recurse -Force -ErrorAction SilentlyContinue }

Get-ChildItem $root -Recurse -File -ErrorAction SilentlyContinue |
    Select-Object FullName, Length, LastWriteTime |
    Export-Csv (Join-Path $config 'manifest.csv') -NoTypeInformation -Encoding UTF8

$readme = @"
# HONOR PC Manager backup

Created: $(Get-Date -Format o)
Version: $version
Source: C:\Program Files\HONOR, QAX, ProgramData, AppData

This is a local backup, not a portable application.
See the repository docs/restore.md for restore steps.
Drivers are only partially copied; a locked QAX database may be skipped.
"@
$readme | Out-File (Join-Path $root 'README.md') -Encoding UTF8

if ($Archive) {
    $sevenZip = Get-Command 7z -ErrorAction SilentlyContinue
    if ($sevenZip) {
        & $sevenZip.Source a -t7z -mx=5 "$root.7z" $root | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $hash = Get-FileHash "$root.7z" -Algorithm SHA256
            "$($hash.Hash)  $([IO.Path]::GetFileName("$root.7z"))" | Out-File "$root.7z.sha256.txt" -Encoding UTF8
            Write-Host "Archive created: $root.7z"
        } else {
            Write-Warning "7z failed; folder backup remains at $root"
        }
    } else {
        Write-Warning '7z not found; folder backup remains at $root'
    }
}

Write-Host "Backup created: $root"
Write-Host 'Verify with scripts/check-backup.ps1; restore with scripts/restore-from-backup.ps1.'
