# Set the HONOR update service to Manual.
# Run as Administrator.

$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as Administrator.'
}

$service = Get-Service -Name HnUpdateService -ErrorAction SilentlyContinue
if (-not $service) {
    throw 'HnUpdateService was not found.'
}

Set-Service -Name HnUpdateService -StartupType Manual
Get-Service -Name HnUpdateService | Select-Object Name, Status, StartType | Format-List
Write-Host 'HnUpdateService is now Manual. Check for BIOS/driver updates from PC Manager manually.'
