# Block optional HONOR PC Manager background processes with IFEO.
# Run as Administrator. Reversible with restore-honor-extras.ps1.
# The core service (PCManagerMainService / MBAMainService) is not touched.
# MBAMessageCenter.exe and MBAProcessWatcher.exe are intentionally kept:
# blocking them breaks the power mode selector in PC Manager.

$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as Administrator.'
}

$names = @(
    'HnTrustCircleService.exe',
    'HnExScreen.exe',
    'HnCloudService.exe',
    'MBAAntiVirus.exe',
    'HiViewEngine.exe'
)

$bases = @(
    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
)

$stub = Join-Path $env:WINDIR 'System32\systray.exe'
if (-not (Test-Path $stub)) {
    $stub = (Join-Path $env:WINDIR 'System32\cmd.exe') + ' /c exit'
}

$backupFile = Join-Path $PSScriptRoot 'ifeo-backup.json'
if (-not (Test-Path $backupFile)) {
    $records = foreach ($base in $bases) {
        foreach ($name in $names) {
            $key = Join-Path $base $name
            $existing = $null
            if (Test-Path $key) {
                $existing = (Get-ItemProperty -Path $key -Name Debugger -ErrorAction SilentlyContinue).Debugger
            }
            [pscustomobject]@{ Base = $base; Name = $name; Debugger = $existing }
        }
    }
    $records | ConvertTo-Json -Depth 3 | Set-Content -Path $backupFile -Encoding UTF8
    Write-Host "Saved pre-change IFEO state: $backupFile"
} else {
    Write-Host "Using existing IFEO backup: $backupFile"
    Write-Host 'Delete that file first if you want to capture this machine''s original state.'
}

foreach ($base in $bases) {
    foreach ($name in $names) {
        $key = Join-Path $base $name
        New-Item -Path $key -Force | Out-Null
        Set-ItemProperty -Path $key -Name Debugger -Value $stub
    }
}

foreach ($name in $names) {
    $processName = $name -replace '\.exe$', ''
    Stop-Process -Name $processName -Force -ErrorAction SilentlyContinue
}

Write-Host 'IFEO entries applied. Reboot recommended.'
Write-Host 'Undo with restore-honor-extras.ps1.'
