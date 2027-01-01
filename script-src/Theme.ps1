param([string]$OutFile = "$env:TEMP\AutoSoft-theme.log", [int]$WaitSec = 40)
$ErrorActionPreference = 'SilentlyContinue'

function Log($t) { ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $t) | Add-Content -LiteralPath $OutFile -Encoding ASCII }
function Put($path, $name, $value, $type) {
    if (-not (Test-Path -LiteralPath $path)) { New-Item -Path $path -Force | Out-Null }
    $cur = (Get-ItemProperty -LiteralPath $path).$name
    if ($null -eq $cur) { New-ItemProperty -LiteralPath $path -Name $name -Value $value -PropertyType $type -Force | Out-Null }
    else { Set-ItemProperty -LiteralPath $path -Name $name -Value $value }
    ('{0} = {1}' -f $name, $value)
}

$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$themes = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes'
$desktop = 'HKCU:\Control Panel\Desktop'
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$spot = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Desktop\WindowsSpotlight'
$polHKLM = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'
$polHKCU = 'HKCU:\Software\Policies\Microsoft\Windows\CloudContent'

Log '===== AutoSoft-theme bat dau ====='

$r = @()
$r += Put $polHKLM 'DisableWindowsSpotlightFeatures' 1 'DWord'
$r += Put $polHKLM 'DisableCloudOptimizedContent' 1 'DWord'
$r += Put $polHKCU 'DisableWindowsSpotlightFeatures' 1 'DWord'
$r += Put $polHKCU 'DisableCloudOptimizedContent' 1 'DWord'
Log ("policy: " + ($r -join '; '))

$r = @()
$r += Put $personalize 'AppsUseLightTheme' 1 'DWord'
$r += Put $personalize 'SystemUsesLightTheme' 1 'DWord'
$r += Put $personalize 'EnableTransparency' 0 'DWord'
Log ("theme: " + ($r -join '; '))

$names = 'SubscribedContent-338389Enabled', 'ContentDeliveryAllowed', 'SoftLandingEnabled', 'SystemPaneSuggestionsEnabled', 'PreInstalledAppsEnabled', 'OemPreInstalledAppsEnabled', 'SilentInstalledAppsEnabled', 'RotatingLockScreenEnabled', 'RotatingLockScreenOverlayEnabled', 'FeaturedSoftwareOobeEnabled'
$r = @()
foreach ($n in $names) { $r += (Put $cdm $n 0 'DWord') }
Log ("contentdelivery: " + ($r -join '; '))

if (Test-Path -LiteralPath $spot) {
    $ip = Get-ItemProperty -LiteralPath $spot
    $r = @()
    foreach ($p in $ip.PSObject.Properties) {
        if ($p.Name -like 'PS*') { continue }
        if ($p.Value -is [int] -and $p.Value -ne 0) { Set-ItemProperty -LiteralPath $spot -Name $p.Name -Value 0; $r += $p.Name }
    }
    Put $spot 'EnabledState' 0 'DWord' | Out-Null
    Log ("spotlight key: da tat " + ($r -join ','))
} else {
    Log 'spotlight key: khong ton tai'
}

$aero = Join-Path $env:Windir 'Resources\Themes\aero.theme'
$wall = $null
if (Test-Path -LiteralPath $aero) {
    $in = $false
    foreach ($line in Get-Content -LiteralPath $aero) {
        if ($line -match '^\s*\[') { $in = ($line -match 'Wallpaper'); continue }
        if ($in -and $line -match '^\s*Wallpaper\s*=') { $wall = ($line -split '=', 2)[1].Trim(); break }
    }
}
if ($wall) { $wall = [Environment]::ExpandEnvironmentVariables($wall) }
if (-not $wall -or -not (Test-Path -LiteralPath $wall)) {
    $wall = $null
    foreach ($c in (Join-Path $env:Windir 'Web\Wallpaper\Windows\img19.jpg'), (Join-Path $env:Windir 'Web\Wallpaper\Windows\img0.jpg'), (Join-Path $env:Windir 'Web\4K\Wallpaper\Windows\img_019.jpg')) {
        if (Test-Path -LiteralPath $c) { $wall = $c; break }
    }
}
if ($wall) {
    Put $desktop 'Wallpaper' $wall 'String' | Out-Null
    Put $desktop 'WallpaperStyle' 10 'DWord' | Out-Null
    Put $desktop 'TileWallpaper' 0 'DWord' | Out-Null
    Log ("wallpaper: $wall")
} else {
    Log 'wallpaper: khong tim thay anh mac dinh trong Windows'
}

$ts = @(Get-ScheduledTask -TaskPath '\Microsoft\Windows\WindowsSpotlight\' -ErrorAction SilentlyContinue)
$off = @()
foreach ($t in $ts) {
    if ($t.State -ne 'Disabled') { Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath | Out-Null; $off += $t.TaskName }
}
Log ("tasks: " + $ts.Count + ' task, da tat ' + ($off -join ','))

if (Test-Path -LiteralPath $aero) { Put $themes 'CurrentTheme' $aero 'String' | Out-Null }
if (Test-Path -LiteralPath $aero) {
    Start-Process -FilePath $aero -WindowStyle Hidden | Out-Null
    $deadline = (Get-Date).AddSeconds(8)
    while ((Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 300 }
    Log 'da chay aero.theme de ap dong'
    Get-Process -Name SystemSettings -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force }
} else {
    Log 'bo qua aero.theme: khong co file'
}
if ($wall) { Put $desktop 'Wallpaper' $wall 'String' | Out-Null }
if ($wall) {
    try {
        if (-not ('AutoSoftWin32' -as [type])) {
            Add-Type -TypeDefinition 'using System.Runtime.InteropServices; public static class AutoSoftWin32 { [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern int SystemParametersInfo(int action, int param, string v, int flags); }'
        }
        [AutoSoftWin32]::SystemParametersInfo(20, 0, $wall, 3) | Out-Null
        Log 'da ap anh nen truc tiep'
    } catch { Log 'ap anh nen truc tiep that bai' }
}
Put $personalize 'EnableTransparency' 0 'DWord' | Out-Null
Start-Process -FilePath "$env:Windir\System32\rundll32.exe" -ArgumentList 'user32.dll,UpdatePerUserSystemParameters', '1, True' -WindowStyle Hidden | Out-Null

$now = (Get-ItemProperty -LiteralPath $desktop).Wallpaper
Log ("ket qua: Wallpaper = $now")
if ($now -like '*DesktopSpotlight*') { Log 'canh-bao: van con chi den DesktopSpotlight' }
Log '===== AutoSoft-theme ket thuc ====='
exit 0
