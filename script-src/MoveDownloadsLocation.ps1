$NewDownloadsDrive = 'D:'
$NewDownloadsPath = $NewDownloadsDrive + '\Downloads'
$RegistryPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$ValueName = '{374DE290-123F-4565-9164-39C4925E467B}'
$DesktopIniPath = Join-Path $NewDownloadsPath 'desktop.ini'
$IconResource = '%SystemRoot%\System32\imageres.dll,-184'
$DesktopIniContent = "[.ShellClassInfo]`nIconResource=$IconResource"

$DriveTypeName = @{ 0 = 'khong-xac-dinh'; 1 = 'khong-co-la-goc'; 2 = 'o-rui'; 4 = 'mang'; 5 = 'CD'; 6 = 'RAM-disk' }

function Skip([string]$msg) {
    Write-Host "[BO QUA] $msg" -ForegroundColor Red
    exit 0
}

$dsk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$NewDownloadsDrive'"
if (-not $dsk) { Skip "May nay khong co o $NewDownloadsDrive, giu Downloads nhu cu." }

$dt = [int]$dsk.DriveType
if ($dt -ne 3) {
    $label = if ($DriveTypeName.ContainsKey($dt)) { $DriveTypeName[$dt] } else { "loai $dt" }
    Skip "O $NewDownloadsDrive la $label, rut khoi may se lam Explorer liet, giu Downloads nhu cu."
}
if ([string]::IsNullOrWhiteSpace([string]$dsk.VolumeName)) {
    Skip "O $NewDownloadsDrive chua duoc format, giu Downloads nhu cu."
}

New-Item -ItemType Directory -Path $NewDownloadsPath -Force | Out-Null
if (-not (Test-Path -LiteralPath $NewDownloadsPath)) {
    Skip "Khong tao duoc thu muc $NewDownloadsPath, giu Downloads nhu cu."
}

$cur = [string]((Get-ItemProperty -LiteralPath $RegistryPath).PSObject.Properties[$ValueName].Value)
if ($cur -eq $NewDownloadsPath) {
    Write-Host "[DA-XONG] Downloads da tro san toi $NewDownloadsPath." -ForegroundColor Green
    exit 0
}

Set-ItemProperty -Path $RegistryPath -Name $ValueName -Value $NewDownloadsPath -Type ExpandString
$chk = [string]((Get-ItemProperty -LiteralPath $RegistryPath).PSObject.Properties[$ValueName].Value)
if ($chk -ne $NewDownloadsPath) {
    if ($cur) {
        Set-ItemProperty -Path $RegistryPath -Name $ValueName -Value $cur -Type ExpandString
    } else {
        Remove-ItemProperty -LiteralPath $RegistryPath -Name $ValueName -Force
    }
    $shown = if ($chk) { $chk } else { '(trong)' }
    Skip "Viet registry bi sai $shown, da hoi lai Downloads ve nhu cu."
}

Out-File -FilePath $DesktopIniPath -InputObject $DesktopIniContent -Encoding Unicode -Force
Set-ItemProperty -Path $DesktopIniPath -Name Attributes -Value ([System.IO.FileAttributes]::Hidden + [System.IO.FileAttributes]::System)
Set-ItemProperty -Path $NewDownloadsPath -Name Attributes -Value ([System.IO.FileAttributes]::ReadOnly)

Write-Host "[OK] Da di chuyển thư mục Downloads sang $NewDownloadsPath, KHOI DONG LAI de co hieu luc!" -ForegroundColor Yellow
exit 0
