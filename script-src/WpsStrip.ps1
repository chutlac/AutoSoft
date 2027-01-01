param([int]$WaitSec = 300)

$log = Join-Path $env:TEMP 'AutoSoft-wpsstrip.log'
function Write-Log([string]$m) {
    Add-Content -LiteralPath $log -Value ('[' + (Get-Date -Format 'dd-MM HH:mm:ss') + '] ' + $m) -Encoding UTF8
}

$names = @('wpsupdate.exe','wpsupdate_res.dll','wpscloudsvrimp.dll','wpscloudsvr.exe','wpscloudlaunch.exe','wpscenter.exe')

$deadline = (Get-Date).AddSeconds($WaitSec)
while ((Get-Date) -lt $deadline) {
    if (@(Get-Process -Name 'WPSOffice' -ErrorAction SilentlyContinue).Count -eq 0) { break }
    Start-Sleep -Seconds 3
}

$roots = @()
foreach ($r in @((Join-Path $env:LOCALAPPDATA 'kingsoft\WPS Office'), (Join-Path ${env:ProgramFiles(x86)} 'Kingsoft\WPS Office'), (Join-Path $env:ProgramFiles 'Kingsoft\WPS Office'))) {
    if ($r -and (Test-Path -LiteralPath $r) -and ($roots -notcontains $r)) { $roots += $r }
}

if ($roots.Count -eq 0) {
    Write-Log 'KHONG TIM THAY WPS Office'
    exit 0
}

$done = 0
$fail = 0
foreach ($root in $roots) {
    foreach ($n in $names) {
        foreach ($f in @(Get-ChildItem -LiteralPath $root -Filter $n -Recurse -File -ErrorAction SilentlyContinue)) {
            $stub = [IO.Path]::GetFileNameWithoutExtension($f.Name)
            foreach ($p in @(Get-Process -Name $stub -ErrorAction SilentlyContinue)) {
                try { $p.Kill(); [void]$p.WaitForExit(3000) } catch {}
            }
            $ok = $false
            for ($i = 0; $i -lt 5 -and -not $ok; $i++) {
                try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $ok = $true }
                catch { Start-Sleep -Milliseconds 800 }
            }
            if ($ok) { $done++; Write-Log ('XOA ' + $f.FullName) }
            else { $fail++; Write-Log ('CON SOT ' + $f.FullName) }
        }
    }
}

Write-Log ('ket qua xoa=' + $done + ' loi=' + $fail + ' roots=' + ($roots -join ';'))
if ($fail -gt 0) { exit 1 }
exit 0
