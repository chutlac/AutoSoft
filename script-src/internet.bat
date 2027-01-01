@echo OFF
set "params=%*"
cd /d "%~dp0" && ( if exist "%temp%\getadmin.vbs" del "%temp%\getadmin.vbs" ) && fsutil dirty query %systemdrive% 1>nul 2>nul || (  echo Set UAC = CreateObject^("Shell.Application"^) : UAC.ShellExecute "cmd.exe", "/k cd ""%~sdp0"" && %~s0 %params%", "", "runas", 1 >> "%temp%\getadmin.vbs" && "%temp%\getadmin.vbs" && exit /B )

rem Kết nối wifi Phong Vũ
netsh wlan add profile filename="%~dp0\phongvu.xml" Interface="Wi-Fi"
netsh wlan connect name="phongvu.vn" interface="Wi-Fi"
ping 127.0.0.1 -n 8

rem Chỉnh múi giờ
tzutil /s "SE Asia Standard Time"
net start w32time
w32tm /config /syncfromflags:manual /manualpeerlist:time.windows.com
ping 127.0.0.1 -n 1
w32tm /config /update
ping 127.0.0.1 -n 8

exit