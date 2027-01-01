[Console]::InputEncoding  = [System.Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
[Console]::CursorVisible = $false
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$Host.UI.RawUI.WindowTitle = "Menu cài đặt AutoSoft"

$options = @(
    @{
        Text    = "Chia ổ đĩa"
        Value   = 1
        Enabled = $false
    },
    @{
        Text    = "Cài đặt WPSOffice"
        Value   = 1
        Enabled = $false
    }
)

$selected = 0

function Draw-Menu {
    Clear-Host

    Write-Host "════════════════════════════════════════════════════════" -ForegroundColor DarkGray
    Write-Host "              MENU CÀI ĐẶT AUTOSOFT" -ForegroundColor Green
    Write-Host "════════════════════════════════════════════════════════" -ForegroundColor DarkGray
    Write-Host ""

    for ($i = 0; $i -lt $options.Count; $i++) {
        $mark = if ($options[$i].Enabled) { "X" } else { " " }

        if ($i -eq $selected) {
            $line = "> [{0}] {1}" -f $mark, $options[$i].Text
            Write-Host $line -ForegroundColor Cyan
        } else {
            $line = "  [{0}] {1}" -f $mark, $options[$i].Text
            Write-Host $line -ForegroundColor Gray
        }
    }

    Write-Host ""
    Write-Host "════════════════════════════════════════════════════════" -ForegroundColor DarkGray	
    Write-Host " ↑/↓: Di chuyển ║ SPACE: Chọn/Bỏ chọn ║ ENTER: Xác nhận"
    Write-Host "════════════════════════════════════════════════════════" -ForegroundColor DarkGray	
}

$done = $false

while (-not $done) {
    Draw-Menu

    $key = [Console]::ReadKey($true)

    switch ($key.Key) {
        'UpArrow' {
            if ($selected -gt 0) {
                $selected--
            } else {
                $selected = $options.Count - 1
            }
        }

        'DownArrow' {
            if ($selected -lt ($options.Count - 1)) {
                $selected++
            } else {
                $selected = 0
            }
        }

        'Spacebar' {
            $options[$selected].Enabled = -not $options[$selected].Enabled
        }

        'Enter' {
            $done = $true
        }
    }
}

$PART = if ($options[0].Enabled) { 1 } else { 0 }
$OFF  = if ($options[1].Enabled) { 1 } else { 0 }

Clear-Host

$partText = if ($PART -eq 1) { "Có" } else { "Không" }
$offText  = if ($OFF -eq 1)  { "Có" } else { "Không" }

Write-Host "══════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host "               TÓM TẮT LỰA CHỌN" -ForegroundColor Green
Write-Host "══════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host ""

Write-Host ("Chia ổ đĩa        : {0}" -f $partText) -ForegroundColor Gray
Write-Host ("Cài WPSOffice    : {0}" -f $offText) -ForegroundColor Gray
Write-Host ""

if ($OFF -eq 1) {
    Write-Host "Đang chuẩn bị bộ cài WPSOffice..." -ForegroundColor Cyan

    $UsbRoot = Get-Content "C:\Windows\Soft\UsbRoot.txt" -Raw
    $UsbRoot = $UsbRoot.Trim()

    $src = Join-Path $UsbRoot "soft\Soft\Tools\WPSOffice.exe"
    $dstDir = "C:\Windows\Soft\Tools"
    $dst = Join-Path $dstDir "WPSOffice.exe"

    if (!(Test-Path $dstDir)) {
        New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
    }

    if (Test-Path $src) {
        Copy-Item $src $dst -Force
        Write-Host "Đã copy WPSOffice.exe vào thư mục Tools." -ForegroundColor Green
    } else {
        Write-Host "Không tìm thấy file cài đặt WPSOffice:" -ForegroundColor Red
        Write-Host $src -ForegroundColor Red
        Write-Host ""
        pause
        exit
    }
}

Write-Host ""
Write-Host "Đang bắt đầu quá trình cài đặt..." -ForegroundColor Cyan
Write-Host ""

$ScriptPath = "C:\Windows\Soft\AutoSoft_Script.bat"

if (Test-Path $ScriptPath) {
    Write-Host "Đang chuẩn bị khởi chạy script cài đặt..." -ForegroundColor Cyan

    $ArgsList = "/c `"`"$ScriptPath`" $PART $OFF`""
    Start-Process -FilePath "cmd.exe" -ArgumentList $ArgsList -Verb RunAs
} else {
    Write-Host "Không tìm thấy file kịch bản cài đặt tại: $ScriptPath" -ForegroundColor Red
    pause
}
exit