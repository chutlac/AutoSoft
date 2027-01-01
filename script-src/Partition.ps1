param()

[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()
$Host.UI.RawUI.WindowTitle = "Đang chia ổ đĩa..."

Write-Host ""
Write-Host "══════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host "           KHÔNG TẮT CỬA SỔ NÀY!" -ForegroundColor Red
Write-Host "        Đang xử lý chia ổ đĩa..." -ForegroundColor Yellow
Write-Host "══════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host ""

function Show-ProgressBar {
    param([int]$Percent)

    $Width  = 30
    $Filled = [math]::Floor($Width * $Percent / 100)
    $Bar    = ("█" * $Filled) + ("░" * ($Width - $Filled))

    Write-Host ("`r[{0}] {1,3}%%" -f $Bar, $Percent) -NoNewline
}

function Get-DriveDVolume {
    Get-CimInstance Win32_Volume -Filter "DriveLetter='D:'" -ErrorAction SilentlyContinue
}

function Get-DriveQVolume {
    Get-CimInstance Win32_Volume -Filter "DriveLetter='Q:'" -ErrorAction SilentlyContinue
}

function Move-UsbDToQ {
    $VolD = Get-DriveDVolume

    if (-not $VolD) {
        return
    }

    if ($VolD.Label -ne 'USB-BOOT' -and $VolD.Label -ne 'USB-DATA') {
        return
    }

    $UsbLabel = $VolD.Label
    $UsbDeviceId = $VolD.DeviceID

    $VolQ = Get-DriveQVolume
    if ($VolQ) {
        mountvol Q: /D | Out-Null
        Start-Sleep -Milliseconds 500
    }

    mountvol D: /D | Out-Null
    Start-Sleep -Seconds 1

    $UsbVol = Get-CimInstance Win32_Volume -ErrorAction SilentlyContinue |
        Where-Object {
            $_.DeviceID -eq $UsbDeviceId -or
            ($_.Label -eq $UsbLabel -and $_.DriveLetter -eq $null)
        } |
        Select-Object -First 1

    if ($UsbVol) {
        $UsbVol.DriveLetter = 'Q:'
        Set-CimInstance -InputObject $UsbVol | Out-Null
        Start-Sleep -Seconds 1
    }
}

Show-ProgressBar 10

$UsbBoot = Get-CimInstance Win32_Volume -Filter "Label='USB-BOOT'" -ErrorAction SilentlyContinue

foreach ($Vol in $UsbBoot) {
    if ($Vol.DriveLetter) {
        mountvol $Vol.DriveLetter /D | Out-Null
        Start-Sleep -Milliseconds 500
    }
}


Move-UsbDToQ

Show-ProgressBar 35

$GB = [math]::Floor((Get-PSDrive C).Used / 1GB + (Get-PSDrive C).Free / 1GB)
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Show-ProgressBar 60

$plan = ''
if ($GB -ge 281 -and $GB -le 570) {
    $plan = '200.txt'
}
elseif ($GB -ge 571 -and $GB -le 1500) {
    $plan = '400.txt'
}
elseif ($GB -ge 1501 -and $GB -le 2500) {
    $plan = '1000.txt'
}

if ($plan -eq '') {
    Write-Host ""
    Write-Host ("O C: {0} GB, ngoai moc 281-570 / 571-1500 / 1501-2500 => KHONG chia ổ." -f $GB) -ForegroundColor Yellow
}
else {
    Write-Host ""
    Write-Host ("O C: {0} GB => chay {1}" -f $GB, $plan) -ForegroundColor Gray
    & diskpart /s (Join-Path $ScriptDir $plan)
    if ($LASTEXITCODE -ne 0) {
        Write-Host ("diskpart tra ma {0}, kiem tra lai bang dia." -f $LASTEXITCODE) -ForegroundColor Red
    }
}

Show-ProgressBar 85

$VolD = Get-DriveDVolume

if ($VolD) {
    if ($VolD.Label -eq 'USB-BOOT' -or $VolD.Label -eq 'USB-DATA') {
        Write-Host ""
        Write-Host "Canh bao: D: van dang la USB ($($VolD.Label)), khong doi label thanh DATA." -ForegroundColor Yellow
    }
    else {
        cmd /c "label D: DATA" | Out-Null
    }
}
elseif ($plan -ne '') {
    Write-Host ""
    Write-Host "Chay diskpart xong nhung khong thay o D: => chua chia duoc." -ForegroundColor Red
}

$move = Join-Path $ScriptDir 'MoveDownloadsLocation.ps1'
if (Test-Path $move) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $move
}

$VolAfter = Get-DriveDVolume
$DLabel = 'KHONG-CO-O-D'
if ($VolAfter) { $DLabel = [string]$VolAfter.Label }
if (-not $DLabel) { $DLabel = '(trong)' }
Set-Content -LiteralPath (Join-Path $ScriptDir 'partition.done') -Value ("O-C={0}GB PLAN={1} D={2}" -f $GB, $plan, $DLabel) -Encoding ASCII

Show-ProgressBar 100
Start-Sleep -Milliseconds 300
