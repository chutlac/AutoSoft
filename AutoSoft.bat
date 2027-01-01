@echo OFF
setlocal EnableExtensions
set "params=%*"

title AutoSoft - Dang chuan bi

cd /d "%~dp0" >nul 2>&1

set "GUI=%~dp0soft\Soft\Gui.ps1"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "ARGS=-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%GUI%" -UsbRoot "%~dp0.""

reg query "HKU\S-1-5-19" >nul 2>&1
if not errorlevel 1 goto :GuiAdmin
if /i "%~1"=="/console" goto :ElevateSelf
if not exist "%GUI%" goto :ElevateSelf
if exist "%temp%\getadmin.vbs" del "%temp%\getadmin.vbs" >nul 2>&1
set "VARGS=%ARGS:"=""%"
echo Set UAC = CreateObject^("Shell.Application"^) : UAC.ShellExecute "%PS%", "%VARGS%", "%~dp0", "runas", 1 > "%temp%\getadmin.vbs"
"%temp%\getadmin.vbs" >nul 2>&1
exit /B

:GuiAdmin
if /i "%~1"=="/console" goto :ConsoleFlow
if not exist "%GUI%" goto :ConsoleFlow
start "" "%PS%" %ARGS%
exit /B

:ElevateSelf
if exist "%temp%\getadmin.vbs" del "%temp%\getadmin.vbs" >nul 2>&1
echo Set UAC = CreateObject^("Shell.Application"^) : UAC.ShellExecute "cmd.exe", "/c cd /d ""%~dp0"" && ""%~f0"" %params%", "", "runas", 1 > "%temp%\getadmin.vbs"
"%temp%\getadmin.vbs" >nul 2>&1
exit /B

:ConsoleFlow
rem Console font must be TrueType, otherwise conhost falls back to the raster
rem Terminal font and Vietnamese text prints as "?" in AutoSoft_Script.bat.
reg add "HKCU\Console" /v FaceName /t REG_SZ /d "Consolas" /f >nul 2>&1
reg add "HKCU\Console" /v FontFamily /t REG_DWORD /d 54 /f >nul 2>&1
reg add "HKCU\Console" /v CodePage /t REG_DWORD /d 65001 /f >nul 2>&1
call :Progress 25 "Dang khoi dong AutoSoft..."

if not exist "C:\Windows\Soft" mkdir "C:\Windows\Soft" >nul 2>&1

call :Progress 50 "Dang sao chep du lieu..."

rem Kit (~1 GB) plus App.zip unpacked on C:, with 2 GB headroom for logs.
set "PSCMD=$ErrorActionPreference='Stop'; try { $k=0; foreach($x in Get-ChildItem -LiteralPath '%~dp0soft\Soft' -Recurse -File -Force){$k=$k+$x.Length}; Add-Type -AssemblyName System.IO.Compression.FileSystem; $z=[IO.Compression.ZipFile]::OpenRead('%~dp0soft\Soft\App.zip'); $a=0; foreach($e in $z.Entries){$a=$a+$e.Length}; $z.Dispose(); if ($k -lt 1 -or $a -lt 1) { exit 1 }; $f=[IO.DriveInfo]::new($env:SystemDrive).AvailableFreeSpace; '{0} {1}' -f [Math]::Floor($f/1GB),[Math]::Ceiling(($k+$a+2GB)/1GB) } catch { exit 1 }"
set "FREEG="
set "NEEDG="
for /f "tokens=1,2" %%A in ('powershell -NoProfile -ExecutionPolicy Bypass -Command "%PSCMD%" 2^>nul') do (set "FREEG=%%A" & set "NEEDG=%%B")
if not defined FREEG goto :CopyKit
if %FREEG% lss %NEEDG% (
    echo.
    echo  O dia %SystemDrive% chi con trong %FREEG% GB, AutoSoft can toi thieu %NEEDG% GB.
    echo  Xoa bo du lieu khong dung roi mo lai AutoSoft.
    echo.
    pause
    exit /B 1
)

:CopyKit
robocopy "%~dp0soft\Soft" "C:\Windows\Soft" /E /XF WPSOffice.exe /NFL /NDL /NJH /NJS /NC /NS /NP >nul 2>&1
if errorlevel 8 (
    echo.
    echo  Sao chep that bai, C:\Windows\Soft chua du du lieu.
    echo.
    pause
    exit /B 1
)

echo %~dp0>"C:\Windows\Soft\UsbRoot.txt"

call :Progress 100 "Dang mo menu cai dat..."

timeout /t 1 /nobreak >nul

cd /d "C:\Windows\Soft" >nul 2>&1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Windows\Soft\Menu.ps1"

exit /B


:Progress
set "PERCENT=%~1"
set "MSG=%~2"

set /a WIDTH=40
set /a FILLED=WIDTH * PERCENT / 100
set /a EMPTY=WIDTH - FILLED

set "BAR="
for /L %%A in (1,1,%FILLED%) do call set "BAR=%%BAR%%#"
for /L %%A in (1,1,%EMPTY%) do call set "BAR=%%BAR%%."

cls
echo.
echo ==================================================
echo              AUTOSOFT - DANG CHUAN BI
echo ==================================================
echo.
echo %MSG%
echo.
echo [%BAR%] %PERCENT%%%
echo.

exit /B