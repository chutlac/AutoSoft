# Quet may dang chay roi go ngay nhung app chac chan la rac, khong hoi.
# May moi bung Win nen quy tac phai chat: khong ro thi GIU LAI.
param(
    [string]$UsbRoot = '',
    [string]$LogPath = '',
    [int]$TimeoutSec = 180
)

$ErrorActionPreference = 'SilentlyContinue'
$script:log = @()

function Add-Log {
    param([string]$Text)
    $script:log += ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $Text)
}

. (Join-Path $PSScriptRoot 'BloatScan.ps1')

if (-not $LogPath) { $LogPath = Join-Path $env:TEMP 'AutoSoft-debloated.log' }
if (-not $UsbRoot) {
    $rootFile = Join-Path (Split-Path $PSScriptRoot -Parent) 'UsbRoot.txt'
    if (Test-Path $rootFile) { $UsbRoot = (Get-Content $rootFile -Raw).Trim() }
}

try { $Scan = Scan-Bloat -UsbRoot $UsbRoot } catch { $Scan = $null }
$Items = @($Scan.Items)
if (-not $Scan -or $Items.Count -eq 0) { exit 0 }

Add-Log '=== AutoSoft go phan mem rac ==='
Add-Log ("Phat hien {0} muc can go (giu lai: {1} he thong, {2} phan cung, {3} AutoSoft cai, {4} chua ro)" -f `
    $Items.Count, $Scan.Held.HeThong.Count, $Scan.Held.PhanCung.Count, $Scan.Held.AutoSoftCai.Count, $Scan.Held.KhongXacDinh.Count)

$done = 0

foreach ($it in $Items) {
    $kind = $it.Kind
    $target = $it.Target
    $label = $it.Label

    if ($kind -eq 'APPX') {
        $pkgAll = @(Get-AppxPackage -Name $target -AllUsers)
        if ($pkgAll.Count -gt 0) {
            foreach ($one in $pkgAll) {
                try { Remove-AppxPackage -Package $one -AllUsers -ErrorAction Stop; Add-Log "APPX  $label : da go (AllUsers)"; $done++ }
                catch { Add-Log "APPX  $label : LOI AllUsers - $($_.Exception.Message)" }
            }
        } else {
            $pkg = @(Get-AppxPackage -Name $target)
            if (@($pkg).Count -eq 0) { Add-Log "APPX  $label : khong con tren may" }
            foreach ($one in $pkg) {
                try { Remove-AppxPackage -Package $one -ErrorAction Stop; Add-Log "APPX  $label : da go (user hien tai)"; $done++ }
                catch { Add-Log "APPX  $label : LOI - $($_.Exception.Message)" }
            }
        }
        foreach ($one in @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $target })) {
            try { Remove-AppxProvisionedPackage -Online -PackageName $one.PackageName | Out-Null; Add-Log "PROV  $label : da xoat khoang mac dinh" }
            catch { Add-Log "PROV  $label : LOI - $($_.Exception.Message)" }
        }
        continue
    }

    if ($kind -ne 'WIN32') { continue }

    $k = Get-ItemProperty -LiteralPath $target -ErrorAction SilentlyContinue
    if (-not $k) { Add-Log "WIN32 $label : key khong con"; continue }
    $cmd = "$($k.QuietUninstallString)".Trim()
    if (-not $cmd) { $cmd = "$($k.UninstallString)".Trim() }
    if (-not $cmd) { Add-Log "WIN32 $label : khong co lenh go, bo qua"; continue }

    $file = ''
    $argLine = ''
    if ($cmd -match '(?i)msiexec') {
        $guid = ''
        if ($cmd -match '\{[0-9A-Fa-f\-]{20,}\}') { $guid = $Matches[0] }
        if (-not $guid) { Add-Log "WIN32 $label : msiexec khong ro GUID, bo qua"; continue }
        $file = 'msiexec.exe'
        $argLine = "/x $guid /qn /norestart"
    } elseif ($cmd -match '"([^"]+\.exe)"(.*)') {
        $file = $Matches[1]
        $argLine = "$($Matches[2])".Trim()
    } elseif ($cmd -match '(?i)^(\S+\.exe)(.*)') {
        $file = $Matches[1]
        $argLine = "$($Matches[2])".Trim()
    } else {
        Add-Log "WIN32 $label : khong doc duoc lenh, bo qua"
        continue
    }

    if ($argLine -notmatch '(?i)/s(lent|ilent:|ilent=)?|/qn|/quiet|verysilent') {
        if ($file -match '(?i)unins\d*\.exe|uninst\.exe') {
            $argLine = ($argLine + ' /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-').Trim()
        } else {
            $argLine = ($argLine + ' /S').Trim()
        }
    }
    if ($file -notmatch '(?i)^msiexec' -and -not (Test-Path $file)) { Add-Log "WIN32 $label : file go khong ton tai, bo qua"; continue }

    try {
        $p = Start-Process -FilePath $file -ArgumentList $argLine -PassThru -WindowStyle Hidden
        $null = $p.WaitForExit($TimeoutSec * 1000)
        if ($p.HasExited) { Add-Log "WIN32 $label : da chay lenh go (exit $($p.ExitCode))"; $done++ }
        else { $p.Kill(); Add-Log "WIN32 $label : qua $TimeoutSec giay -> dung lenh go" }
    } catch {
        Add-Log "WIN32 $label : LOI - $($_.Exception.Message)"
    }
}

Add-Log "Ket qua: da go $done/$($Items.Count) muc"
if ($script:log.Count -gt 0) { Add-Content -LiteralPath $LogPath -Value $script:log -Encoding UTF8 }
exit 0
