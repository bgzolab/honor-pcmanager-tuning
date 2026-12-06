# Verify a local HONOR PC Manager backup folder.
# Usage:
#   .\check-backup.ps1
#   .\check-backup.ps1 -BackupRoot .\backups\HONOR-PCManager-<version>_<date>
# No hard-coded hashes: verification is based on the backup structure and
# the local .sha256.txt file if one exists.

param(
    [string]$BackupRoot
)

$ErrorActionPreference = 'Continue'
$repoRoot = Split-Path -Parent $PSScriptRoot

if (-not $BackupRoot) {
    $BackupRoot = Join-Path $repoRoot 'backups'
}

if (-not (Test-Path $BackupRoot)) {
    Write-Host "No backup directory found: $BackupRoot"
    Write-Host 'Create one with scripts/backup-honor-pcmanager.ps1.'
    exit 0
}

if (Test-Path (Join-Path $BackupRoot 'files\Program Files\HONOR')) {
    $backups = @(Get-Item -LiteralPath $BackupRoot)
} else {
    $backups = @(Get-ChildItem -LiteralPath $BackupRoot -Directory -Filter 'HONOR-PCManager-*' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending)
}

if ($backups.Count -eq 0) {
    Write-Host "No HONOR-PCManager-* backup folders found under $BackupRoot."
    Write-Host 'Create one with scripts/backup-honor-pcmanager.ps1.'
    exit 0
}

foreach ($backup in $backups) {
    Write-Host "=== $($backup.Name) ==="
    $required = @(
        'files\Program Files\HONOR',
        'registry',
        'config'
    )
    $ok = $true
    foreach ($relative in $required) {
        $path = Join-Path $backup.FullName $relative
        if (Test-Path $path) {
            Write-Host "  OK: $relative"
        } else {
            Write-Host "  MISSING: $relative"
            $ok = $false
        }
    }

    $manifest = Join-Path $backup.FullName 'config\manifest.csv'
    if (Test-Path $manifest) {
        $count = (Get-ChildItem $backup.FullName -Recurse -File -Force -ErrorAction SilentlyContinue).Count
        Write-Host "  Files: $count"
    } else {
        Write-Host '  WARN: config\manifest.csv not found'
    }

    $archive = "$($backup.FullName).7z"
    if (Test-Path $archive) {
        $actual = (Get-FileHash $archive -Algorithm SHA256).Hash
        $hashFile = "$archive.sha256.txt"
        if (Test-Path $hashFile) {
            $expected = (Get-Content $hashFile -First 1).Split(' ')[0]
            if ($actual -eq $expected) {
                Write-Host "  Archive: OK ($([IO.Path]::GetFileName($archive)))"
            } else {
                Write-Host "  Archive: HASH MISMATCH ($([IO.Path]::GetFileName($archive)))"
                $ok = $false
            }
        } else {
            Write-Host "  Archive: present, SHA-256 $actual"
        }
    } else {
        Write-Host '  Archive: not present (folder backup only)'
    }

    if (-not $ok) {
        Write-Host '  RESULT: incomplete'
    } else {
        Write-Host '  RESULT: OK'
    }
}
