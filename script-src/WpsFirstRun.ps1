param([int]$WaitSec = 100)
$ErrorActionPreference = 'SilentlyContinue'
$log = Join-Path $env:TEMP 'AutoSoft-wpsfirstrun.log'
function L([string]$m) { Add-Content -LiteralPath $log -Value ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) -Encoding UTF8 }
Set-Content -LiteralPath $log -Value '' -Encoding UTF8

Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FR {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, int msg, IntPtr wp, IntPtr lp);
  public struct RECT { public int left; public int top; public int right; public int bottom; }
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  public static string Txt(IntPtr h) { var s = new StringBuilder(512); GetWindowTextW(h, s, 512); return s.ToString(); }
  public static string Cls(IntPtr h) { var s = new StringBuilder(256); GetClassNameW(h, s, 256); return s.ToString(); }
}
"@

$roots = @("$env:LOCALAPPDATA\kingsoft\WPS Office", "${env:ProgramFiles(x86)}\Kingsoft\WPS Office", "$env:ProgramFiles\Kingsoft\WPS Office")
$exe = ''
foreach ($r in $roots) {
    if (-not (Test-Path $r)) { continue }
    $f = @(Get-ChildItem $r -Recurse -Filter 'wps.exe' -File | Where-Object { $_.FullName -match 'office6' })
    if ($f.Count -eq 0) { $f = @(Get-ChildItem $r -Recurse -Filter 'wps.exe' -File) }
    if ($f.Count -gt 0) { $exe = $f[0].FullName; break }
}
if (-not $exe) { L 'no-wps-exe'; exit 2 }
L "exe=$exe"

$already = @(Get-Process | Where-Object { $_.ProcessName -eq 'wps' } | ForEach-Object { $_.Id })
if ($already.Count -eq 0) {
    [void](Start-Process -FilePath $exe)
    L 'launched'
    Start-Sleep -Seconds 12
} else {
    L "already-running=$($already -join ',')"
    Start-Sleep -Seconds 3
}

function WebViews([IntPtr]$top) {
    $script:web = @()
    $kb = [FR+EnumProc] {
        param($h, $l)
        if ([FR]::Cls($h) -eq 'CefBrowserWindow') { $script:web += $h }
        return $true
    }
    [void][FR]::EnumChildWindows($top, $kb, [IntPtr]::Zero)
    return $script:web
}

function Size([IntPtr]$top) {
    $r = New-Object FR+RECT
    [void][FR]::GetWindowRect($top, [ref]$r)
    return ,@(($r.right - $r.left), ($r.bottom - $r.top))
}

$deadline = (Get-Date).AddSeconds($WaitSec)
$start = Get-Date
$grace = [Math]::Min(60, $WaitSec)
$clean = 0
$closed = 0
$handled = @{}
while ((Get-Date) -lt $deadline) {
    $pids = @(Get-Process | Where-Object { $_.ProcessName -match '^(wps|wpp|et|ksolaunch)$' } | ForEach-Object { $_.Id })
    if ($pids.Count -eq 0) { L 'wps-exited'; break }
    $script:tops = @()
    $cb = [FR+EnumProc] {
        param($h, $l)
        $p = 0
        [void][FR]::GetWindowThreadProcessId($h, [ref]$p)
        if ($pids -contains $p -and [FR]::IsWindowVisible($h)) { $script:tops += $h }
        return $true
    }
    [void][FR]::EnumWindows($cb, [IntPtr]::Zero)
    $info = @()
    foreach ($t in $script:tops) {
        $sz = Size $t
        $info += ,@($t, @(WebViews $t).Count, $sz[0], $sz[1], [FR]::Txt($t))
    }
    $maxW = 0
    $maxH = 0
    foreach ($i in $info) {
        if ($i[2] -gt $maxW) { $maxW = $i[2] }
        if ($i[3] -gt $maxH) { $maxH = $i[3] }
    }
    $now = [int]((Get-Date) - $start).TotalSeconds
    $hit = 0
    foreach ($i in $info) {
        $t = $i[0]
        $k = [int64]$t
        if ($i[4] -ne '') { continue }
        if ($handled.ContainsKey($k)) {
            $st = $handled[$k]
            if ($st[0] -eq 'free' -and $now -ge $st[1] -and $i[1] -eq 0 -and $i[2] -lt $maxW -and $i[3] -lt $maxH) {
                L "free-close hwnd=$t w=$($i[2]) h=$($i[3])"
                [void][FR]::PostMessageW($t, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)
                $handled[$k] = @('closed', 0)
                $hit++
            }
            continue
        }
        if ($i[1] -gt 0) {
            $handled[$k] = @('close', 0)
            L "close hwnd=$t class=[$([FR]::Cls($t))] w=$($i[2]) h=$($i[3]) webviews=$($i[1])"
            [void][FR]::PostMessageW($t, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)
            $closed++
            $hit++
            continue
        }
        if ($i[2] -lt 400 -or $i[2] -ge $maxW -or $i[3] -ge $maxH) { continue }
        if ([FR]::Cls($t) -ne 'QWidget') { continue }
        $handled[$k] = @('free', ($now + 10))
        L "free hwnd=$t class=[QWidget] w=$($i[2]) h=$($i[3]) max=${maxW}x${maxH}"
        [void][FR]::PostMessageW($t, 0x0100, [IntPtr]0x20, [IntPtr]0x00390001)
        [void][FR]::PostMessageW($t, 0x0101, [IntPtr]0x20, [IntPtr]0xC0390001)
        $closed++
        $hit++
    }
    if ($hit -eq 0) { $clean++ } else { $clean = 0 }
    if ($clean -ge 3 -and $now -ge $grace) { break }
    Start-Sleep -Seconds 4
}
$el = [int]((Get-Date) - $start).TotalSeconds
L "result closed=$closed tops=$($script:tops.Count) elapsed=${el}s"
if ($closed -gt 9) { exit 9 }
if ($closed -gt 0) { exit 1 }
exit 0
