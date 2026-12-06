# Verify the known HONOR PC Manager backups and hashes.
# Backups live in <repo>/backups and are ignored by Git.

$repoRoot = Split-Path -Parent $PSScriptRoot
$backupRoot = Join-Path $repoRoot 'backups'

$items = @(
    [pscustomobject]@{
        Version = '20.0.0.50'
        Folder  = Join-Path $backupRoot 'HONOR-PCManager-20.0.0.50_2026-12-06'
        Archive = Join-Path $backupRoot 'HONOR-PCManager-20.0.0.50_2026-12-06.7z'
        Hash    = '0149034D3C5FDDE6ABB76C17AE47DEC9F268410BE01A73B5A33942202917A1F2'
    },
    [pscustomobject]@{
        Version = '20.0.0.60'
        Folder  = Join-Path $backupRoot 'HONOR-PCManager-20.0.0.60_2026-12-06'
        Archive = Join-Path $backupRoot 'HONOR-PCManager-20.0.0.60_2026-12-06.7z'
        Hash    = '595272F5282F3334A6077408A2211181A0DA8805F02068D08942D33E8C0DEDF9'
    }
)

foreach ($item in $items) {
    Write-Host "=== $($item.Version) ==="
    Write-Host "Folder:  $(if (Test-Path $item.Folder) { 'OK' } else { 'MISSING' })  $($item.Folder)"
    if (-not (Test-Path $item.Archive)) {
        Write-Host "Archive: MISSING  $($item.Archive)"
        continue
    }
    $actual = (Get-FileHash -Path $item.Archive -Algorithm SHA256).Hash
    if ($actual -eq $item.Hash) {
        Write-Host "Archive: OK  $($item.Archive)"
    } else {
        Write-Host "Archive: HASH MISMATCH  $($item.Archive)"
        Write-Host "  expected: $($item.Hash)"
        Write-Host "  actual:   $actual"
    }
}
