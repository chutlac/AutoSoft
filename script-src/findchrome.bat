@echo OFF
setlocal enabledelayedexpansion

:: Cấu hình đường dẫn cho Google Chrome
SET LookForFile="C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Google Chrome.lnk"
SET ProcessName="chrome.exe"
SET DoneMark="%~dp0findchrome.done"

:: Đặt biến đếm số lần kiểm tra (mỗi lần cách nhau 2 giây)
SET /A Count=0

:CheckForFile
IF EXIST %LookForFile% GOTO FoundIt

:: Cộng thêm 1 vào bộ đếm
SET /A Count+=1

:: Nếu chờ quá 150 lần (khoảng 5 phút) mà không thấy Chrome thì tự thoát để tránh treo script chính
IF %Count% GEQ 150 (
    echo Qua thoi gian cho 5 phut, khong tim thay Google Chrome. Thoat!
    echo timeout> %DoneMark%
    exit
)

:: Chờ 2 giây rồi kiểm tra lại
timeout /t 2 /nobreak >nul
echo Dang tim Chrome (Lan %Count%/150)...
GOTO CheckForFile

:FoundIt
ECHO Found: %LookForFile%

:: Mở Google Chrome
start "" /min %ProcessName%

:: Chờ 8 giây (theo đúng thời gian file cũ của bạn cấu hình)
timeout /t 8 /nobreak >nul

:: Tắt tận gốc Google Chrome và ẩn thông báo lỗi
taskkill /im %ProcessName% /f >nul 2>&1

:: Ghi dấu đã xong cho script chính rồi thoát hẳn để nhường tài nguyên
echo ok> %DoneMark%
exit
