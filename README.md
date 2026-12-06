# HONOR PC Manager tuning and Huorong migration

Record of tuning a HONOR MagicBook Pro 14 (ZQC-P) running Windows 11 26H2, replacing the bundled QiAnXin engine with Huorong, and disabling optional HONOR PC Manager background components with reversible IFEO entries.

This is a personal maintenance record, not official HONOR or Microsoft support. Read `docs/known-issues.md` before repeating anything.

## Machine

- Model: HONOR MagicBook Pro 14 (ZQC-P)
- CPU: Intel Core Ultra 5 338H
- RAM: 32GB LPDDR5X (soldered)
- GPU: Intel Arc B370
- OS: Windows 11 Pro 26H2, build 26300.10075
- Storage: WD Blue SN580 2TB (C:), KIOXIA 1TB (D:)

## Current state

- HONOR PC Manager: **20.0.0.60**
- Huorong: **6.0.13.4** (registered in Windows Security Center)
- Windows Defender: **Passive Mode** (real-time protection off; expected while Huorong is active)
- HONOR optional processes blocked via IFEO:
  - `HnTrustCircleService.exe`
  - `HnExScreen.exe`
  - `HnCloudService.exe`
  - `MBAMessageCenter.exe`
  - `MBAProcessWatcher.exe`
  - `MBAAntiVirus.exe`
- HONOR core processes kept:
  - `PCManagerMainService.exe` / `MBAMainService`
  - `HnPerformanceCenter.exe`
  - `HnRSMService.exe`
  - `HnPerfPowerNexus.exe`
  - `osdservice.exe`
  - `ControlCenterTrayUI.exe`
- HONOR memory after tuning: about **265MB** (was about **629MB**)
- `Dokan2` still runs, so Mountain Duck is not affected.
- Virtual display devices `OrayIddDriver` and `Honor Virtual Display` remain disabled.
- `HnUpdateService`: **Manual** (currently running; will not auto-start next boot).
- `QAXDefender.SDK`: **Disabled** (Stopped); `qspublic` is about 0.4MB.

## What was done

1. Diagnosed Modern Standby (S0ix) hangs, WUDFHost crashes and the QAX/virtual-display stack.
2. Backed up PC Manager 20.0.0.50 and 20.0.0.60 (files, registry, services, drivers, config).
3. Upgraded PC Manager to 20.0.0.60.
4. Disabled the two virtual display devices.
5. Uninstalled the bundled QiAnXin engine through the `qspublic` uninstaller and installed Huorong.
6. Blocked the optional HONOR background processes with IFEO while keeping the hardware/performance core.
7. Verified after reboot that the IFEO entries persist and the core services still run.
8. Set `HnUpdateService` to Manual and disabled `QAXDefender.SDK`.

## Repository layout

```
README.md
docs/
  analysis.md          # full diagnosis and actions (Chinese)
  components.md        # component map: keep / disable / restore (Chinese)
  huorong.md           # QAX removal, Huorong install, Defender passive (Chinese)
  backup.md            # backup locations, hashes, gaps (Chinese)
  restore.md           # rollback and restore procedures (Chinese)
  known-issues.md      # remaining risks and caveats (Chinese)
scripts/
  check-state.ps1
  disable-honor-extras.ps1
  restore-honor-extras.ps1
  set-update-manual.ps1
  cleanup-qax.ps1
  check-backup.ps1
  restore-from-backup.ps1
  ifeo-backup.json    # pre-change IFEO state for this machine
```

## Quick start

Read state first:

```powershell
pwsh -NoProfile -File .\scripts\check-state.ps1
```

Apply the optional-process block (already applied on this machine):

```powershell
pwsh -NoProfile -File .\scripts\disable-honor-extras.ps1
```

Undo it:

```powershell
pwsh -NoProfile -File .\scripts\restore-honor-extras.ps1
```

Set the HONOR update service to manual:

```powershell
pwsh -NoProfile -File .\scripts\set-update-manual.ps1
```

Verify the known backups:

```powershell
pwsh -NoProfile -File .\scripts\check-backup.ps1
```

## Backups

The backup files live in `backups/` inside this working tree. `backups/` is ignored by Git to avoid committing multi-GB binaries; the files are local to this checkout, not part of the Git history.

| Version | Folder | Archive | SHA-256 |
|---|---|---|---|
| 20.0.0.50 | `backups/HONOR-PCManager-20.0.0.50_2026-12-06` | `backups/HONOR-PCManager-20.0.0.50_2026-12-06.7z` | `0149034D3C5FDDE6ABB76C17AE47DEC9F268410BE01A73B5A33942202917A1F2` |
| 20.0.0.60 | `backups/HONOR-PCManager-20.0.0.60_2026-12-06` | `backups/HONOR-PCManager-20.0.0.60_2026-12-06.7z` | `595272F5282F3334A6077408A2211181A0DA8805F02068D08942D33E8C0DEDF9` |

See `docs/backup.md` for contents, limitations and the two QAX LevelDB files that were locked during backup.

## IFEO backup file

`scripts/ifeo-backup.json` describes the **pre-change** state on this machine (no original Debugger values). `disable-honor-extras.ps1` does not overwrite an existing backup file. If you use this repository on a different machine, delete `scripts/ifeo-backup.json` first so the script captures that machine's original values.

## Warnings

- IFEO is an unsupported configuration mechanism, not an official HONOR toggle. A PC Manager update may report missing components or change executable names; re-check after upgrades.
- Do not block `PCManagerMainService.exe`, `HnPerformanceCenter.exe`, `HnRSMService.exe`, `HnPerfPowerNexus.exe`, `osdservice.exe` or `ControlCenterTrayUI.exe`.
- Do not uninstall the HONOR TrustCircle component just to remove the tray/processes; `Dokan2` may be used by Mountain Duck.
- Do not disable Huorong real-time protection while Windows Defender is Passive.
- The Sleep/S0ix risk is separate from this tuning. See `docs/known-issues.md`.
- The backups may contain device IDs and logs. Do not publish them.
