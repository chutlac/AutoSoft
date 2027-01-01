# Quet phan mem theo may dang chay, khong dung danh sach ten co dinh.
# Chi DOC va phan loai; RemoveBloatware.ps1 moi tiep hanh go theo plan.

$script:SysCritical = 'Microsoft\.NET\.Native|Microsoft\.VCLibs|Microsoft\.UI\.Xaml|Microsoft\.WindowsAppRuntime|Microsoft\.Windows\.AppRuntime|Microsoft\.Services\.Store|Microsoft\.StorePurchaseApp|Microsoft\.AppInstaller|Microsoft\.DirectX|Microsoft\.Designtools|Microsoft\.NetFX|Microsoft\.ASPNet|MicrosoftWindows\.Client\.|MicrosoftWindows\.Filter\.|MicrosoftWindows\.CrossDevice|Microsoft\.Windows\.ShellExperienceHost|Microsoft\.Windows\.StartMenuExperienceHost|Microsoft\.Windows\.Search|Microsoft\.Windows\.SecHealthUI|Microsoft\.Windows\.CloudExperienceHost|Microsoft\.AAD\.BrokerPlugin|Microsoft\.Windows\.BioEnrollment|Microsoft\.Windows\.OOBE|Microsoft\.Windows\.PrintDialog|Microsoft\.Windows\.XGpuEjectDialog|Microsoft\.Windows\.SecureAssessmentBrowser|Microsoft\.Windows\.ParentalControls|Microsoft\.Windows\.Narrator|Microsoft\.Windows\.CapturePicker|Microsoft\.Windows\.Speech|Microsoft\.Windows\.Location|windows\.immersivecontrolpanel|Microsoft\.XboxIdentityProvider|Microsoft\.XboxGameCallableUI|Microsoft\.Windows\.Pinning|Microsoft\.AccountControl|Microsoft\.Windows\.Store'

# App Microsoft ban theo ban Win / quen thuoc / tai khoan -> coi la rac
$script:MsJunk = 'Microsoft\.3DBuilder|Microsoft\.Microsoft3DViewer|Microsoft\.Paint3D|Microsoft\.MSPaint|Microsoft\.MinecraftUWP|Microsoft\.SkypeApp|Microsoft\.GetHelp|Microsoft\.Getstarted|Microsoft\.MicrosoftOfficeHub|Microsoft\.People$|Microsoft\.WindowsMaps|Microsoft\.MixedReality\.Portal|Microsoft\.OneConnect|Microsoft\.Todos|Microsoft\.WindowsFeedbackHub|Microsoft\.MicrosoftFamilyFeatures|Microsoft\.PowerAutomateDesktop|Microsoft\.MicrosoftSolitaireCollection|Microsoft\.BingNews|Microsoft\.BingWeather|Microsoft\.BingSearch|Microsoft\.YourPhone|Microsoft\.MobilePlans|Microsoft\.Health|Microsoft\.Clipchamp|Microsoft\.MicrosoftStickyNotes|Microsoft\.MicrosoftPay|Microsoft\.Wallet'

# Hang tieu dung / game trieu dang san Windows, nhan theo publisher
$script:ConsumerPublisher = 'king\.com|gameloft|disney|playrix|miniclip|wilddance|ea games|electronic arts|activision|zynga|supercell|facebook|instagram|netflix|spotify|bytedance|tiktok|snap inc|telegram|whatsapp|linkedin|amazon|ebay|hulu|pandora|duolingo|twitch|mcafee|symantec|avast|norton|perion|ask network|candycrush|bubblewitch|marchofempires|magic ?kingdoms|wordfeud'

# May cu AutoSoft cai 2 app nay -> don khi thay
$script:ReplacedApps = 'nanazip|pdfx|pdf.?xchange|pdf.?x ?change'

# Win32: chi tu go khi thuoc nhom dung thu / rac dien hinh
$script:Win32Junk = 'mcafee|norton|symantec|avast|avg (anti|internet)|bitsummit|trend micro|kaspersky|panda security|eset .{0,10}trial|360 total|iobit|glarysoft|perion|pc.?doctor|pc.?cleaner|ccleaner|driver.?(booster|doctor|max|easy|hub)|supportassist|dell (digital delivery|support)|hp (jumpstart|utility|registration)|lenovo (app store|companion|utility)|asus (update|live update|giftbox)|wildtangent|coolutils|mybrowser|speed test|candy crush|bubble witch|marchofempires|magic kingdoms|trial version'

# Win32 khong bao gio cham vung
$script:Win32Never = 'redistributable|runtime|visual c\+\+|directx|dotnet|\.net sdk|windows sdk|driver|graphics|chipset|audio|bluetooth|wifi|wi-fi|firmware|keyboard|mouse|touchpad|card reader|mainboard|antimalware|windows defender|msvcrt|ucrt|vcredist|assembly|update for windows|service pack|language pack|motherboard'

# Nhung thu AutoSoft tu cai -> tuyet doi giu
$script:OurApps = 'zalo|google chrome|chromium|microsoft edge|foxit|winrar|unikey|ultraviewer|teamviewer|anydesk|k-lite|klite codec|vlc media|wps office|microsoft office|microsoft 365|office home'

$script:VendorStop = 'computer|computacion|incorporated|corporation|company|limited|technologies|technology|solutions|systems|system|international|group|series|driver|drivers|standard|default|inbox|in-box|microsoft|windows|window|version|number|with|and|for|the|co|inc|ltd|corp|semi|type|model|generic|built|compatible|software|electronics|digital|mobile|network|products|holding|cooperatie|kaber|manufacturing|disk|display|host|hubs|hub|keyboard|keyboards|monitor|storage|devices|device|controller|controls|express|ata|sata|xhci|usb|pci|ide|acpi|port|ports|base|board|bus|root|enumerated|definition|enhanced|audio|video|common|serial|parallel|high|consumer|infra|management|manager|tools|tool|core|raid|nvme|sd|card|sound|real|tek|drive|drives|ahci|chipset|controller|adapter|adapters|serial|ata|atapi|scsi|ide|universal|guest|virtual|hint|remap|legacy|compatibility|computers|types|type|pen|assist|assistant|control|controls|service|services|agent|client|component|components|extensions|experience'

$script:WordSplit = '[^A-Za-z0-9.+]+|(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])'

# Lay thuong hieu tu chuoi nha cung ung phan cung: chi lay tu dau tien du dai
function Get-HardwareVendorToken {
    $tokens = @()
    $vendors = @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue | Select-Object -ExpandProperty DriverProviderName -ErrorAction SilentlyContinue)
    $vendors += @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Manufacturer -ErrorAction SilentlyContinue)
    $vendors += @(Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Manufacturer -ErrorAction SilentlyContinue)
    foreach ($v in $vendors) {
        if (-not $v) { continue }
        foreach ($w in [regex]::Split("$v", $script:WordSplit)) {
            if ($w.Length -lt 4 -or $w -match '^[0-9.]+$') { continue }
            if ($w -match "^(?i)($($script:VendorStop))$") { continue }
            $tokens += $w.ToLowerInvariant()
            break
        }
    }
    return , @($tokens | Sort-Object -Unique)
}

function Get-LocalKeepToken {
    param([string]$UsbRoot)
    $tokens = @()
    if (-not $UsbRoot) { return , $tokens }
    $file = Join-Path $UsbRoot 'keep.local.txt'
    if (-not (Test-Path $file)) { return , $tokens }
    foreach ($line in (Get-Content $file -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        $t = "$line".Trim()
        if ($t -and -not $t.StartsWith('#')) { $tokens += $t.ToLowerInvariant() }
    }
    return , @($tokens | Sort-Object -Unique)
}

function Scan-Bloat {
    param([string]$UsbRoot = '')

    $hw = Get-HardwareVendorToken
    $keep = Get-LocalKeepToken -UsbRoot $UsbRoot

    $items = @()
    $heldHeThong = @()
    $heldPhanCung = @()
    $heldGiuCuaBan = @()
    $heldAutoSoft = @()
    $heldKhongXacDinh = @()

    # Brand name thuong nam chen giua ten goi cua app OEM (B9ECED6F.ASUSPCAssistant),
    # nen phai so khop chuoi con; app Microsoft khong duoc lam "rac che" bang ly do phan cung.
    $testHw = {
        param($a, $b)
        $la = ("$a").ToLowerInvariant()
        $lb = ("$b").ToLowerInvariant()
        if ($lb -match '(?i)^cn=?(microsoft(\s+corporation)?|windows\s+operating\s+system)(,|$)') { return $false }
        foreach ($t in $hw) {
            if ($la.Contains($t) -or $lb.Contains($t)) { return $true }
        }
        return $false
    }
    $testKeep = {
        param($a, $b)
        foreach ($k in $keep) {
            if (-not $k) { continue }
            if (("$a").ToLowerInvariant().Contains($k) -or ("$b").ToLowerInvariant().Contains($k)) { return $true }
        }
        return $false
    }

    # ---------- Appx / Store ----------
    $pkgs = @(Get-AppxPackage -ErrorAction SilentlyContinue)
    try { $pkgs += @(Get-AppxPackage -AllUsers -ErrorAction Stop) } catch { }
    foreach ($pkg in $pkgs) {
        $n = "$($pkg.Name)"
        $p = "$($pkg.Publisher)"
        if (-not $n) { continue }
        if ($n -match '(?i)' + $script:ReplacedApps) {
            $items += [pscustomobject]@{ Kind = 'APPX'; Target = $n; Label = $n; Reason = 'App da thay the' }; continue
        }
        if (& $testKeep $n $p) { $heldGiuCuaBan += $n; continue }
        if ($n -match '(?i)' + $script:SysCritical) { $heldHeThong += $n; continue }
        if ($n -match '(?i)' + $script:OurApps) { $heldAutoSoft += $n; continue }
        if (& $testHw $n $p) { $heldPhanCung += $n; continue }
        if (($n -match '(?i)' + $script:MsJunk) -or (($n + ' ' + $p) -match '(?i)' + $script:ConsumerPublisher)) {
            $items += [pscustomobject]@{ Kind = 'APPX'; Target = $n; Label = $n; Reason = 'Ung dung Quang cao' }
        } else {
            $heldKhongXacDinh += $n
        }
    }

    # ---------- Win32 ----------
    $roots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($r in $roots) {
        foreach ($k in (Get-ItemProperty $r -ErrorAction SilentlyContinue)) {
            $n = "$($k.DisplayName)".Trim()
            if (-not $n -or $k.SystemComponent -eq 1) { continue }
            $p = "$($k.Publisher)"
            if ($n -match '(?i)' + $script:ReplacedApps) {
                $items += [pscustomobject]@{ Kind = 'WIN32'; Target = "$($k.PSPath)"; Label = $n; Reason = 'App da thay the' }; continue
            }
            if (& $testKeep $n $p) { $heldGiuCuaBan += $n; continue }
            if ($n -match '(?i)' + $script:OurApps) { $heldAutoSoft += $n; continue }
            if (($n -match '(?i)' + $script:Win32Never) -or ($p -match '(?i)' + $script:Win32Never)) { $heldHeThong += $n; continue }
            if (($n -match '(?i)' + $script:Win32Junk) -or ($p -match '(?i)' + $script:Win32Junk)) {
                $items += [pscustomobject]@{ Kind = 'WIN32'; Target = "$($k.PSPath)"; Label = $n; Reason = 'Rac dien hinh' }
            } elseif (& $testHw $n $p) {
                $heldPhanCung += $n
            } elseif ($p -notmatch '(?i)microsoft') {
                $heldKhongXacDinh += $n
            }
        }
    }

    return [pscustomobject]@{
        Items = @($items | Sort-Object -Property Kind, Label -Unique)
        Held  = [pscustomobject]@{
            HeThong      = @($heldHeThong | Sort-Object -Unique)
            PhanCung     = @($heldPhanCung | Sort-Object -Unique)
            GiuCuaBan    = @($heldGiuCuaBan | Sort-Object -Unique)
            AutoSoftCai  = @($heldAutoSoft | Sort-Object -Unique)
            KhongXacDinh = @($heldKhongXacDinh | Sort-Object -Unique)
        }
    }
}
