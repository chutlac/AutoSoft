param(
    [string]$AppDir = 'C:\Windows\Soft\App',
    [string]$TargetDir = 'C:\Program Files\UniKey',
    [string]$LnkDir = ''
)

$ErrorActionPreference = 'SilentlyContinue'

$src = Join-Path $AppDir 'unikey\UniKeyNT.exe'
if (-not (Test-Path -LiteralPath $src)) { exit 3 }

$dst = Join-Path $TargetDir 'UniKeyNT.exe'
if (-not (Test-Path -LiteralPath $dst)) {
    New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
    Copy-Item -LiteralPath $src -Destination $dst -Force
}
if (-not (Test-Path -LiteralPath $dst)) { exit 4 }

if (-not $LnkDir) { $LnkDir = [Environment]::GetFolderPath('Desktop') }
$sh = New-Object -ComObject WScript.Shell
$lnk = $sh.CreateShortcut((Join-Path $LnkDir 'UniKey.lnk'))
$lnk.TargetPath = $dst
$lnk.WorkingDirectory = $TargetDir
$lnk.Save()
if (-not (Test-Path -LiteralPath (Join-Path $LnkDir 'UniKey.lnk'))) { exit 5 }

$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Set-ItemProperty -Path $run -Name 'UniKey' -Value ('"' + $dst + '"')
if (-not (Get-ItemProperty -Path $run -Name 'UniKey' -ErrorAction SilentlyContinue)) { exit 6 }

$cfg = 'HKCU:\Software\PkLong\UniKey'
if (-not (Test-Path -LiteralPath $cfg)) { New-Item -Path $cfg -Force | Out-Null }
if (Test-Path -LiteralPath $cfg) {
    $have = @((Get-Item -LiteralPath $cfg).GetValueNames())
    $mac = Join-Path $TargetDir 'ukmacro.txt'
    $def = [ordered]@{
        InputMethod = 5; ShowDlg = 0; CodeTable = 0; Vietnamese = 0; SwitchKey = 0; FreeMarking = 1
        ModernStyle = 0; VietGUI = 1; InConvCharset = 0; OutConvCharset = 1; ClipboardConvert = 1
        MacroEnabled = 0; AutoNonVnRestore = 1; UseUnicodeClipboard = 0; AlwaysMacro = 0; UseIME = 0
        SpellCheckEnabled = 1; AutoUpdate = 1; Notification = 0; AutoUpcaseMacro = 1; SoundOnSwitch = 1
        PerAppMode = 0
    }
    foreach ($n in $def.Keys) {
        if ($have -notcontains $n) { New-ItemProperty -LiteralPath $cfg -Name $n -Value $def[$n] -PropertyType DWord -Force | Out-Null }
    }
    if ($have -notcontains 'MacroPath') { New-ItemProperty -LiteralPath $cfg -Name 'MacroPath' -Value $mac -PropertyType String -Force | Out-Null }
}

exit 0
