# Restore HONOR PC Manager files and registry from a backup folder.
# Run as Administrator.
# This does NOT restore driver packages or a system restore point.
# Use only after reading docs/restore.md.

param(
    [Parameter(Mandatory = $true)]
    [string]$BackupRoot,
    [switch]$Confirm
)

$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as Administrator.'
}

$backupFiles = Join-Path $BackupRoot 'files'
$backupRegistry = Join-Path $BackupRoot 'registry'
if (-not (Test-Path (Join-Path $backupFiles 'Program Files\HONOR'))) {
    throw "Backup does not look valid: missing $backupFiles\Program Files\HONOR"
}
if (-not (Test-Path $backupRegistry)) {
    throw "Backup does not look valid: missing $backupRegistry"
}

$mappings = @(
    @{ Source = 'Program Files\HONOR';                Dest = 'C:\Program Files\HONOR' },
    @{ Source = 'Program Files (x86)\qianxin\ifl';     Dest = 'C:\Program Files (x86)\qianxin\ifl' },
    @{ Source = 'ProgramData\HONOR';                   Dest = 'C:\ProgramData\HONOR' },
    @{ Source = 'ProgramData\QI-ANXIN Tianqing';       Dest = 'C:\ProgramData\QI-ANXIN Tianqing' },
    @{ Source = 'UserAppData\Roaming\PCManager';       Dest = (Join-Path $env:APPDATA 'PCManager') }
)

if (-not $Confirm) {
    Write-Host "Would restore from: $BackupRoot"
    Write-Host 'It will stop HONOR/QAX services, copy files, import registry and start MBAMainService.'
    Write-Host 'Drivers are NOT restored. Re-run with -Confirm to execute.'
    exit 0
}

$services = @('MBAMainService', 'HnUpdateService', 'GuardService', 'QAXDefender.SDK', 'QaxEngManager')
foreach ($name in $services) {
    if (Get-Service -Name $name -ErrorAction SilentlyContinue) {
        Stop-Service -Name $name -Force -ErrorAction SilentlyContinue
    }
}

foreach ($mapping in $mappings) {
    $source = Join-Path $backupFiles $mapping.Source
    if (-not (Test-Path $source)) {
        Write-Host "SKIP (missing in backup): $source"
        continue
    }
    $destination = $mapping.Dest
    Write-Host "Copying $source -> $destination"
    robocopy $source $destination /E /R:1 /W:1 /XJ /NFL /NDL /NP | Out-Null
    if ($LASTEXITCODE -ge 8) {
        Write-Host "WARNING: robocopy exit code $LASTEXITCODE for $source"
    }
}

Get-ChildItem -Path $backupRegistry -Filter '*.reg' -ErrorAction SilentlyContinue | ForEach-Object {
    Write-Host "Importing registry: $($_.Name)"
    reg.exe import $_.FullName | Out-Null
}

if (Get-Service -Name MBAMainService -ErrorAction SilentlyContinue) {
    Start-Service -Name MBAMainService -ErrorAction SilentlyContinue
}

Write-Host 'Restore complete. Reboot required.'
Write-Host 'Drivers and the QAX engine may need the old installer or PC Manager repair.'
