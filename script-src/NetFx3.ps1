$ErrorActionPreference = 'SilentlyContinue'
$LogFile = Join-Path $env:TEMP 'AutoSoft-netfx3.log'
$RcFile = Join-Path $env:TEMP 'AutoSoft-netfx3.rc'

function Done($code) {
    Set-Content -LiteralPath $RcFile -Value $code -Encoding ASCII
    exit $code
}

function Write-NetFxLog($msg) {
    ('[{0}] {1}' -f (Get-Date -Format 'dd-MM HH:mm:ss'), $msg) | Add-Content -LiteralPath $LogFile -Encoding UTF8
}

function Get-NetFx3State {
    $feature = Get-WindowsOptionalFeature -Online -FeatureName 'NetFx3'
    if ($feature) { return [string]$feature.State }
    return 'Unknown'
}

$state = Get-NetFx3State
Write-NetFxLog ("trang thai: $state")
if ($state -eq 'Enabled') { Done 0 }

$build = [Environment]::OSVersion.Version.Build
$want = if ($build -ge 22000) { 'win11' } else { 'win10' }

$roots = @($args)
if ($PSScriptRoot) { $roots += (Join-Path (Split-Path $PSScriptRoot -Parent) 'Tools\NetFx3') }

$found = @()
foreach ($root in $roots) {
    if ([string]::IsNullOrWhiteSpace($root)) { continue }
    if (-not (Test-Path -LiteralPath $root)) { continue }
    $sub = Join-Path $root $want
    if (Test-Path -LiteralPath $sub) {
        $found += @(Get-ChildItem -LiteralPath $sub -Recurse -File -Filter 'microsoft-windows-netfx3-ondemand-package*.cab' | ForEach-Object { $_.FullName })
    }
    $found += @(Get-ChildItem -LiteralPath $root -Recurse -File -Filter 'microsoft-windows-netfx3-ondemand-package*.cab' |
        Where-Object { $_.FullName -notmatch '(?i)\\win(10|11)\\' } | ForEach-Object { $_.FullName })
}
$cabs = @($found | Select-Object -Unique)
Write-NetFxLog ("windows build $build -> lay cab cho $want, so cab tim thay: $($cabs.Count)")
if ($cabs.Count -eq 0) {
    Write-NetFxLog "khong co cab cho Windows nay, thu muc can tim la Tools\NetFx3\$want"
    Done 2
}

$work = 'C:\AutoSoft-NetFx3'
if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
New-Item -ItemType Directory -Force -Path $work | Out-Null

$dism = Join-Path $env:SystemRoot 'System32\Dism.exe'
$index = 0
foreach ($cab in $cabs) {
    $index++
    $srcDir = Join-Path $work "src$index"
    New-Item -ItemType Directory -Force -Path $srcDir | Out-Null
    Copy-Item -LiteralPath $cab -Destination $srcDir -Force
    if (-not (Test-Path -LiteralPath (Join-Path $srcDir (Split-Path $cab -Leaf)))) {
        Write-NetFxLog "khong copy duoc: $cab"
        continue
    }
    $dismArgs = @('/online', '/enable-feature', '/featurename:NetFx3', '/All', '/LimitAccess', "/Source:$srcDir")
    $proc = Start-Process -FilePath $dism -ArgumentList $dismArgs -Wait -PassThru -NoNewWindow
    Write-NetFxLog ("source=$srcDir dism exit=$($proc.ExitCode)")
    $state = Get-NetFx3State
    Write-NetFxLog ("trang thai sau DISM: $state")
    if ($state -eq 'Enabled') {
        Remove-Item -LiteralPath $work -Recurse -Force
        Write-NetFxLog 'OK offline, khong dung den mang'
        Done 0
    }
}

Remove-Item -LiteralPath $work -Recurse -Force
Write-NetFxLog 'DISM offline khong bat duoc NetFx3'
Done 1
