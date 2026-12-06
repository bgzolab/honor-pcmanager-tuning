# Clean up the leftover QiAnXin shell after switching to Huorong.
# Run as Administrator.
# Default: disable + stop the QAXDefender.SDK service.
# -DeleteService: also remove the service registration.
# -DeleteFiles: also remove qspublic and known QAX data folders.
# Keep the 20.0.0.60 backup before using -DeleteFiles.

param(
    [switch]$DeleteService,
    [switch]$DeleteFiles
)

$ErrorActionPreference = 'Continue'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as Administrator.'
}

$serviceName = 'QAXDefender.SDK'
if (Get-Service -Name $serviceName -ErrorAction SilentlyContinue) {
    sc.exe config $serviceName start= disabled | Out-Null
    sc.exe stop $serviceName | Out-Null
    Write-Host "Disabled and stopped $serviceName."

    if ($DeleteService) {
        sc.exe delete $serviceName | Out-Null
        Write-Host "Deleted service $serviceName."
    }
} else {
    Write-Host "$serviceName was not found."
}

if ($DeleteFiles) {
    $targets = @(
        'C:\Program Files\HONOR\PCManager\qspublic',
        'C:\ProgramData\QI-ANXIN Tianqing'
    )
    foreach ($target in $targets) {
        if (Test-Path $target) {
            Remove-Item -Path $target -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "Removed $target"
        }
    }

    $qianxin = 'C:\Program Files (x86)\qianxin'
    if (Test-Path $qianxin) {
        $children = Get-ChildItem $qianxin -Force -ErrorAction SilentlyContinue
        if (-not $children) {
            Remove-Item -Path $qianxin -Force -ErrorAction SilentlyContinue
            Write-Host "Removed empty $qianxin"
        } else {
            Write-Host "$qianxin is not empty; left in place."
        }
    }
}

Write-Host 'Done. Huorong remains the active antivirus.'
