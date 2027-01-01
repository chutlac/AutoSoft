@echo OFF
setlocal enabledelayedexpansion

:: Cấu hình đường dẫn cho Zalo
SET AppPath="%USERPROFILE%\AppData\Local\Programs\Zalo\Zalo.exe"
SET ProcessName="Zalo.exe"
SET DoneMark="%~dp0findzalo.done"

:: Đặt biến đếm số lần kiểm tra (mỗi lần cách nhau 2 giây)
SET /A Count=0

:CheckForFile
IF EXIST "%USERPROFILE%\Desktop\Zalo.lnk" GOTO FoundIt
IF EXIST "%PUBLIC%\Desktop\Zalo.lnk" GOTO FoundIt
IF EXIST "%ONEDRIVE%\Desktop\Zalo.lnk" GOTO FoundIt
IF EXIST %AppPath% GOTO FoundIt

:: Cộng thêm 1 vào bộ đếm
SET /A Count+=1

:: Nếu chờ quá 150 lần (khoảng 5 phút) mà không thấy Zalo thì tự thoát để tránh treo script chính
IF %Count% GEQ 150 (
    echo Qua thoi gian cho 5 phut, khong tim thay Zalo. Thoat!
    echo timeout> %DoneMark%
    exit 1
)

:: Chờ 2 giây rồi kiểm tra lại
timeout /t 2 /nobreak >nul
echo Dang tim Zalo (Lan %Count%/150)...
GOTO CheckForFile

:FoundIt
ECHO Đã tìm thấy Zalo

:: Mở Zalo
start "" /min %AppPath%

:: Chờ 15 giây theo cấu hình của bạn
timeout /t 15 /nobreak >nul

:: Tắt tận gốc Zalo và ẩn thông báo lỗi
taskkill /im %ProcessName% /f >nul 2>&1

:: Ghi dấu đã xong cho script chính rồi thoát hẳn để nhường tài nguyên
echo ok> %DoneMark%
exit 0
