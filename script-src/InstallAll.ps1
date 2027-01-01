param(
    [string]$AppDir = 'C:\Windows\Soft\App',
    [string]$ScriptDir = $PSScriptRoot,
    [string]$ToolsDir = 'C:\Windows\Soft\Tools',
    [string]$StatusFile = '',
    [int]$Office = 1,
    [int]$MaxSec = 1800
)

$ErrorActionPreference = 'SilentlyContinue'
if (-not $StatusFile) { $StatusFile = Join-Path $ScriptDir 'install.status' }

$started = @{}
$startAt = @{}
$released = @{}
$stepMaxSec = @{ foxit = 600 }
$msiHold = @{}
$retryWait = @{}
$finished = @{}
$foxitRetry = $false
$zaloRetry = $false
$sw = [System.Diagnostics.Stopwatch]::StartNew()

function Write-Status([string]$text) {
    Set-Content -LiteralPath $StatusFile -Value $text -Encoding ASCII
}

function Complete-Step([string]$name, [string]$body) {
    $script:finished[$name] = $body
    Set-Content -LiteralPath (Join-Path $ScriptDir ($name + '.done')) -Value $body -Encoding ASCII
}

function Resolve-Exe([string]$exe) {
    if (Test-Path -LiteralPath $exe) { return $exe }
    $c = @(Get-Command $exe -CommandType Application -ErrorAction SilentlyContinue)
    if ($c.Count -gt 0) { return [string]$c[0].Source }
    return ''
}

function Test-MsiBusy {
    $q = @(Get-CimInstance Win32_Process -Filter "name='msiexec.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -notmatch '(?i)(^|\s)/v(\s|$)' })
    return ($q.Count -gt 0)
}

function Test-FoxitInstalled {
    $x = @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object DisplayName -match 'Foxit').Count
    return ($x -gt 0)
}

function Wait-ZaloApp([int]$sec) {
    $seen = 0
    while (-not (Test-Path -LiteralPath $zaloApp)) {
        if ($seen -ge $sec) { return $false }
        Start-Sleep -Seconds 5
        $seen += 5
    }
    return $true
}

function Stop-ZaloRunning {
    foreach ($q in @(Get-CimInstance Win32_Process -Filter "name='Zalo.exe'" -ErrorAction SilentlyContinue)) {
        Stop-Process -Id $q.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Seconds 2
}

$ps = 'powershell.exe'
$cm = 'cmd.exe'
$foxitExe = Join-Path $AppDir 'FoxitReader.exe'
$zaloExe = Join-Path $AppDir 'Zalo.exe'
$zaloApp = Join-Path $env:LOCALAPPDATA 'Programs\Zalo\Zalo.exe'
$osv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$trayOs = ([int]$osv.CurrentBuildNumber) -ge 22000

$steps = @(
    [pscustomobject]@{ Name='w32time'; Exe=$ps; Args=@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $ScriptDir 'SetTime.ps1')); Need=@() }
    [pscustomobject]@{ Name='bitlocker'; Exe=$ps; Args=@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $ScriptDir 'BitLockerOff.ps1')); Need=@() }
    [pscustomobject]@{ Name='bloat'; Exe=$ps; Args=@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $ScriptDir 'RemoveBloatware.ps1')); Need=@('fontfull') }
    [pscustomobject]@{ Name='unikey'; Exe=$ps; Args=@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $ScriptDir 'UniKey.ps1'), $AppDir); Need=@() }
    [pscustomobject]@{ Name='wps'; Exe=(Join-Path $ToolsDir 'WPSOffice.exe'); Args=@('/s', '/silent', '/no-desktop-shortcut', '/no-screensaver', '/no-default', '/hide-startup-page', '/norestart'); Need=@(); Skip=($Office -ne 1) }
    [pscustomobject]@{ Name='zalo'; Exe=(Join-Path $AppDir 'Zalo.exe'); Args=@('/ForceInstall', '/VERYSILENT', 'DESKTOP_SHORTCUT="1"', 'MAKEDEFAULT="1"', 'VIEWINBROWSER="0"', 'LAUNCHCHECKDEFAULT="0"', 'AUTO_UPDATE="2"', '/passive', '/norestart', '/S'); Need=@() }
    [pscustomobject]@{ Name='chrome'; Exe=(Join-Path $AppDir 'Chrome.exe'); Args=@('/silent', '/install'); Need=@() }
    [pscustomobject]@{ Name='ultraviewer'; Exe=(Join-Path $AppDir 'UltraViewer.exe'); Args=@('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-'); Need=@() }
    [pscustomobject]@{ Name='codec'; Exe=(Join-Path $AppDir 'Codec.exe'); Args=@('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-'); Need=@() }
    [pscustomobject]@{ Name='winrar'; Exe=(Join-Path $AppDir 'WinRAR.exe'); Args=@('/S'); Need=@() }
    [pscustomobject]@{ Name='foxit'; Exe=$foxitExe; Args=@('/quiet', "/log `"$env:TEMP\foxit1.log`""); Need=@() }
    [pscustomobject]@{ Name='fontfull'; Exe='msiexec.exe'; Args=@("/i `"$AppDir\Fontfull.msi`"", '/quiet', '/norestart', "/log `"$env:TEMP\fontfull.log`""); Need=@('foxit') }
    [pscustomobject]@{ Name='netfx'; Exe=$ps; Args=@('-NoProfile', '-ExecutionPolicy', 'Bypass', '/NonInteractive', '-File', (Join-Path $ScriptDir 'NetFx3.ps1'), (Join-Path $ToolsDir 'NetFx3')); Need=@('bloat') }
    [pscustomobject]@{ Name='rar'; Exe=$ps; Args=@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $ScriptDir 'RarExt.ps1')); Need=@('winrar') }
    [pscustomobject]@{ Name='findedge'; Exe=$cm; Args=@('/c', "`"$ScriptDir\findedge.bat`""); Need=@() }
    [pscustomobject]@{ Name='findzalo'; Exe=$cm; Args=@('/c', "`"$ScriptDir\findzalo.bat`""); Need=@('zalo') }
    [pscustomobject]@{ Name='findchrome'; Exe=$cm; Args=@('/c', "`"$ScriptDir\findchrome.bat`""); Need=@('chrome') }
    [pscustomobject]@{ Name='tray'; Exe=$ps; Args=@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $ScriptDir 'TrayIcon.ps1')); Need=@('unikey'); NeedFile=(Join-Path $ScriptDir 'TrayIcon.ps1'); Skip=(-not $trayOs) }
)

foreach ($s in $steps) {
    if ($s.Skip) { Complete-Step $s.Name 'bo-qua'; continue }
    if ($s.NeedFile -and -not (Test-Path -LiteralPath $s.NeedFile)) { Complete-Step $s.Name 'khong-co-file'; continue }
    $real = Resolve-Exe $s.Exe
    if (-not $real) { Complete-Step $s.Name 'khong-co-file'; continue }
    $s.Exe = $real
}

$msiSteps = @($steps | Where-Object { (Split-Path -Leaf $_.Exe) -eq 'msiexec.exe' } | ForEach-Object { $_.Name })

while ($true) {
    $pending = @($steps | Where-Object { -not $finished.ContainsKey($_.Name) })
    if ($pending.Count -eq 0) { break }
    if ($sw.Elapsed.TotalSeconds -gt $MaxSec) {
        foreach ($s in $pending) { Complete-Step $s.Name 'het-gio' }
        break
    }

    foreach ($s in $pending) {
        if ($started.ContainsKey($s.Name)) { continue }
        $ready = $true
        foreach ($d in $s.Need) { if (-not $finished.ContainsKey($d)) { $ready = $false } }
        if (-not $ready) { continue }
        if (($msiSteps -contains $s.Name) -and (Test-MsiBusy)) {
            if (-not $msiHold.ContainsKey($s.Name)) { $msiHold[$s.Name] = [int]$sw.Elapsed.TotalSeconds }
            $cap = 180
            if ($retryWait.ContainsKey($s.Name)) { $cap = 240 }
            if (([int]$sw.Elapsed.TotalSeconds - [int]$msiHold[$s.Name]) -lt $cap) { continue }
        }
        if ($s.Name -eq 'zalo') { Stop-ZaloRunning }
        $p = Start-Process -FilePath $s.Exe -ArgumentList $s.Args -WindowStyle Hidden -PassThru
        if (-not $p) {
            Complete-Step $s.Name 'khong-khoi-dong-duoc'
            continue
        }
        $started[$s.Name] = $p
        $startAt[$s.Name] = [int]$sw.Elapsed.TotalSeconds
    }

    foreach ($name in @($started.Keys)) {
        $p = $started[$name]
        if (-not $p.HasExited) {
            if ($stepMaxSec.ContainsKey($name) -and ($sw.Elapsed.TotalSeconds - $startAt[$name]) -gt $stepMaxSec[$name]) {
                $used = [int]($sw.Elapsed.TotalSeconds - $startAt[$name])
                $started.Remove($name)
                $released[$name] = $p
                Complete-Step $name "cham-$used"
                Write-Status ("{0}/{1}" -f $finished.Count, $steps.Count)
            }
            continue
        }
        $started.Remove($name)
        $rc = $p.ExitCode

        if ($name -eq 'foxit') {
            if (Test-FoxitInstalled) { Complete-Step 'foxit' "rc=$rc"; continue }
            if (-not $foxitRetry) {
                $foxitRetry = $true
                $p2 = Start-Process -FilePath $foxitExe -ArgumentList @('/quiet', "/log `"$env:TEMP\foxit2.log`"") -WindowStyle Hidden -PassThru
                if ($p2) { $started['foxit'] = $p2 } else { Complete-Step 'foxit' 'khong-khoi-dong-duoc' }
                continue
            }
            if (Test-FoxitInstalled) { Complete-Step 'foxit' "rc=$rc-lan-2" }
            else {
                Copy-Item -LiteralPath "$env:TEMP\foxit2.log" -Destination (Join-Path $ScriptDir 'foxit_fail.log') -Force
                Complete-Step 'foxit' 'fail'
            }
            continue
        }

        if ($name -eq 'zalo') {
            if (Wait-ZaloApp 40) {
                if ($rc -eq 0) { Complete-Step 'zalo' 'rc=0' } else { Complete-Step 'zalo' "ok-co-app-rc=$rc" }
                continue
            }
            if (-not $zaloRetry) {
                $zaloRetry = $true
                $p2 = Start-Process -FilePath $zaloExe -ArgumentList @('/S', '/VERYSILENT', '/ForceInstall', 'DESKTOP_SHORTCUT="1"', 'MAKEDEFAULT="1"', 'VIEWINBROWSER="0"', 'LAUNCHCHECKDEFAULT="0"', 'AUTO_UPDATE="2"') -WindowStyle Hidden -PassThru
                if ($p2) { $started['zalo'] = $p2; continue }
            }
            Complete-Step 'zalo' 'fail'
            continue
        }

        if (($msiSteps -contains $name) -and $rc -eq 1618 -and -not $retryWait.ContainsKey($name)) {
            $retryWait[$name] = [int]$sw.Elapsed.TotalSeconds
            $msiHold.Remove($name)
            continue
        }

        $tail = ''
        if ($msiHold.ContainsKey($name)) {
            $held = [int]$startAt[$name] - [int]$msiHold[$name]
            if ($held -gt 0) { $tail = "-cho-msi-$held" }
        }
        if ($retryWait.ContainsKey($name)) { $tail = "$tail-lan-2" }
        Complete-Step $name "rc=$rc$tail"
        if ($name -eq 'fontfull' -and $rc -notin 0, 3010) {
            Copy-Item -LiteralPath "$env:TEMP\fontfull.log" -Destination (Join-Path $ScriptDir 'fontfull_fail.log') -Force
        }
    }

    Write-Status ("{0}/{1}" -f $finished.Count, $steps.Count)
    Start-Sleep -Milliseconds 700
}

$gw = [System.Diagnostics.Stopwatch]::StartNew()
foreach ($name in @($released.Keys)) {
    $p = $released[$name]
    while (-not $p.HasExited -and $gw.Elapsed.TotalSeconds -lt 120) { Start-Sleep -Milliseconds 500 }
    if ($name -eq 'foxit' -and (Test-FoxitInstalled)) { Complete-Step 'foxit' 'rc=0-cham' }
}

$bad = @()
foreach ($s in $steps) {
    $f = Join-Path $ScriptDir ($s.Name + '.done')
    $body = 'thieu-marker'
    if (Test-Path -LiteralPath $f) { $body = [string](Get-Content -LiteralPath $f -First 1) }
    if ($body -notmatch '(?i)^(rc=0($|-)|ok($|-)|bo-qua)') { $bad += ("{0}:{1}" -f $s.Name, $body) }
}
Write-Status ("{0}/{1} {2}" -f $finished.Count, $steps.Count, ($bad -join ' '))
if ($bad.Count -eq 0) { Complete-Step 'install' 'rc=0' } else { Complete-Step 'install' ('canh-bao ' + ($bad -join ' ')) }
