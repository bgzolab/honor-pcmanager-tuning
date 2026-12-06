# Remove/restore the IFEO entries created by disable-honor-extras.ps1.
# Run as Administrator.

$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as Administrator.'
}

$names = @(
    'HnTrustCircleService.exe',
    'HnExScreen.exe',
    'HnCloudService.exe',
    'MBAMessageCenter.exe',
    'MBAProcessWatcher.exe',
    'MBAAntiVirus.exe'
)

$bases = @(
    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
)

$backupFile = Join-Path $PSScriptRoot 'ifeo-backup.json'
if (Test-Path $backupFile) {
    $records = @(Get-Content $backupFile -Raw | ConvertFrom-Json)
    foreach ($record in $records) {
        $key = Join-Path $record.Base $record.Name
        if ($record.Debugger) {
            New-Item -Path $key -Force | Out-Null
            Set-ItemProperty -Path $key -Name Debugger -Value $record.Debugger
            Write-Host "Restored Debugger: $($record.Name)"
        } else {
            Remove-Item -Path $key -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "Removed IFEO: $($record.Name)"
        }
    }
} else {
    foreach ($base in $bases) {
        foreach ($name in $names) {
            Remove-Item -Path (Join-Path $base $name) -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Host 'No backup file found; removed the known IFEO keys.'
}

Write-Host 'Done. Reboot or restart HONOR PC Manager.'
