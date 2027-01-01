@echo off
set "params=%*"
cd /d "%~dp0" && ( if exist "%temp%\getadmin.vbs" del "%temp%\getadmin.vbs" ) && fsutil dirty query %systemdrive% 1>nul 2>nul || (  echo Set UAC = CreateObject^("Shell.Application"^) : UAC.ShellExecute "cmd.exe", "/k cd ""%~sdp0"" && %~s0 %params%", "", "runas", 1 >> "%temp%\getadmin.vbs" && "%temp%\getadmin.vbs" && exit /B )
ping 127.0.0.1 -n 3
schtasks /End /TN "DeleteAuto"
ping 127.0.0.1 -n 2
schtasks /Delete /TN "DeleteAuto" /F

for /d %%i in (C:\Users\*) do (
    del /f /s /q "%%i\AppData\Local\Temp\*.*"
    rmdir /s /q "%%i\AppData\Local\Temp"
)

del /f /s /q "%SystemRoot%\Temp\*.*"
rmdir /s /q "%SystemRoot%\Temp"

del /f /s /q "%TEMP%\*.*"
rmdir /s /q "%TEMP%"
exit