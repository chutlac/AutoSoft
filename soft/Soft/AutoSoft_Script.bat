@echo OFF

chcp 65001 >nul
reg add "HKCU\Console" /v FaceName /t REG_SZ /d "Consolas" /f >nul 2>&1
reg add "HKCU\Console" /v FontFamily /t REG_DWORD /d 54 /f >nul 2>&1
reg add "HKCU\Console" /v CodePage /t REG_DWORD /d 65001 /f >nul 2>&1
setlocal EnableExtensions EnableDelayedExpansion
set "PARTITION=%~1"
set "OFFICE=%~2"
set "params=%*"
if not "%PARTITION%"=="1" set "PARTITION=0"
if not "%OFFICE%"=="1" set "OFFICE=0"

title AUTOSOFT v1.0 by chutlac

cd /d "%~dp0" >nul 2>&1 && (
    if exist "%temp%\getadmin.vbs" del "%temp%\getadmin.vbs" >nul 2>&1
) && fsutil dirty query %systemdrive% >nul 2>&1 || (
    echo Set UAC = CreateObject^("Shell.Application"^) : UAC.ShellExecute "cmd.exe", "/c cd ""%~sdp0"" && ""%~s0"" %params%", "", "runas", 1 > "%temp%\getadmin.vbs"
    "%temp%\getadmin.vbs" >nul 2>&1
    exit /B
)

rem Partition.ps1 co the doi cho D: -> Q: giua chuong trinh, nen log ghi ra
rem thu muc chay roi :CopyLog moi tim duong dan USB thuc tai thoi diem cuoi.
set "LOGD=%~dp0"
set "LOGF=%~dp0AutoSoft.log"
set "SDIR=%~dp0Script"
if exist "%~dp0UsbRoot.txt" set /p USBROOT=<"%~dp0UsbRoot.txt"
call :Log "===== AutoSoft bat dau  PART=%PARTITION%  OFFICE=%OFFICE% ====="

echo.
echo Đang giải nén Script...
echo.
rmdir /s /q "%SDIR%" >nul 2>&1
mkdir "%SDIR%" >nul 2>&1
"%~dp0Tools\chutlac.exe" "%~dp0Script.zip" "%SDIR%" >nul 2>&1
if not exist "%SDIR%\NetFx3.ps1" call :Log "Script.zip: giai nen khong ra file nao"
if not exist "%SDIR%\InstallAll.ps1" call :Log "Script.zip: THIEU InstallAll.ps1"
if not exist "%SDIR%\TrayIcon.ps1" call :Log "Script.zip: THIEU TrayIcon.ps1"
ping 127.0.0.1 -n 2 >nul

call :Progress 10 "Đang cấu hình mạng..."
start "" /min "%~dp0Script\internet.bat" >nul 2>&1

call :Progress 11 "Đang kiểm tra bộ cài..."
call :EnsurePayload

call :Progress 12 "Đang giải nén App..."
rmdir /s /q "%~dp0App" >nul 2>&1
mkdir "%~dp0App" >nul 2>&1
"%~dp0Tools\7z.exe" x "%~dp0App.zip" -o"%~dp0App" -y -aoa >nul 2>&1
set "ZIP_RC=!ERRORLEVEL!"
if not "!ZIP_RC!"=="0" call :Log "App.zip: giai nen tra ma !ZIP_RC!"
for %%F in (FoxitReader.exe WinRAR.exe Zalo.exe Chrome.exe UltraViewer.exe Codec.exe Fontfull.msi unikey\UniKeyNT.exe) do if not exist "%~dp0App\%%F" call :Log "App.zip: THIEU %%F"
rmdir /s /q "%USERPROFILE%\desktop\1-Soft" >nul 2>&1

if "%PARTITION%"=="1" (
    call :Progress 15 "Đang xử lý chia ổ đĩa..."
    del /f /q "%SDIR%\partition.done" >nul 2>&1
    start "Đang xử lý chia ổ đĩa..." /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SDIR%\Partition.ps1"
    call :FixConsole
    rem Chia xong moi cai app: cai app can o D: va can dia con trong
    call :WaitPartition
)

call :Progress 20 "Đang tối ưu Windows..."
reg add HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel /v {20D04FE0-3AEA-1069-A2D8-08002B30309D} /t REG_DWORD /d 0 /f >nul 2>&1
reg add HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\ClassicStartMenu /v {20D04FE0-3AEA-1069-A2D8-08002B30309D} /t REG_DWORD /d 0 /f >nul 2>&1
reg add HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel /v {5399E694-6CE5-4D6C-8FCE-1D8870FDCBA0} /t REG_DWORD /d 0 /f >nul 2>&1
reg add HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\ClassicStartMenu /v {5399E694-6CE5-4D6C-8FCE-1D8870FDCBA0} /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v "TaskbarDa" /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v EnableTransparency /t REG_DWORD /d 0 /f >nul 2>&1
reg add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System /v ConsentPromptBehaviorAdmin /t REG_DWORD /d 0 /f >nul 2>&1
reg add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System /v PromptOnSecureDesktop /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Feeds" /v "ShellFeedsTaskbarViewMode" /t REG_DWORD /d 2 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v "HideSCAMeetNow" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Search" /v SearchboxTaskbarMode /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v EnableTransparency /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power" /v HiberbootEnabled /t REG_DWORD /d 0 /f >nul 2>&1

reg add "HKLM\SOFTWARE\Policies\Microsoft\Dsh" /v AllowNewsAndInterests /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v IsBatteryPercentageEnabled /t REG_DWORD /d 1 /f >nul 2>&1
if exist "%SDIR%\Theme.ps1" start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SDIR%\Theme.ps1" >nul 2>&1

powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_BUTTONS PBUTTONACTION 3 >nul 2>&1
powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_BUTTONS PBUTTONACTION 3 >nul 2>&1
powercfg /S SCHEME_CURRENT >nul 2>&1

call :Progress 25 "Đang cài đặt song song các ứng dụng..."
call :StartInstall
call :WaitInstall
call :LogMarkers
call :FixConsole

call :Progress 88 "Dọn dẹp Temp..."
xcopy "%~dp0Script\clean.bat" "C:\Windows\" /Y >nul 2>&1
schtasks /create /tn "DeleteAuto" /xml "%~dp0Script\DeleteAuto.xml" /f >nul 2>&1

call :Progress 90 "Cấu hình sau cài đặt..."
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run" /v Zalo /t REG_BINARY /d 03000000 /f >nul 2>&1
if not exist "%LOCALAPPDATA%\Programs\Zalo\Zalo.exe" (
    call :Log "Zalo: khong thay app sau cai, chay lai bo cai"
    start "" /min cmd /c ""%~dp0App\Zalo.exe" /ForceInstall /VERYSILENT DESKTOP_SHORTCUT="1" MAKEDEFAULT="1" VIEWINBROWSER="0" LAUNCHCHECKDEFAULT="0" AUTO_UPDATE="2" /passive /norestart /S >nul 2>&1"
)
ping 127.0.0.1 -n 2 >nul

call :Progress 92 "Đang khởi động lại Explorer..."
start "" /wait /min powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Stop-Process -Name explorer -Force" >nul 2>&1
ping 127.0.0.1 -n 5 >nul
call :FixConsole

rem UniKey phai mo SAU khi Explorer da khoi dong lai, neu mo truoc thi icon tray bi Explorer nop dang
if exist "%ProgramFiles%\UniKey\UniKeyNT.exe" (
    tasklist /fi "imagename eq UniKeyNT.exe" /nh 2>nul | findstr /i "UniKeyNT.exe" >nul || start "" "%ProgramFiles%\UniKey\UniKeyNT.exe" >nul 2>&1
) else (
    call :Log "UniKey: khong thay %ProgramFiles%\UniKey\UniKeyNT.exe"
)
ping 127.0.0.1 -n 4 >nul

rem UniKey phai luon hien o khay, OneDrive an sau mui ten; nop sau khi UniKey da chay
if exist "%SDIR%\TrayIcon.ps1" start "" /wait /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SDIR%\TrayIcon.ps1" -WaitSec 12 >nul 2>&1

call :Progress 94 "Đang kiểm tra .NET Framework 3.5..."
call :NetFxCheck

if "%PARTITION%"=="1" (
    call :Progress 96 "Mở Disk Management..."
    start diskmgmt.msc >nul 2>&1
    ping 127.0.0.1 -n 5 >nul
)

if "%OFFICE%"=="1" call :StripWPS
if "%OFFICE%"=="1" call :FirstRunWPS

call :Progress 99
call :WaitMsiexec
call :Log "===== AutoSoft ket thuc ====="
call :CopyLog
cd /d "%SystemRoot%" >nul 2>&1
call :CleanSoft

call :Progress 100
echo.
echo Đã thực hiện xong !
echo.

exit /B

:StartInstall
for %%M in (w32time bitlocker bloat unikey wps zalo chrome ultraviewer codec winrar foxit fontfull netfx rar findedge findzalo findchrome tray) do del /f /q "%SDIR%\%%M.done" >nul 2>&1
del /f /q "%SDIR%\install.done" "%SDIR%\install.status" >nul 2>&1
if not exist "%SDIR%\InstallAll.ps1" (
    call :Log "InstallAll.ps1: khong giai nen duoc, bo qua toan bo giai doan cai app"
    exit /B
)
start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SDIR%\InstallAll.ps1" -AppDir "%~dp0App" -ScriptDir "%SDIR%" -ToolsDir "%~dp0Tools" -Office %OFFICE% -MaxSec 1800
exit /B

:WaitInstall
set /a IW=0

:WaitInstallLoop
if exist "%SDIR%\install.done" goto :WaitInstallEnd
set /a IW+=1
if %IW% geq 1900 (
    call :Log "WaitInstall: qua 31 phut ma InstallAll chua ghi xong marker, tiep tuc cac buoc cuoi"
    exit /B
)
set "IST="
if exist "%SDIR%\install.status" set /p IST=<"%SDIR%\install.status"
set "DN="
set "DT="
for /f "tokens=1,2 delims=/ " %%A in ("!IST!") do (set "DN=%%A" & set "DT=%%B")
set /a IPCT=25
if defined DT ((set /a IPCT=25+DN*65/DT) 2>nul)
if not defined IPCT set "IPCT=25"
if %IPCT% gtr 90 set "IPCT=90"
call :Progress %IPCT% "Đang cài song song...  !IST!"
ping 127.0.0.1 -n 2 >nul
goto WaitInstallLoop

:WaitInstallEnd
set "IBODY="
if exist "%SDIR%\install.done" set /p IBODY=<"%SDIR%\install.done"
call :Log "InstallAll: !IBODY!"
exit /B

:WaitPartition
set /a PW=0

:WaitPartitionLoop
if exist "%SDIR%\partition.done" (
    set "PBODY="
    if exist "%SDIR%\partition.done" set /p PBODY=<"%SDIR%\partition.done"
    call :Log "Partition: !PBODY!"
    exit /B
)
set /a PW+=1
if %PW% geq 150 (
    call :Log "Partition: qua 300 giay chua thay marker, van cai app tiep"
    exit /B
)
set /a PPCT=15+PW/10
if %PPCT% gtr 19 set "PPCT=19"
call :Progress %PPCT% "Đang chia ổ đĩa...  !PW!s"
ping 127.0.0.1 -n 3 >nul
goto WaitPartitionLoop

:LogMarkers
for %%M in (w32time bitlocker unikey wps zalo chrome ultraviewer codec winrar foxit fontfull bloat netfx rar findedge findzalo findchrome tray) do (
    set "MB="
    if exist "%SDIR%\%%M.done" set /p MB=<"%SDIR%\%%M.done"
    if not defined MB set "MB=thieu-marker"
    call :Log "  %%M=!MB!"
)
exit /B

:NetFxCheck
set "NFX="
if exist "%SDIR%\netfx.done" set /p NFX=<"%SDIR%\netfx.done"
if not defined NFX set "NFX=thieu-marker"
if "!NFX!"=="rc=0" exit /B
if "!NFX!"=="rc=2" call :Log "NetFx3: khong co cab dung cho Windows dang chay, bo sung Tools\NetFx3\win10 hoac win11"
call :Log "NetFx3: !NFX! - mo bang Turn Windows features on or off"
start "" optionalfeatures.exe
ping 127.0.0.1 -n 4 >nul
call :FixConsole
exit /B

:EnsurePayload
if not exist "%SDIR%\TaiPayload.ps1" (
    call :Log "TaiPayload: THIEU TaiPayload.ps1"
    exit /B
)
set "TPW=App.zip"
if "%OFFICE%"=="1" set "TPW=all"
start "" /wait /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SDIR%\TaiPayload.ps1" -Want %TPW% -MaxSec 1800 >nul 2>&1
set "TP_RC=!ERRORLEVEL!"
if not "!TP_RC!"=="0" call :Log "TaiPayload: ma !TP_RC - xem AutoSoft-taipayload.log"
call :FixConsole
exit /B

:StripWPS
call :Progress 98 "Đang gỡ thành phần tự cập nhật của WPS..."
start "" /wait /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SDIR%\WpsStrip.ps1" >nul 2>&1
set "WPS_RC=!ERRORLEVEL!"
if "!WPS_RC!"=="0" call :Log "WpsStrip: da xoa wpsupdate + wpscloudsvr + wpscenter"
if not "!WPS_RC!"=="0" call :Log "WpsStrip: con sot file (ma !WPS_RC) - xem AutoSoft-wpsstrip.log"
call :FixConsole
exit /B

:FirstRunWPS
call :Progress 99 "Đang mở WPS và bỏ qua màn hướng dẫn lần đầu..."
if not exist "%SDIR%\WpsFirstRun.ps1" (
    call :Log "WpsFirstRun: THIEU WpsFirstRun.ps1"
    exit /B
)
start "" /wait /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SDIR%\WpsFirstRun.ps1" -WaitSec 180 >nul 2>&1
set "FR_RC=!ERRORLEVEL!"
set "FRMSG="
if "!FR_RC!"=="0" set "FRMSG=mo WPS, khong thay man huong dan"
if "!FR_RC!"=="1" set "FRMSG=da bo qua man hoi khi mo WPS"
if "!FR_RC!"=="2" set "FRMSG=khong tim thay wps.exe"
if not defined FRMSG set "FRMSG=ma !FR_RC! - xem AutoSoft-wpsfirstrun.log"
call :Log "WpsFirstRun: !FRMSG!"
call :FixConsole
exit /B


:Log
if not defined LOGF exit /B
>>"!LOGF!" echo [%DATE% %TIME%] %~1 2>nul
exit /B

:WaitMsiexec
set /a MSI_WAIT=0

:WaitMsiexecLoop
tasklist /fi "imagename eq msiexec.exe" /nh 2>nul | findstr /i "msiexec.exe" >nul
if errorlevel 1 exit /B
set /a MSI_WAIT+=1
if %MSI_WAIT% geq 120 exit /B
ping 127.0.0.1 -n 2 >nul
goto WaitMsiexecLoop

:CopyLog
set "DEST="
if defined USBROOT if exist "!USBROOT!" set "DEST=!USBROOT!"
if defined DEST goto :CopyLogDo

set "PSC=$ErrorActionPreference='SilentlyContinue'; $d=''; $b=''; foreach($v in Get-CimInstance Win32_Volume){ if($v.DriveLetter){ if($v.Label -eq 'USB-DATA'){$d=$v.DriveLetter+'\'} elseif($v.Label -eq 'USB-BOOT'){ if($b -eq ''){$b=$v.DriveLetter+'\'} } } }; if($d -eq ''){$d=$b}; $d"
for /f "tokens=1" %%A in ('powershell -NoProfile -ExecutionPolicy Bypass -Command "%PSC%" 2^>nul') do set "DEST=%%A"

:CopyLogDo
if not defined DEST (
    set "DEST=%TEMP%\"
    call :Log "CopyLog: khong tim thay USB de ghi log, giu log trong !DEST!"
)
set "LDEST=!DEST!soft\Log\"
if not exist "!LDEST!" mkdir "!LDEST!" >nul 2>&1
if not exist "!LDEST!" set "LDEST=!DEST!"
for %%F in (AutoSoft.log) do if exist "%~dp0%%F" copy /y "%~dp0%%F" "!LDEST!%%F" >nul 2>&1
for %%F in (foxit_fail.log fontfull_fail.log) do if exist "%SDIR%\%%F" copy /y "%SDIR%\%%F" "!LDEST!%%F" >nul 2>&1
call :Log "CopyLog: da ghi log ra !LDEST!"
exit /B

:CleanSoft
set /a SOFT_TRY=0

:CleanSoftLoop
rmdir /s /q "C:\Windows\Soft" >nul 2>&1
if not exist "C:\Windows\Soft\" exit /B
set /a SOFT_TRY+=1
if %SOFT_TRY% geq 5 exit /B
ping 127.0.0.1 -n 3 >nul
goto CleanSoftLoop

:FixConsole
chcp 65001 >nul
title AUTOSOFT - Đang cài đặt
exit /B

:Progress
chcp 65001 >nul

set "PERCENT=%~1"
set "MSG=%~2"

if "%MSG%"=="" set "MSG=Đang xử lý..."

set /a WIDTH=30
set /a FILLED=WIDTH * PERCENT / 100
set /a EMPTY=WIDTH - FILLED

set "BAR="
for /L %%A in (1,1,%FILLED%) do set "BAR=!BAR!█"
for /L %%A in (1,1,%EMPTY%) do set "BAR=!BAR!░"

cls
echo ==================================================
echo              AUTOSOFT Đang cài đặt...
echo ==================================================
echo.
echo %MSG%
echo.
echo [%BAR%] %PERCENT%%%
echo.

exit /B
