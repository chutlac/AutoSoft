@echo OFF
setlocal enabledelayedexpansion

:: Cấu hình đường dẫn cho Microsoft Edge
SET LookForFile="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
SET ProcessName="msedge.exe"
SET DoneMark="%~dp0findedge.done"

:: Đặt biến đếm số lần kiểm tra (mỗi lần cách nhau 2 giây)
SET /A Count=0

:CheckForFile
IF EXIST %LookForFile% GOTO FoundIt

:: Cộng thêm 1 vào bộ đếm
SET /A Count+=1

:: Nếu chờ quá 150 lần (khoảng 5 phút) mà không thấy Edge thì tự thoát để tránh treo script chính
IF %Count% GEQ 150 (
    echo Qua thoi gian cho 5 phut, khong tim thay Microsoft Edge. Thoat!
    echo timeout> %DoneMark%
    exit
)

:: Chờ 2 giây rồi kiểm tra lại
timeout /t 2 /nobreak >nul
echo Dang tim EDGE (Lan %Count%/150)...
GOTO CheckForFile

:FoundIt
ECHO Found: %LookForFile%

:: Mở Microsoft Edge
start "" /min %ProcessName%

:: Chờ 8 giây rồi tắt
timeout /t 8 /nobreak >nul

:: Tắt tận gốc Microsoft Edge và ẩn thông báo lỗi
taskkill /im %ProcessName% /f >nul 2>&1

:: Ghi dấu đã xong cho script chính rồi thoát hẳn để nhường tài nguyên
echo ok> %DoneMark%
exit
