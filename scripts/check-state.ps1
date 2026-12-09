# Read-only status check for HONOR PC Manager + Huorong + IFEO.
# Run as Administrator for complete results (optional).

$ErrorActionPreference = 'Continue'

$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
if ($os) {
    $uptime = (Get-Date) - $os.LastBootUpTime
    'Uptime: {0:N1} h (boot {1})' -f $uptime.TotalHours, $os.LastBootUpTime
}

'--- Installed versions ---'
$uninstall = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
Get-ItemProperty $uninstall -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -match '荣耀电脑管家|OSD|火绒|Huorong' } |
    Select-Object DisplayName, DisplayVersion, PSChildName |
    Format-Table -AutoSize

'--- HONOR services ---'
Get-CimInstance Win32_Service -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -ne 'hns' -and $_.Name -match 'Hn|HONOR|MBA|PCManager|Guard|OSD|QAX|Qax' } |
    Select-Object Name, State, StartMode, PathName |
    Format-Table -AutoSize -Wrap

'--- Core HONOR processes ---'
Get-Process HnPerformanceCenter, HnRSMService, HnPerfPowerNexus, osdservice, ControlCenterTrayUI, PCManagerMainService -ErrorAction SilentlyContinue |
    Select-Object Name, Id, @{n='WS_MB';e={[math]::Round($_.WorkingSet64/1MB)}}, @{n='CPU_s';e={[math]::Round($_.CPU,2)}} |
    Format-Table -AutoSize

'--- Blocked HONOR processes (should be empty) ---'
Get-Process HnTrustCircleService, HnExScreen, HnCloudService, MBAAntiVirus, HiViewEngine -ErrorAction SilentlyContinue |
    Select-Object Name, Id |
    Format-Table -AutoSize

'--- Intentionally kept message-center processes ---'
Get-Process MBAMessageCenter, MBAProcessWatcher -ErrorAction SilentlyContinue |
    Select-Object Name, Id, @{n='WS_MB';e={[math]::Round($_.WorkingSet64/1MB)}} |
    Format-Table -AutoSize

'--- IFEO entries ---'
$bases = @(
    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
)
$names = @('HnTrustCircleService.exe','HnExScreen.exe','HnCloudService.exe','MBAAntiVirus.exe','HiViewEngine.exe')
$rows = foreach ($base in $bases) {
    foreach ($name in $names) {
        $key = Join-Path $base $name
        if (Test-Path $key) {
            $debugger = (Get-ItemProperty $key -Name Debugger -ErrorAction SilentlyContinue).Debugger
            [pscustomobject]@{ Name = $name; Debugger = $debugger }
        }
    }
}
$rows | Sort-Object Name | Format-Table -AutoSize

'--- HONOR memory total ---'
$honor = Get-Process -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match 'HONOR|PCManager|MBA|Hn|Guard|OSD|ControlCenter|HiView|MessageCenter|Decision|LinkTurbo' }
$honor | Select-Object Name, @{n='WS_MB';e={[math]::Round($_.WorkingSet64/1MB)}} |
    Sort-Object WS_MB -Descending | Format-Table -AutoSize
'HONOR total: {0:N0} MB' -f (($honor | Measure-Object WorkingSet64 -Sum).Sum / 1MB)

'--- Display devices ---'
Get-PnpDevice -Class Display -ErrorAction SilentlyContinue |
    Select-Object FriendlyName, Status, Problem |
    Format-Table -AutoSize -Wrap

'--- Dokan2 / Huorong driver ---'
Get-CimInstance Win32_SystemDriver -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -eq 'Dokan2' -or $_.PathName -match 'Huorong|Hips|sysdiag' } |
    Select-Object Name, State, StartMode, PathName |
    Format-Table -AutoSize -Wrap

'--- AV registration ---'
Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue |
    Select-Object displayName, productState |
    Format-Table -AutoSize
Get-MpComputerStatus -ErrorAction SilentlyContinue |
    Select-Object AMRunningMode, RealTimeProtectionEnabled |
    Format-List

'--- Recent HONOR crashes ---'
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1002,1026; StartTime=(Get-Date).AddDays(-2)} -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -match 'MBAMessageCenter|HnTrustCircle|HnCloudService|PCManager|Huorong|Hips' } |
    Select-Object TimeCreated, Id, @{n='App';e={ if($_.Message -match '出错应用程序名称：\s*([^，]+)'){$Matches[1]}else{'?'} }} |
    Format-Table -AutoSize -Wrap
