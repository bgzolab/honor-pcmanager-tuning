# Export the full registry to timestamped .reg files.
# Run as Administrator. Destination defaults to the git-ignored backups directory.
# -InstallTask registers a weekly task; -Confirm is required to actually register it.

param(
    [string]$Destination = (Join-Path (Split-Path -Parent $PSScriptRoot) 'backups\registry-full'),
    [int]$Keep = 4,
    [switch]$InstallTask,
    [switch]$Confirm
)

$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as Administrator.'
}

$stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
$root = Join-Path $Destination $stamp
New-Item -ItemType Directory -Path $root -Force | Out-Null

# The export may contain credentials; keep it readable only by this user, admins and SYSTEM.
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
& icacls.exe $root /inheritance:r /grant:r "*${sid}:(OI)(CI)F" '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' 2>&1 | Out-Null

$hives = @('HKLM', 'HKCU', 'HKCR', 'HKU', 'HKCC')
$manifest = @("# Registry export $(Get-Date -Format o)")
foreach ($hive in $hives) {
    $file = Join-Path $root "$hive.reg"
    $output = & reg.exe export $hive $file /y 2>&1
    $code = $LASTEXITCODE
    $size = if (Test-Path $file) { (Get-Item $file).Length } else { 0 }
    if ($size -lt 1024) {
        Write-Warning "[$hive] export failed (exit $code): $($output -join ' ')"
        if (Test-Path $file) { Remove-Item $file -Force }
        continue
    }
    if ($code -ne 0) {
        Write-Warning "[$hive] exported with warnings (exit $code); some protected keys may be missing"
    }
    $hash = (Get-FileHash $file -Algorithm SHA256).Hash
    $manifest += "$hive.reg`t$size bytes`tSHA256 $hash"
    Write-Host "[$hive] exported $size bytes"
}
$manifest | Out-File (Join-Path $root 'manifest.txt') -Encoding UTF8

Get-ChildItem -LiteralPath $Destination -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^\d{4}-\d{2}-\d{2}_\d{6}$' } |
    Sort-Object Name -Descending |
    Select-Object -Skip $Keep |
    ForEach-Object {
        Write-Host "Removing old backup: $($_.Name)"
        Remove-Item $_.FullName -Recurse -Force
    }

if ($InstallTask) {
    $scriptPath = Join-Path $PSScriptRoot 'backup-full-registry.ps1'
    $pwsh = (Get-Command pwsh).Source
    $taskArgs = "-NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`" -Destination `"$Destination`" -Keep $Keep"
    $action = New-ScheduledTaskAction -Execute $pwsh -Argument $taskArgs
    $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At '03:00'
    $taskUser = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $taskPrincipal = New-ScheduledTaskPrincipal -UserId $taskUser -LogonType Interactive -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable
    $task = New-ScheduledTask -Action $action -Trigger $trigger -Principal $taskPrincipal -Settings $settings
    $name = 'HONOR-Tuning-RegistryBackup'
    if (-not $Confirm) {
        Write-Host "Dry run: would register '$name' (weekly Sunday 03:00, highest privileges). Re-run with -Confirm to install."
    } else {
        Register-ScheduledTask -TaskName $name -InputObject $task -Force | Out-Null
        Write-Host "Scheduled task installed: $name"
    }
}

Write-Host "Backup created: $root"
