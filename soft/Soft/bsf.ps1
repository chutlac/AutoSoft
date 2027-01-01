param([switch]$Dry)

$ErrorActionPreference = 'SilentlyContinue'
$act = if ($Dry) { 'XEM THU (dry-run)' } else { 'DANG SUA' }
"=== AutoSoft BSF - $act ==="

$tray = 'HKCU:\Control Panel\NotifyIconSettings'
$guid = '^\{?[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}\}?$'
$n = 0
if (Test-Path -LiteralPath $tray) {
    foreach ($k in @(Get-ChildItem -LiteralPath $tray)) {
        if ($k.PSChildName -match $guid) {
            if (-not $Dry) { Remove-Item -LiteralPath $k.PSPath -Force }
            $n++
        }
    }
}
"1. Key tray la (ten GUID) bat duoc: $n"

$usf = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$dlk = '{374DE290-123F-4565-9164-39C4925E467B}'
$dl = [string]((Get-ItemProperty -LiteralPath $usf).PSObject.Properties[$dlk].Value)
if (-not $dl) {
    '2. Downloads: dang dung mac dinh'
} elseif ($dl -match '^([A-Za-z]:)') {
    $drv = $Matches[1]
    if (Test-Path -LiteralPath ($drv + '\')) {
        "2. Downloads tro toi $dl - o $drv van con, giu nguyen"
    } else {
        if (-not $Dry) { Remove-ItemProperty -LiteralPath $usf -Name $dlk -Force }
        "2. Downloads tro toi $dl nhung o $drv khong con -> reset ve mac dinh"
    }
} else {
    "2. Downloads = $dl (khong phai duong dan o dia), bo qua"
}

$wl = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
$sh = [string]((Get-ItemProperty -LiteralPath $wl).PSObject.Properties['Shell'].Value)
if (-not $sh) {
    '3. Shell: mac dinh (explorer.exe)'
} elseif ($sh -match '(?i)^explorer\.exe$') {
    '3. Shell: dung explorer.exe'
} else {
    if (-not $Dry) { Set-ItemProperty -LiteralPath $wl -Name Shell -Value 'explorer.exe' }
    "3. Shell bi doi thanh '$sh' -> tra ve explorer.exe"
}

if ($Dry) {
    '4. dry-run: bo qua buoc khoi dong lai Explorer'
    exit 0
}

'4. Khoi dong lai Explorer...'
Stop-Process -Name explorer -Force
Start-Sleep -Seconds 2
Start-Process explorer.exe
''
'XONG. Neu van den man hinh: Ctrl+Alt+Del > Sign out > dang nhap lai.'
Read-Host 'Nhan Enter de dong cua nay'
