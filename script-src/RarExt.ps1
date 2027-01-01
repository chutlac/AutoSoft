# Dang ky menu chuong phai Windows 11 cho WinRAR sau khi cai /S.
# WinRAR 7 khong tu dang ky packaged shell extension, nen can buoc nay.
param([int]$WaitSec = 30)

$ErrorActionPreference = 'SilentlyContinue'
if ([Environment]::OSVersion.Version.Build -lt 22000) { exit 0 }

$dir = Join-Path $env:ProgramFiles 'WinRAR'
$installer = Join-Path $dir 'RarExtInstaller.exe'
$msix = Join-Path $dir 'RarExtPackage.msix'

function Test-RarExt {
    $pkgs = @(Get-AppxPackage)
    if (-not $pkgs) { $pkgs = @() }
    try { $pkgs += @(Get-AppxPackage -AllUsers) } catch { }
    return [bool]($pkgs | Where-Object { $_.Name -like '*WinRAR*' })
}

$deadline = (Get-Date).AddSeconds($WaitSec)
while (-not (Test-Path $installer) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 500 }

if (Test-RarExt) { exit 0 }

if (Test-Path $installer) {
    $p = Start-Process -FilePath $installer -WorkingDirectory $dir -PassThru -WindowStyle Hidden
    if ($p) {
        $null = $p.WaitForExit(60000)
        if (-not $p.HasExited) { $p.Kill() }
    }
}

if (-not (Test-RarExt) -and (Test-Path $msix)) { Add-AppxPackage -Path $msix | Out-Null }

if (Test-RarExt) { 'RAR-EXT: OK' } else { 'RAR-EXT: THAT BAI - menu moi Win11 van chua co WinRAR' }
exit 0
