param([string]$Want = 'App.zip', [int]$MaxSec = 1800)
$ErrorActionPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::SystemDefault } catch {}
$log = Join-Path $env:TEMP 'AutoSoft-taipayload.log'
function Write-Log([string]$m) {
    Add-Content -LiteralPath $log -Value ('[' + (Get-Date -Format 'dd-MM HH:mm:ss') + '] ' + $m) -Encoding UTF8
}

$mani = Join-Path $PSScriptRoot 'PAYLOAD.sha256'
if (-not (Test-Path -LiteralPath $mani)) { Write-Log 'KHONG TIM THAY PAYLOAD.sha256'; exit 5 }

$base = ''
$rows = @()
foreach ($line in @(Get-Content -LiteralPath $mani)) {
    if ($line -match '^\s*base=(.+?)\s*$') { $base = $matches[1] }
    elseif ($line -match '^\s*(\S+)\s+(\d+)\s+([0-9a-fA-F]{64})\s+(\S+)\s*$') {
        $rows += [pscustomobject]@{ Name = $matches[1]; Size = [int64]$matches[2]; Sha = $matches[3].ToLower(); Rel = $matches[4] }
    }
}
if ($base -eq '' -or $rows.Count -eq 0) { Write-Log 'PAYLOAD.sha256 khong doc duoc'; exit 5 }

$root = Split-Path $PSScriptRoot -Parent
$sha = [Security.Cryptography.SHA256]::Create()
function ShaOf([string]$p) {
    if (-not (Test-Path -LiteralPath $p)) { return '' }
    $f = [IO.File]::OpenRead($p)
    try { return ([BitConverter]::ToString($sha.ComputeHash($f))).Replace('-', '').ToLower() } finally { $f.Close() }
}
function Wait-Net([string]$u) {
    for ($i = 1; $i -le 12; $i++) {
        $r = $null
        try { $r = Invoke-WebRequest -Uri $u -Method Head -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop } catch {}
        if ($r -and $r.StatusCode -eq 200) { return $true }
        Write-Log ('cho mang lan ' + $i)
        Start-Sleep -Seconds 5
    }
    return $false
}
function Fetch-File([string]$u, [string]$out, [int]$lim, [int64]$total, [string]$tag) {
    $c = $null; $resp = $null; $st = $null; $fs = $null
    try {
        Add-Type -AssemblyName System.Net.Http
        $c = New-Object System.Net.Http.HttpClient
        $c.Timeout = [TimeSpan]::FromSeconds(60)
        $resp = $c.GetAsync($u, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
        if (-not $resp.IsSuccessStatusCode) { return 'status-' + [int]$resp.StatusCode }
        $st = $resp.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
        $fs = [IO.File]::Create($out)
        $buf = New-Object byte[] 262144
        $got = [long]0
        $next = 25
        $t0 = Get-Date
        while ($true) {
            $n = $st.Read($buf, 0, $buf.Length)
            if ($n -le 0) { break }
            $fs.Write($buf, 0, $n)
            $got += $n
            if ($total -gt 0) {
                $pct = [int](($got * 100) / $total)
                if ($pct -ge $next) {
                    Write-Log ($tag + ' ' + $pct + '% ' + [Math]::Round($got / 1MB, 0) + ' MB')
                    $next += 25
                }
                if ([int]((Get-Date) - $t0).TotalSeconds -gt $lim) { return 'qua-thoi-gian-' + $got }
            }
        }
        if ($total -gt 0 -and $got -ne $total) { return 'ngat-' + $got }
        return ''
    } catch {
        return ($_.Exception.GetType().Name + ': ' + $_.Exception.Message)
    } finally {
        foreach ($d in @($fs, $st, $resp, $c)) { try { if ($d) { $d.Dispose() } } catch {} }
    }
}

$exit = 0
foreach ($r in $rows) {
    if ($Want -ne 'all' -and $Want -ne $r.Name) { continue }
    $dst = Join-Path $root (($r.Rel -replace '^soft/Soft/', '') -replace '/', '\')
    if ((Test-Path -LiteralPath $dst) -and ((ShaOf $dst) -eq $r.Sha)) {
        Write-Log ($r.Name + ' da dung, bo qua tai')
        continue
    }
    if (Test-Path -LiteralPath $dst) {
        Write-Log ($r.Name + ' sai hash, xoa de tai lai')
        Remove-Item -LiteralPath $dst -Force
    }
    $dir = Split-Path $dst -Parent
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $free = (Get-PSDrive -Name $root.Substring(0, 1)).Free
    if ($free -lt ($r.Size + 524288000)) {
        Write-Log ($r.Name + ' thieu cho trong, con ' + [Math]::Round($free / 1GB, 1) + ' GB')
        $exit = 6
        continue
    }
    $url = $base + '/' + $r.Name
    if (-not (Wait-Net $url)) { Write-Log ($r.Name + ' khong tai duoc tu ' + $url); $exit = 7; continue }
    $tmp = Join-Path $env:TEMP ('autosoft-' + [IO.Path]::GetFileName($dst) + '.part')
    $t0 = Get-Date
    Write-Log ($r.Name + ' dang tai ' + [Math]::Round($r.Size / 1MB, 0) + ' MB')
    $err = ''
    for ($k = 1; $k -le 2; $k++) {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
        $err = Fetch-File $url $tmp $MaxSec $r.Size $r.Name
        if ($err -eq '') { break }
        Write-Log ($r.Name + ' lan ' + $k + ' loi ' + $err)
        Start-Sleep -Seconds 3
    }
    if ($err -ne '') {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
        $exit = 9
        continue
    }
    $got = (Get-Item -LiteralPath $tmp).Length
    $h = ShaOf $tmp
    $sec = [int]((Get-Date) - $t0).TotalSeconds
    if ($got -ne $r.Size -or $h -ne $r.Sha) {
        Write-Log ($r.Name + ' kiem tra khong khop size=' + $got + '/' + $r.Size + ' sha=' + $h.Substring(0, 12) + ' sau ' + $sec + 's')
        Remove-Item -LiteralPath $tmp -Force
        $exit = 8
        continue
    }
    Move-Item -LiteralPath $tmp -Destination $dst -Force
    Write-Log ($r.Name + ' ok ' + [Math]::Round($got / 1MB, 0) + ' MB sau ' + $sec + 's -> ' + $dst)
}
if ($exit -eq 0) { Write-Log 'ket thuc: payload du dung' }
exit $exit
