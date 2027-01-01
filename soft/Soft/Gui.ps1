param(
    [string]$RunDir = 'C:\Windows\Soft',
    [string]$UsbRoot = '',
    [int]$Sim = 0,
    [int]$SkipCopy = 0
)

$ErrorActionPreference = 'Stop'
trap {
    $_ | Out-File -FilePath (Join-Path $env:TEMP 'AutoSoft-gui.err') -Encoding UTF8
    $launcher = Join-Path $UsbRoot 'AutoSoft.bat'
    if ($UsbRoot -and (Test-Path -LiteralPath $launcher)) {
        Start-Process cmd.exe -ArgumentList @('/c', $launcher, '/console') | Out-Null
    }
    break
}
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml

$batPath = Join-Path $RunDir 'AutoSoft_Script.bat'
$scriptDir = Join-Path $RunDir 'Script'
$logPath = Join-Path $RunDir 'AutoSoft.log'

if (-not $UsbRoot) {
    $guess = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    if (Test-Path -LiteralPath (Join-Path $guess 'soft\Soft')) { $UsbRoot = $guess + '\' }
}
if ($UsbRoot) {
    try { $UsbRoot = [System.IO.Path]::GetFullPath($UsbRoot.TrimEnd('"')) } catch { }
    if ($UsbRoot -notmatch '[\\/]$') { $UsbRoot = $UsbRoot + '\' }
}
$kitSrc = ''
if ($UsbRoot) { $kitSrc = Join-Path $UsbRoot 'soft\Soft' }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin -and -not $Sim) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"",
        '-RunDir', "`"$RunDir`"", '-UsbRoot', "`"$($UsbRoot.TrimEnd('\'))`"", '-SkipCopy', [string]$SkipCopy)
    exit
}

$steps = @(
    @('w32time', 'Đồng bộ giờ Windows'),
    @('bitlocker', 'Tắt BitLocker'),
    @('unikey', 'Gõ tiếng Việt UniKey'),
    @('wps', 'WPS Office'),
    @('zalo', 'Zalo'),
    @('chrome', 'Google Chrome'),
    @('ultraviewer', 'UltraViewer'),
    @('codec', 'Codec / trình giải mã'),
    @('winrar', 'WinRAR'),
    @('foxit', 'Foxit Reader'),
    @('fontfull', 'Bộ font đầy đủ'),
    @('bloat', 'Dọn ứng dụng rác'),
    @('netfx', '.NET Framework 3.5'),
    @('rar', 'Gán mở file RAR'),
    @('findedge', 'Kiểm tra Edge'),
    @('findzalo', 'Kiểm tra Zalo'),
    @('findchrome', 'Kiểm tra Chrome'),
    @('tray', 'Icon khay hệ thống')
)

$theme = @{
    ok   = @{ bg = '#14291C'; fg = '#3ECF7E'; txt = 'xong' }
    skip = @{ bg = '#2A2214'; fg = '#E0A83C'; txt = 'bỏ qua' }
    warn = @{ bg = '#2A2214'; fg = '#E0A83C'; txt = 'khởi động lại' }
    slow = @{ bg = '#2A2214'; fg = '#E0A83C'; txt = 'chậm' }
    fail = @{ bg = '#2C1719'; fg = '#F0606A'; txt = 'lỗi' }
    wait = @{ bg = '#171C23'; fg = '#6F7C8C'; txt = 'chờ' }
}

$brushes = @{}
function B([string]$hex) {
    if (-not $brushes.ContainsKey($hex)) {
        $c = [System.Windows.Media.ColorConverter]::ConvertFromString($hex)
        $brushes[$hex] = [System.Windows.Media.SolidColorBrush]::new($c)
    }
    return $brushes[$hex]
}

$windowXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AutoSoft" Width="610" Height="262" WindowStartupLocation="CenterScreen"
        ResizeMode="CanMinimize" Background="#0E1116" FontFamily="Segoe UI" UseLayoutRounding="True">
  <Window.Resources>
    <ControlTemplate x:Key="thumbTpl" TargetType="Thumb">
      <Border CornerRadius="4" Margin="2" Background="#3A4655" />
    </ControlTemplate>
    <ControlTemplate x:Key="pageTpl" TargetType="RepeatButton">
      <Border Background="Transparent" />
    </ControlTemplate>
    <ControlTemplate x:Key="sbV" TargetType="ScrollBar">
      <Border Background="#171C23" CornerRadius="5">
        <Track x:Name="PART_Track" IsDirectionReversed="True">
          <Track.Thumb>
            <Thumb Template="{StaticResource thumbTpl}" />
          </Track.Thumb>
          <Track.DecreaseRepeatButton>
            <RepeatButton Command="ScrollBar.PageUpCommand" Focusable="False" Template="{StaticResource pageTpl}" />
          </Track.DecreaseRepeatButton>
          <Track.IncreaseRepeatButton>
            <RepeatButton Command="ScrollBar.PageDownCommand" Focusable="False" Template="{StaticResource pageTpl}" />
          </Track.IncreaseRepeatButton>
        </Track>
      </Border>
    </ControlTemplate>
    <ControlTemplate x:Key="sbH" TargetType="ScrollBar">
      <Border Background="#171C23" CornerRadius="5">
        <Track x:Name="PART_Track">
          <Track.Thumb>
            <Thumb Template="{StaticResource thumbTpl}" />
          </Track.Thumb>
          <Track.DecreaseRepeatButton>
            <RepeatButton Command="ScrollBar.PageLeftCommand" Focusable="False" Template="{StaticResource pageTpl}" />
          </Track.DecreaseRepeatButton>
          <Track.IncreaseRepeatButton>
            <RepeatButton Command="ScrollBar.PageRightCommand" Focusable="False" Template="{StaticResource pageTpl}" />
          </Track.IncreaseRepeatButton>
        </Track>
      </Border>
    </ControlTemplate>
    <Style TargetType="ScrollBar">
      <Setter Property="Background" Value="#171C23" />
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Vertical">
          <Setter Property="Width" Value="10" />
          <Setter Property="MinWidth" Value="10" />
          <Setter Property="Template" Value="{StaticResource sbV}" />
        </Trigger>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Height" Value="10" />
          <Setter Property="MinHeight" Value="10" />
          <Setter Property="Template" Value="{StaticResource sbH}" />
        </Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>
  <Grid Margin="20,16,20,14">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <Grid Grid.Row="0" Margin="0,0,0,14">
      <StackPanel>
        <TextBlock Text="AUTOSOFT" FontSize="21" FontWeight="SemiBold" Foreground="#E9EFF7" />
        <TextBlock x:Name="subtitle" Text="" FontSize="11.5" Foreground="#7C8899" Margin="0,1,0,0" />
      </StackPanel>
      <Border x:Name="headPill" CornerRadius="12" Background="#171C23" Padding="10,4" HorizontalAlignment="Right" VerticalAlignment="Top">
        <TextBlock x:Name="headPillText" Text="sẵn sàng" FontSize="11.5" Foreground="#8C99A9" />
      </Border>
    </Grid>

    <Grid x:Name="paneRun" Grid.Row="1" Grid.RowSpan="2" Visibility="Collapsed">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>
      <StackPanel Orientation="Horizontal">
        <TextBlock x:Name="bigCount" Text="0 / 18" FontSize="17" FontWeight="SemiBold" Foreground="#E9EFF7" />
        <TextBlock x:Name="elapsed" Text="0:00" FontSize="12" Foreground="#7C8899" Margin="10,4,0,0" />
      </StackPanel>
      <Border x:Name="barTrack" Grid.Row="1" Height="6" CornerRadius="3" Background="#171C23" Margin="0,10,0,0">
        <Border x:Name="barFill" Height="6" CornerRadius="3" HorizontalAlignment="Left" Background="#4F8DFA" Width="0" />
      </Border>
    </Grid>

    <StackPanel x:Name="paneCopy" Grid.Row="2">
      <TextBlock Text="Chép bộ cài vào máy" FontSize="14" Foreground="#E9EFF7" />
      <TextBlock x:Name="copyNote" Text="Đang kiểm tra dung lượng..." FontSize="11.5" Foreground="#7C8899"
                 Margin="0,3,0,0" TextWrapping="Wrap" />
      <Border x:Name="copyTrack" Height="6" CornerRadius="3" Background="#171C23" Margin="0,16,0,0">
        <Border x:Name="copyFill" Height="6" CornerRadius="3" HorizontalAlignment="Left" Background="#4F8DFA" Width="0" />
      </Border>
      <Grid Margin="0,8,0,0">
        <TextBlock x:Name="copySize" Text="" FontSize="11.5" Foreground="#8C99A9" />
        <TextBlock x:Name="copyFile" Text="" FontSize="11.5" Foreground="#6F7C8C" HorizontalAlignment="Right"
                   TextTrimming="CharacterEllipsis" MaxWidth="300" />
      </Grid>
    </StackPanel>

    <StackPanel x:Name="panePick" Grid.Row="2" Visibility="Collapsed">
      <Border x:Name="cardPart" Background="#151A21" CornerRadius="8" Padding="14,12" Margin="0,0,0,10" Cursor="Hand">
        <StackPanel Orientation="Horizontal">
          <Border x:Name="boxPart" Width="19" Height="19" CornerRadius="5" Background="#0E1116" BorderBrush="#39434F"
                  BorderThickness="1.5" Margin="0,0,12,0">
            <TextBlock x:Name="tickPart" Text="&#x2713;" FontSize="12" FontWeight="Bold" Foreground="#0E1116"
                       HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed" />
          </Border>
          <StackPanel>
            <TextBlock Text="Chia ổ đĩa" FontSize="14" Foreground="#E9EFF7" />
            <TextBlock Text="Tách ổ dữ liệu riêng, chuyển thư mục Downloads" FontSize="11.5" Foreground="#7C8899" Margin="0,2,0,0" />
          </StackPanel>
        </StackPanel>
      </Border>
      <Border x:Name="cardWps" Background="#151A21" CornerRadius="8" Padding="14,12" Margin="0,0,0,16" Cursor="Hand">
        <StackPanel Orientation="Horizontal">
          <Border x:Name="boxWps" Width="19" Height="19" CornerRadius="5" Background="#0E1116" BorderBrush="#39434F"
                  BorderThickness="1.5" Margin="0,0,12,0">
            <TextBlock x:Name="tickWps" Text="&#x2713;" FontSize="12" FontWeight="Bold" Foreground="#0E1116"
                       HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed" />
          </Border>
          <StackPanel>
            <TextBlock Text="Cài WPS Office" FontSize="14" Foreground="#E9EFF7" />
            <TextBlock Text="Bản đã gỡ thành phần tự cập nhật" FontSize="11.5" Foreground="#7C8899" Margin="0,2,0,0" />
          </StackPanel>
        </StackPanel>
      </Border>
      <Button x:Name="btnGo" Content="Bắt đầu cài đặt" Height="42" FontSize="14" FontWeight="SemiBold" IsDefault="True"
              Foreground="#FFFFFF" Background="#4F8DFA" BorderThickness="0" Cursor="Hand" />
      <TextBlock x:Name="pickNote" Text="" FontSize="11.5" Foreground="#E0A83C" Margin="2,10,0,0" TextWrapping="Wrap" />
    </StackPanel>

    <UniformGrid x:Name="stepPanel" Grid.Row="3" Columns="2" Visibility="Collapsed" Margin="0,2,0,0" />

    <Border x:Name="logCard" Grid.Row="4" Background="#12161C" CornerRadius="8" Padding="12,8" Margin="0,12,0,0" Visibility="Collapsed">
      <TextBox x:Name="logBox" IsReadOnly="True" Background="Transparent" BorderThickness="0" Foreground="#93A1B2"
               FontFamily="Consolas" FontSize="11" Height="88" TextWrapping="NoWrap"
               VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto">
        <TextBox.Resources>
          <SolidColorBrush x:Key="{x:Static SystemColors.ControlBrushKey}" Color="#171C23" />
        </TextBox.Resources>
      </TextBox>
    </Border>

    <Grid x:Name="footBar" Grid.Row="5" Margin="0,12,0,0" Visibility="Collapsed">
      <StackPanel Orientation="Horizontal">
        <Button x:Name="btnLog" Content="Mở log" Width="88" Height="30" FontSize="12" Foreground="#C6D2E0"
                Background="#1B212A" BorderBrush="#2C3542" BorderThickness="1" Cursor="Hand" />
        <Button x:Name="btnHide" Content="Thu nhỏ" Width="88" Height="30" FontSize="12" Margin="8,0,0,0"
                Foreground="#C6D2E0" Background="#1B212A" BorderBrush="#2C3542" BorderThickness="1" Cursor="Hand" />
      </StackPanel>
      <TextBlock x:Name="footNote" Text="" FontSize="11.5" Foreground="#6F7C8C" HorizontalAlignment="Right"
                 VerticalAlignment="Center" TextTrimming="CharacterEllipsis" MaxWidth="300" />
    </Grid>
  </Grid>
</Window>
'@

$rowXaml = @'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
      xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
      Height="30" Margin="0,0,10,0">
  <Grid.ColumnDefinitions>
    <ColumnDefinition Width="*"/>
    <ColumnDefinition Width="Auto"/>
  </Grid.ColumnDefinitions>
  <TextBlock x:Name="lbl" VerticalAlignment="Center" FontSize="12.5" Foreground="#D8E2ED"
             TextTrimming="CharacterEllipsis" />
  <Border x:Name="chip" Grid.Column="1" CornerRadius="10" Background="#171C23" Padding="9,2" VerticalAlignment="Center">
    <TextBlock x:Name="chipTxt" Text="chờ" FontSize="11" Foreground="#6F7C8C" />
  </Border>
</Grid>
'@

function Parse-Xaml([string]$text) { return [System.Windows.Markup.XamlReader]::Parse($text) }

$win = Parse-Xaml $windowXaml
$ui = @{}
foreach ($n in 'subtitle', 'headPill', 'headPillText', 'paneCopy', 'copyNote', 'copyTrack', 'copyFill', 'copySize',
        'copyFile', 'panePick', 'paneRun', 'stepPanel', 'bigCount', 'elapsed',
        'barTrack', 'barFill', 'logCard', 'logBox', 'btnGo', 'btnLog', 'btnHide', 'footBar', 'pickNote', 'footNote',
        'cardPart', 'cardWps', 'boxPart', 'boxWps', 'tickPart', 'tickWps') {
    $ui[$n] = $win.FindName($n)
}

$tile = Parse-Xaml @'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Width="32" Height="32" Background="#4F8DFA">
  <TextBlock Text="A" FontFamily="Segoe UI" FontSize="19" FontWeight="Bold" Foreground="#0E1116"
             HorizontalAlignment="Center" VerticalAlignment="Center" />
</Grid>
'@
$iconJob = {
$rtb = [System.Windows.Media.Imaging.RenderTargetBitmap]::new(32, 32, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
$tile.Measure([System.Windows.Size]::new(32, 32))
$tile.Arrange([System.Windows.Rect]::new(0, 0, 32, 32))
$rtb.Render($tile)
$win.Icon = $rtb
}

$pickPart = $false
$pickWps = $false

function Set-Card([string]$key, [bool]$on) {
    if ($on) {
        $ui['box' + $key].BorderBrush = (B '#4F8DFA')
        $ui['box' + $key].Background = (B '#4F8DFA')
        $ui['tick' + $key].Visibility = [System.Windows.Visibility]::Visible
        $ui['card' + $key].Background = (B '#182234')
    } else {
        $ui['box' + $key].BorderBrush = (B '#39434F')
        $ui['box' + $key].Background = (B '#0E1116')
        $ui['tick' + $key].Visibility = [System.Windows.Visibility]::Collapsed
        $ui['card' + $key].Background = (B '#151A21')
    }
}

$ui.cardPart.Add_MouseLeftButtonUp({ $script:pickPart = -not $script:pickPart; Set-Card 'Part' $script:pickPart })
$ui.cardWps.Add_MouseLeftButtonUp({
    if (-not $script:pickWps -and $Sim -eq 0 -and -not (Get-WpsSrc)) {
        $ui.pickNote.Text = 'Không thấy WPSOffice.exe trên USB, không thể bật bước này.'
        return
    }
    $ui.pickNote.Text = ''
    $script:pickWps = -not $script:pickWps
    Set-Card 'Wps' $script:pickWps
})

$rows = @{}
function Add-Row([string]$name, [string]$label) {
    $r = Parse-Xaml $rowXaml
    $lbl = $r.FindName('lbl')
    $lbl.Text = $label
    $rows[$name] = @{
        grid = $r
        chip = $r.FindName('chip')
        txt  = $r.FindName('chipTxt')
    }
    $ui.stepPanel.Children.Add($r) | Out-Null
}

$rowsJob = {
Add-Row 'partition' 'Chia ổ đĩa'
$rows.partition.grid.Visibility = [System.Windows.Visibility]::Collapsed
foreach ($s in $steps) { Add-Row $s[0] $s[1] }
}
$total = $steps.Count

function Set-State([string]$name, [string]$kind, [string]$body) {
    $row = $rows[$name]
    if (-not $row) { return }
    $t = $theme[$kind]
    $row.chip.Background = (B $t.bg)
    $row.txt.Foreground = (B $t.fg)
    $row.txt.Text = $t.txt
    if ($body) { $row.chip.ToolTip = $body }
}

function Classify([string]$body) {
    if ($body -match '(?i)^(bo-qua|khong-co-file)') { return 'skip' }
    if ($body -match '(?i)^rc=0($|-)') { return 'ok' }
    if ($body -match '(?i)^ok($|-)') { return 'ok' }
    if ($body -match '(?i)^rc=3010($|-)') { return 'warn' }
    if ($body -match '(?i)^cham($|-)') { return 'slow' }
    return 'fail'
}

function Read-FirstLine([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try {
        $fs = [System.IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
        $sr = New-Object System.IO.StreamReader($fs)
        $line = $sr.ReadLine()
        $sr.Dispose()
        return $line
    } catch { return $null }
}

function Read-Log([int]$take) {
    if (-not (Test-Path -LiteralPath $logPath)) { return @() }
    try {
        $fs = [System.IO.File]::Open($logPath, 'Open', 'Read', 'ReadWrite')
        $sr = New-Object System.IO.StreamReader($fs)
        $all = New-Object System.Collections.Generic.List[string]
        while (-not $sr.EndOfStream) { $all.Add($sr.ReadLine()) }
        $sr.Dispose()
        $list = @($all)
        if ($script:logStart -gt 0) {
            if ($list.Count -le $script:logStart) { return @() }
            $list = $list[$script:logStart..($list.Count - 1)]
        }
        if ($list.Count -gt $take) { return @($list)[-$take..-1] }
        return $list
    } catch { return @() }
}

$started = $null
$script:sw = $null
$script:batProc = $null
$finishedState = ''
$endTicks = 0
$doneMax = 0
$logStart = 0

function Tick {
    $done = 0
    foreach ($s in $steps) {
        $body = Read-FirstLine (Join-Path $scriptDir ($s[0] + '.done'))
        if ($null -eq $body) { continue }
        $done++
        Set-State $s[0] (Classify $body) $body
    }
    $pbody = Read-FirstLine (Join-Path $scriptDir 'partition.done')
    if ($pbody) {
        if ($pbody -match '(?i)^(loi|khong|that)') { Set-State 'partition' 'fail' $pbody } else { Set-State 'partition' 'ok' $pbody }
    }

    $batGone = ($Sim -gt 0)
    if ($script:batProc) { $batGone = [bool]$script:batProc.HasExited }
    if ($done -gt $script:doneMax) { $script:doneMax = $done }
    $shown = [int]$script:doneMax

    $ui.bigCount.Text = "$shown / $total"
    $track = [int]$ui.barTrack.ActualWidth
    if ($track -lt 10) { $track = 566 }
    $ui.barFill.Width = [int]($track * $shown / $total)

    if ($script:sw) {
        $sec = [int]$script:sw.Elapsed.TotalSeconds
        if ($sec -lt 0) { $sec = 0 }
        $ui.elapsed.Text = '{0}:{1:D2}' -f [math]::Floor($sec / 60), ($sec % 60)
    }

    $tail = Read-Log 60
    if ($tail.Count -gt 0) {
        $text = ($tail -join "`r`n")
        if ($ui.logBox.Text -ne $text) {
            $ui.logBox.Text = $text
            $ui.logBox.ScrollToEnd()
        }
    }

    if (-not $finishedState) {
        $install = Read-FirstLine (Join-Path $scriptDir 'install.done')
        if ($install) {
            $script:finishedState = $install
        } elseif ($Sim -le 0 -and $batGone) {
            if ($shown -ge $total) { $script:finishedState = 'rc=0-da-dot-marker' } else { $script:finishedState = 'thieu-marker' }
        }
    }

    if ($finishedState) {
        if (-not $batGone) {
            if ($ui.headPillText.Text -ne 'đang hoàn tất') {
                $ui.headPillText.Text = 'đang hoàn tất'
                $ui.headPill.Background = (B '#182234')
                $ui.headPillText.Foreground = (B '#7FB2FF')
            }
        } else {
            $thieu = ($finishedState -eq 'thieu-marker')
            if ($thieu -or $finishedState -match '(?i)^rc=0') {
                if ($thieu) {
                    $ui.headPillText.Text = 'lỗi, thiếu marker'
                    $ui.footNote.Text = 'install.done không được ghi ra, xem log phía dưới.'
                } else {
                    $ui.headPillText.Text = 'hoàn tất'
                    $ui.footNote.Text = 'log đã được ghi ra USB'
                }
                $ui.headPill.Background = (B '#14291C')
                $ui.headPillText.Foreground = (B '#3ECF7E')
            } else {
                $ui.headPillText.Text = 'xong, có cảnh báo'
                $ui.headPill.Background = (B '#2A2214')
                $ui.headPillText.Foreground = (B '#E0A83C')
                $ui.footNote.Text = ($finishedState -replace '(?i)^canh-bao\s*', '')
            }
            $ui.barFill.Background = (B '#3ECF7E')
            $ui.barFill.Width = $track
            $script:endTicks++
            if ($endTicks -gt 4) { $timer.Stop() }
        }
    }
}

$simPlan = @(
    @{ at = 1;  n = 'partition';    b = 'O-C=180GB D=DATA 200GB' }
    @{ at = 2;  n = 'w32time';      b = 'rc=0' }
    @{ at = 3;  n = 'bitlocker';    b = 'rc=0' }
    @{ at = 4;  n = 'unikey';       b = 'rc=0' }
    @{ at = 5;  n = 'wps';          b = 'bo-qua' }
    @{ at = 7;  n = 'zalo';         b = 'rc=0' }
    @{ at = 8;  n = 'chrome';       b = 'rc=0' }
    @{ at = 9;  n = 'ultraviewer';  b = 'rc=0' }
    @{ at = 10; n = 'codec';        b = 'rc=19' }
    @{ at = 12; n = 'winrar';       b = 'rc=0' }
    @{ at = 13; n = 'foxit';        b = 'rc=0-lan-2' }
    @{ at = 14; n = 'fontfull';     b = 'rc=0' }
    @{ at = 16; n = 'bloat';        b = 'rc=0' }
    @{ at = 17; n = 'netfx';        b = 'rc=3010' }
    @{ at = 18; n = 'rar';          b = 'rc=0' }
    @{ at = 19; n = 'findedge';     b = 'rc=0' }
    @{ at = 20; n = 'findzalo';     b = 'rc=0' }
    @{ at = 21; n = 'findchrome';   b = 'rc=0' }
    @{ at = 22; n = 'tray';         b = 'rc=0' }
    @{ at = 23; n = 'install';      b = 'canh-bao codec:rc=19 netfx:rc=3010' }
)
$simDone = @()

function Sim-Tick {
    $sec = 0
    if ($script:sw) { $sec = [int]$script:sw.Elapsed.TotalSeconds }
    if (-not (Test-Path -LiteralPath $scriptDir)) { New-Item -ItemType Directory -Path $scriptDir -Force | Out-Null }
    foreach ($p in @($simPlan | Where-Object { $_.at -le $sec -and $simDone -notcontains $_.n })) {
        Set-Content -LiteralPath (Join-Path $scriptDir ($p.n + '.done')) -Value $p.b -Encoding ASCII
        $script:simDone += $p.n
        Add-Content -LiteralPath $logPath -Value ("[{0}]   {1}={2}" -f (Get-Date -Format 'dd/MM/yyyy HH:mm:ss tt'), $p.n, $p.b) -Encoding UTF8
    }
    $n = @($simDone | Where-Object { $_ -ne 'partition' -and $_ -ne 'install' }).Count
    Set-Content -LiteralPath (Join-Path $scriptDir 'install.status') -Value "$n/$total" -Encoding ASCII
}

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(800)
$timer.Add_Tick({ if ($Sim -gt 0) { Sim-Tick }; Tick })

function Start-Flow {
    if ($pickWps -and $Sim -eq 0) {
        $ui.headPillText.Text = 'đang copy WPS'
        $win.Dispatcher.Invoke([Action] { }, [System.Windows.Threading.DispatcherPriority]::Render)
        if (-not (Stage-Wps)) {
            $ui.headPillText.Text = 'sẵn sàng'
            $ui.pickNote.Text = 'Copy WPSOffice.exe từ USB sang máy thất bại.'
            return
        }
    }
    $ui.panePick.Visibility = [System.Windows.Visibility]::Collapsed
    $ui.paneRun.Visibility = [System.Windows.Visibility]::Visible
    $ui.stepPanel.Visibility = [System.Windows.Visibility]::Visible
    $ui.logCard.Visibility = [System.Windows.Visibility]::Visible
    $ui.footBar.Visibility = [System.Windows.Visibility]::Visible
    $win.Height = 600
    $ui.subtitle.Text = '{0} · {1}' -f $(if ($pickPart) { 'chia ổ đĩa' } else { 'giữ ổ đĩa' }), $(if ($pickWps) { 'có WPS Office' } else { 'không WPS' })
    $ui.headPillText.Text = 'đang cài'
    $ui.headPill.Background = (B '#182234')
    $ui.headPillText.Foreground = (B '#7FB2FF')
    if ($pickPart) {
        $rows.partition.grid.Visibility = [System.Windows.Visibility]::Visible
    } else {
        Set-State 'partition' 'skip' 'không chia ổ'
    }
    $script:started = Get-Date
    $script:sw = [System.Diagnostics.Stopwatch]::StartNew()
    if ($Sim -gt 0) {
        New-Item -ItemType Directory -Path $scriptDir -Force | Out-Null
    } else {
        if (Test-Path -LiteralPath $logPath) { $script:logStart = @(Read-Log 100000).Count }
        if (Test-Path -LiteralPath $scriptDir) {
            Remove-Item -LiteralPath (Join-Path $scriptDir 'install.done'), (Join-Path $scriptDir 'install.status') -Force -ErrorAction SilentlyContinue
            $names = @('partition') + @($steps | ForEach-Object { $_[0] })
            foreach ($n in $names) {
                Remove-Item -LiteralPath (Join-Path $scriptDir ($n + '.done')) -Force -ErrorAction SilentlyContinue
            }
        }
        $script:batProc = Start-Process cmd.exe -ArgumentList @('/c', "`"$batPath`"", [string]([int]$pickPart), [string]([int]$pickWps)) `
            -WorkingDirectory $RunDir -WindowStyle Hidden -PassThru
    }
    $timer.Start()
}

function Get-WpsSrc {
    $root = $UsbRoot
    if (-not $root -or -not (Test-Path -LiteralPath (Join-Path $root 'soft\Soft'))) {
        $rootFile = Join-Path $RunDir 'UsbRoot.txt'
        if (Test-Path -LiteralPath $rootFile) {
            $root = (Get-Content -LiteralPath $rootFile -Raw -ErrorAction SilentlyContinue).Trim()
        }
    }
    if (-not $root -or -not (Test-Path -LiteralPath (Join-Path $root 'soft\Soft'))) {
        $found = @(
            [System.IO.DriveInfo]::GetDrives() |
                Where-Object { $_.IsReady -and $_.VolumeLabel -in 'USB-DATA', 'USB-BOOT' } |
                ForEach-Object { $_.RootDirectory.FullName }
        )
        if ($found.Count -eq 0) { return $null }
        $root = $found[0]
    }
    $src = Join-Path $root 'soft\Soft\Tools\WPSOffice.exe'
    if (Test-Path -LiteralPath $src) { return $src }
    return $null
}

function Stage-Wps {
    $src = Get-WpsSrc
    if (-not $src) { return $false }
    $dstDir = Join-Path $RunDir 'Tools'
    if (-not (Test-Path -LiteralPath $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
    Copy-Item -LiteralPath $src -Destination (Join-Path $dstDir 'WPSOffice.exe') -Force
    return (Test-Path -LiteralPath (Join-Path $dstDir 'WPSOffice.exe'))
}

$copyProc = $null
$copyTotal = 0
$copyStarted = $false
$prep = $null
$scout = $null

$scoutBlock = {
    param($box, $srcDir, $dstDir, $zipPath, $sysDrive)
    function Get-Bytes([string]$root, [string]$exclude) {
        $s = [int64]0
        try {
            foreach ($f in [System.IO.Directory]::EnumerateFiles($root, '*', 'AllDirectories')) {
                if ($exclude -and [System.IO.Path]::GetFileName($f) -eq $exclude) { continue }
                try { $s += (New-Object System.IO.FileInfo($f)).Length } catch { }
            }
        } catch { }
        return $s
    }
    $src = Get-Bytes $srcDir 'WPSOffice.exe'
    $unpack = [int64]0
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
        foreach ($e in $z.Entries) { $unpack += $e.Length }
        $z.Dispose()
    } catch { $unpack = $src }
    $box.src = $src
    $box.need = [int64]($src + $unpack + 2GB)
    try { $box.free = (New-Object System.IO.DriveInfo($sysDrive)).AvailableFreeSpace } catch { $box.free = [int64]0 }
    $box.ready = $true
    while (-not $box.done) {
        $box.dst = Get-Bytes $dstDir ''
        Start-Sleep -Milliseconds 400
    }
}

function Start-Scout {
    $box = [hashtable]::Synchronized(@{
        src = [int64]0; need = [int64]0; free = [int64]0; dst = [int64]0
        ready = $false; done = $false
    })
    $script:prep = $box
    $ps = [PowerShell]::Create()
    $ps.AddScript($scoutBlock).AddArgument($box).AddArgument($kitSrc).AddArgument($RunDir) | Out-Null
    $ps.AddArgument((Join-Path $kitSrc 'App.zip')).AddArgument($env:SystemDrive) | Out-Null
    $script:scout = $ps
    $ps.BeginInvoke() | Out-Null
}

function Stop-Scout {
    if ($script:prep) { $script:prep.done = $true }
    if ($script:scout) { try { $script:scout.Dispose() } catch { }; $script:scout = $null }
}

function Show-Pick {
    Stop-Scout
    $ui.paneCopy.Visibility = [System.Windows.Visibility]::Collapsed
    $ui.panePick.Visibility = [System.Windows.Visibility]::Visible
    $script:finishedState = ''
    $script:endTicks = 0
    $script:doneMax = 0
    $script:batProc = $null
    $script:sw = $null
    $ui.headPillText.Text = 'sẵn sàng'
    $ui.headPill.Background = (B '#171C23')
    $ui.headPillText.Foreground = (B '#8C99A9')
    $win.Height = 316
    if (-not (Test-Path -LiteralPath $batPath)) {
        $ui.pickNote.Text = "Không thấy AutoSoft_Script.bat tại $RunDir"
        $ui.btnGo.IsEnabled = $false
    }
}

function Begin-Copy {
    $ui.headPillText.Text = 'đang chép'
    $ui.headPill.Background = (B '#182234')
    $ui.headPillText.Foreground = (B '#7FB2FF')
    $ui.copyNote.Foreground = (B '#7C8899')
    $ui.copyNote.Text = 'Đang kiểm tra bộ cài trên USB...'
    if (-not $kitSrc -or -not (Test-Path -LiteralPath $kitSrc)) {
        $ui.copyNote.Text = 'Không thấy bộ cài trên USB. Cắm USB rồi mở lại AutoSoft.bat.'
        $ui.copyNote.Foreground = (B '#F0606A')
        return
    }
    Start-Scout
    $copyTimer.Start()
}

$copyTimer = New-Object System.Windows.Threading.DispatcherTimer
$copyTimer.Interval = [TimeSpan]::FromMilliseconds(500)
$copyTimer.Add_Tick({
    if (-not $script:prep) { return }
    if (-not $script:prep.ready) { return }
    if (-not $script:copyStarted) {
        if ($script:prep.src -le 0) {
            $ui.copyNote.Text = 'Không thấy bộ cài trên USB. Cắm USB rồi mở lại AutoSoft.bat.'
            $ui.copyNote.Foreground = (B '#F0606A')
            Stop-Scout
            $copyTimer.Stop()
            return
        }
        if ($script:prep.free -lt $script:prep.need) {
            $ui.copyNote.Text = 'Ổ {0} chỉ còn {1} GB, AutoSoft cần tối thiểu {2} GB. Xóa bớt dữ liệu rồi mở lại.' -f `
                $env:SystemDrive, [math]::Floor($script:prep.free / 1GB), [math]::Ceiling($script:prep.need / 1GB)
            $ui.copyNote.Foreground = (B '#F0606A')
            Stop-Scout
            $copyTimer.Stop()
            return
        }
        $script:copyTotal = $script:prep.src
        $ui.copyNote.Text = 'Đang chép từ USB vào {0} · ổ {1} còn {2} GB trống' -f `
            $RunDir, $env:SystemDrive, [math]::Round($script:prep.free / 1GB, 1)
        New-Item -ItemType Directory -Path $RunDir -Force | Out-Null
        $script:copyProc = Start-Process robocopy.exe -WindowStyle Hidden -PassThru -ArgumentList @(
            "`"$kitSrc`"", "`"$RunDir`"", '/E', '/XF', 'WPSOffice.exe',
            '/NFL', '/NDL', '/NJH', '/NJS', '/NC', '/NS', '/NP', '/R:1', '/W:1')
        $script:copyStarted = $true
    }
    $got = $script:prep.dst
    $track = [int]$ui.copyTrack.ActualWidth
    if ($track -lt 10) { $track = 566 }
    if ($script:copyTotal -gt 0) {
        $pct = [math]::Min(100, [int](100 * $got / $script:copyTotal))
        $ui.copyFill.Width = [int]($track * $pct / 100)
        $ui.copySize.Text = '{0} / {1} MB' -f [math]::Round($got / 1MB, 0), [math]::Round($script:copyTotal / 1MB, 0)
        $left = [math]::Max(0, [int](($script:copyTotal - $got) / 1MB))
        $ui.copyFile.Text = "còn lại $left MB"
    }
    if ($copyProc -and $copyProc.HasExited) {
        $copyTimer.Stop()
        Stop-Scout
        if ($copyProc.ExitCode -ge 8) {
            $ui.copyFill.Background = (B '#F0606A')
            $ui.copyNote.Text = "Chép thất bại (mã $($copyProc.ExitCode)). Cắm lại USB rồi mở lại AutoSoft.bat."
            $ui.copyNote.Foreground = (B '#F0606A')
            return
        }
        Set-Content -LiteralPath (Join-Path $RunDir 'UsbRoot.txt') -Value $UsbRoot -Encoding ASCII
        Show-Pick
    }
})

$ui.btnGo.Add_Click({ Start-Flow })
function Find-Log {
    $c = @($logPath)
    if ($UsbRoot) { $c += (Join-Path $UsbRoot 'soft\Log\AutoSoft.log') }
    $c += (Join-Path $env:TEMP 'soft\Log\AutoSoft.log')
    foreach ($p in $c) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }
    return ''
}
$ui.btnLog.Add_Click({
    $f = Find-Log
    if ($f) {
        Start-Process notepad.exe -ArgumentList "`"$f`""
    } else {
        $ui.footNote.Text = 'Không còn file log ở máy hay trên USB.'
    }
})
$ui.btnHide.Add_Click({ $win.WindowState = [System.Windows.WindowState]::Minimized })

$win.Add_Closing({
    param($sender, $e)
    if ($Sim -gt 0) { return }
    $copying = ($script:copyProc -and -not $script:copyProc.HasExited)
    $installing = ($script:started -and -not $script:finishedState)
    if (-not $copying -and -not $installing) { return }
    $msg = if ($copying) { 'AutoSoft đang chép bộ cài vào máy. Ẩn cửa sổ thay vì đóng?' } `
           else { 'Việc cài đặt vẫn đang chạy. Ẩn cửa sổ thay vì đóng?' }
    $r = [System.Windows.MessageBox]::Show($msg, 'AutoSoft',
        [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
    if ($r -eq 'OK') {
        $e.Cancel = $true
        $win.WindowState = [System.Windows.WindowState]::Minimized
    }
})

$bootJob = {
    & $script:rowsJob
    if ($Sim -gt 0) {
        $script:pickPart = $true
        Set-Card 'Part' $true
        Show-Pick
        Start-Flow
    } elseif ($SkipCopy -gt 0) {
        Show-Pick
    } else {
        Begin-Copy
    }
    & $script:iconJob
}
$script:booted = $false
$win.Add_ContentRendered({
    if ($script:booted) { return }
    $script:booted = $true
    try {
        & $script:bootJob
    } catch {
        $_ | Out-File -FilePath (Join-Path $env:TEMP 'AutoSoft-gui.err') -Encoding UTF8
        $launcher = Join-Path $UsbRoot 'AutoSoft.bat'
        if ($UsbRoot -and (Test-Path -LiteralPath $launcher) -and -not $Sim) {
            Start-Process cmd.exe -ArgumentList @('/c', $launcher, '/console') | Out-Null
        }
    }
})

$win.ShowDialog()
