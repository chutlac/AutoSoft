param([string]$Src = 'script-src', [string]$Out = 'soft\Soft\Script.zip', [switch]$Apply)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$srcFull = (Resolve-Path $Src).Path
$files = @(Get-ChildItem $srcFull -File)
if ($files.Count -eq 0) { throw "khong co file nguon trong $Src" }
$tmp = Join-Path $env:TEMP ('autosoft-script-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.zip')
if (Test-Path $tmp) { Remove-Item $tmp -Force }
$fs = [IO.File]::Open($tmp, [IO.FileMode]::CreateNew)
$z = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
foreach ($f in $files) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $f.FullName, $f.Name) }
$z.Dispose()
$fs.Dispose()
$sha = [Security.Cryptography.SHA256]::Create()
$chk = [IO.Compression.ZipFile]::OpenRead($tmp)
$n = $chk.Entries.Count
$bad = 0
foreach ($e in $chk.Entries) {
    $s = $e.Open(); $h1 = [BitConverter]::ToString($sha.ComputeHash($s)).Replace('-', ''); $s.Close()
    $p = Join-Path $srcFull $e.Name
    $f = [IO.File]::OpenRead($p); $h2 = [BitConverter]::ToString($sha.ComputeHash($f)).Replace('-', ''); $f.Close()
    if ($h1 -ne $h2) { Write-Output ("LECH " + $e.Name); $bad++ }
}
$chk.Dispose()
Write-Output ("entries=" + $n + " nguon=" + $files.Count + " doiChieuLoi=" + $bad + " kichThuoc=" + (Get-Item $tmp).Length)
if ($bad -gt 0 -or $n -ne $files.Count) { Remove-Item $tmp -Force; throw "zip khong khop nguon, khong ghi de" }
if ($Apply) {
    Copy-Item $tmp (Join-Path (Get-Location) $Out) -Force
    Remove-Item $tmp -Force
    Write-Output ("da ghi " + $Out)
} else {
    Write-Output ("dry-run: " + $tmp)
    Write-Output ("chay -Apply de ghi de " + $Out)
}
