param(
    [string]$UniKeyExe = '',
    [int]$WaitSec = 30,
    [string]$OutFile = ''
)

$ErrorActionPreference = 'SilentlyContinue'
$store = 'HKCU:\Control Panel\NotifyIconSettings'
$badKey = '^\{?[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}\}?$'

$osv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$build = 0
if ($osv) { $build = [int]$osv.CurrentBuildNumber }
if ($build -lt 22000) { exit 0 }

if (-not $OutFile) { $OutFile = Join-Path $PSScriptRoot 'tray.txt' }
function Write-Out([string]$t) {
    ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $t) | Add-Content -LiteralPath $OutFile -Encoding ASCII
}

if (Test-Path -LiteralPath $store) {
    foreach ($k in @(Get-ChildItem -LiteralPath $store)) {
        if ($k.PSChildName -match $badKey) {
            Remove-Item -LiteralPath $k.PSPath -Force
            Write-Out ("da don khoa tray la " + $k.PSChildName)
        }
    }
}

if (@(Get-Process -Name explorer).Count -eq 0) {
    Write-Out 'explorer dang chet -> khoi dong lai roi moi gan icon'
    Start-Process explorer.exe
    Start-Sleep -Seconds 5
}

function Get-OneDrivePath {
    $q = @(Get-Process -Name OneDrive | Select-Object -First 1)
    if ($q.Count -gt 0 -and $q[0].Path) { return [string]$q[0].Path }
    $c = Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive\OneDrive.exe'
    if (Test-Path -LiteralPath $c) { return $c }
    foreach ($k in 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run') {
        if (-not (Test-Path -LiteralPath $k)) { continue }
        $v = [string]((Get-ItemProperty -LiteralPath $k).'OneDrive')
        if ($v) {
            $p = $v.Trim('"').Split(' ')[0]
            if (Test-Path -LiteralPath $p) { return $p }
        }
    }
    return ''
}

$uk = $UniKeyExe
if (-not $uk) {
    foreach ($d in $env:ProgramFiles, ${env:ProgramFiles(x86)}) {
        if (-not $d) { continue }
        $c = Join-Path $d 'UniKey\UniKeyNT.exe'
        if (Test-Path -LiteralPath $c) { $uk = $c; break }
    }
}

$want = @()
if ($uk) { $want += [pscustomobject]@{ Exe = $uk; Flag = 1 } }
$od = Get-OneDrivePath
if ($od) { $want += [pscustomobject]@{ Exe = $od; Flag = 0 } }
if ($want.Count -eq 0) { Write-Out 'khong tim thay UniKey cung OneDrive'; exit 0 }

foreach ($t in $want) {
    if (@(Get-Process | Where-Object { $_.Path -ieq $t.Exe }).Count -eq 0) {
        if (Test-Path -LiteralPath $t.Exe) {
            Start-Process -FilePath $t.Exe -WindowStyle Hidden
            Write-Out ("da mo " + (Split-Path $t.Exe -Leaf) + ' de explorer tao key tray')
        }
    }
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$touched = @()
$covered = @{}

while ($true) {
    if (Test-Path -LiteralPath $store) {
        foreach ($k in @(Get-ChildItem -LiteralPath $store)) {
            if ($k.PSChildName -notmatch '^\d+$') { continue }
            if ($touched | Where-Object { $_.Path -eq $k.PSPath }) { continue }
            $ep = [string]((Get-ItemProperty -LiteralPath $k.PSPath).ExecutablePath)
            if (-not $ep) { continue }
            foreach ($t in $want) {
                if ((Split-Path $ep -Leaf) -ieq (Split-Path $t.Exe -Leaf)) {
                    $old = (Get-ItemProperty -LiteralPath $k.PSPath).IsPromoted
                    New-ItemProperty -LiteralPath $k.PSPath -Name 'IsPromoted' -Value $t.Flag -PropertyType DWord -Force | Out-Null
                    $touched += [pscustomobject]@{ Path = $k.PSPath; Old = $old; Exe = (Split-Path $ep -Leaf) }
                    $covered[$t.Exe] = $true
                    Write-Out ("gan " + (Split-Path $t.Exe -Leaf) + ' IsPromoted=' + $t.Flag)
                }
            }
        }
    }
    if ($covered.Count -ge $want.Count) { break }
    if ($sw.Elapsed.TotalSeconds -ge $WaitSec) { break }
    Start-Sleep -Milliseconds 700
}

if ($touched.Count -eq 0) {
    Write-Out 'explorer chua tao key tray nao -> giu nguyen mac dinh'
    exit 0
}

$seen = 0
while ($seen -lt 8) {
    Start-Sleep -Seconds 1
    $seen++
    if (@(Get-Process -Name explorer).Count -gt 0) { break }
}

if (@(Get-Process -Name explorer).Count -eq 0) {
    foreach ($e in $touched) {
        if ($null -ne $e.Old) {
            New-ItemProperty -LiteralPath $e.Path -Name 'IsPromoted' -Value ([int]$e.Old) -PropertyType DWord -Force | Out-Null
        } else {
            Remove-ItemProperty -LiteralPath $e.Path -Name 'IsPromoted' -Force
        }
    }
    Write-Out ('explorer chet sau khi ghi -> da hoan tac ' + $touched.Count + ' key')
    Start-Process explorer.exe
} else {
    Write-Out ('hoan tat, explorer van song, da gan ' + $touched.Count + ' key')
}

exit 0
