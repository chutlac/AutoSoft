@echo OFF
setlocal EnableExtensions EnableDelayedExpansion

set "SRCROOT=%~dp0"
if "%SRCROOT:~-1%"=="\" set "SRCROOT=%SRCROOT:~0,-1%"
set "PAYLOAD=%SRCROOT%\soft\Soft"
set "ROOTFILES=AutoSoft.bat"
set "LABEL=USB-DATA"
set "ERRTOT=0"
set "FORCED="
set "MODE="
set "AUTO="

rem /C chep file thay doi   /F ghi lai toan bo kit   /L chi kiem tra   /H doi chieu MD5
rem Theo sau co quan la danh sach o (E: hoac E hoac E:\), bo qua = tu tim nhan USB-DATA.
rem Co bat ky co nao thi chay mot lan roi thoat, khung lenh khong dung den nua.
rem Vi menu dung set /p nen chi chay duoc khi ban go tay, khong day duoc lenh bang pipe.
:Args
if "%~1"=="" goto ArgsDone
set "ARG=%~1"
if /i not "!ARG:~0,1!"=="/" goto ArgDrive
if /i not "!ARG!"=="/?" goto ArgFlag
set "AUTO=1"
set "HELP=1"
shift
goto Args

:ArgFlag
set "MODE="
if /i "!ARG!"=="/C" set "MODE=C"
if /i "!ARG!"=="/F" set "MODE=F"
if /i "!ARG!"=="/L" set "MODE=L"
if /i "!ARG!"=="/H" set "MODE=H"
set "AUTO=1"
if not defined MODE goto ArgBad
shift
goto Args

:ArgBad
echo [LOI] Co khong hoat dong: !ARG
echo Ghi /? de xem huong dan.
set /a ERRTOT+=1
shift
goto Args

:ArgDrive
set "TD=!ARG!"
if not "!TD:~-1!"=="\" goto DriveNoSlash
set "TD=!TD:~0,-1!"
:DriveNoSlash
if not "!TD:~1!"=="" goto DriveCheck
set "TD=!TD!:"
:DriveCheck
set "TDH="
for %%D in ("!TD!") do set "TDH=%%~dD"
if defined TDH if /i "!TDH!"=="!TD!" goto DriveKeep
echo [LOI] Doi so khong phai o dia: !ARG
echo Vi du: CapNhatUSB.bat /C E: G:
set /a ERRTOT+=1
shift
goto Args
:DriveKeep
set "FORCED=!FORCED! !TDH!"
shift
goto Args

:ArgsDone
title AutoSoft - Cap nhat USB (%LABEL%)
if defined HELP goto Usage
if not "!ERRTOT!"=="0" (
    echo Chay /? de xem cach dung.
    if not defined AUTO pause
    exit /B 1
)
call :CheckPayload
if errorlevel 1 exit /B 1
if defined AUTO goto AutoRun

:Menu
call :ShowDrives
if not defined DRIVES (
    echo.
    echo Khong tim thay USB nao mang nhan "%LABEL%".
    echo Cam USB vao may roi mo lai file nay.
    echo.
    pause
    exit /B 1
)
echo  [1] Cap nhat        - chep file da thay doi, giu nguyen du lieu khac
echo  [2] Cap nhat buoc   - ghi lai moi file cua kit, ke ca file dang giong het
echo  [3] Chi kiem tra    - liet ke khac biet, khong ghi bat cu dieu gi
echo  [4] Doi chieu MD5   - tinh hash tung cap file, cham hon vi App.zip
echo  [0] Thoat
echo.
echo  Hay chay thang tu prompt: CapNhatUSB.bat /C   (^/L ^/F ^/H, kem ten o tuy chon^)
echo.
set "CH="
set /p CH="Chon chuc nang [1-4/0]: "
if not defined CH exit /B 0
set "MODE="
if "%CH%"=="1" set "MODE=C"
if "%CH%"=="2" set "MODE=F"
if "%CH%"=="3" set "MODE=L"
if "%CH%"=="4" set "MODE=H"
if "%CH%"=="0" exit /B 0
if not defined MODE goto Menu
goto Run

:AutoRun
call :ShowDrives
if defined DRIVES goto Run
echo Khong tim thay USB nao mang nhan "%LABEL%".
echo Cam USB vao may roi chay lai, hoac go ro ten o sau co lenh.
exit /B 1

:Run
for %%D in (!DRIVES!) do call :OneDrive "%%D"
echo.
echo ==================================================
if "!ERRTOT!"=="0" (
    echo Ket thuc: ca USB deu khop voi nguon.
) else (
    echo Ket thuc: co !ERRTOT! noi co van de, xem lai thong bao o tren.
)
echo ==================================================
echo.
if not defined AUTO (
    pause
    goto Menu
)
if not "!ERRTOT!"=="0" exit /B 1
exit /B 0

:ShowDrives
if not defined AUTO cls
echo ==================================================
echo            AUTOSOFT - CAP NHAT USB
echo ==================================================
echo.
echo  Nguon : %SRCROOT%
echo.
set "DRIVES="
if not defined FORCED goto ShowScan
for %%D in (!FORCED!) do echo     USB %%D  ^(chi dinh truc tiep^)
set "DRIVES=!FORCED!"
exit /B
:ShowScan
echo Dang tim o co nhan "%LABEL%"...
call :Scan
exit /B

:CheckPayload
if exist "%PAYLOAD%\AutoSoft_Script.bat" exit /B 0
echo [LOI] Khong tim thay kit tai: %PAYLOAD%
echo Phai dat file nay trong thu muc AutoSoft, khong phai chay tu USB.
if not defined AUTO pause
exit /B 1

:Usage
echo ==================================================
echo   CapNhatUSB.bat - dong bo kit AutoSoft len USB
echo ==================================================
echo.
echo   CapNhatUSB.bat                mo menu, tu tim o co nhan %LABEL%
echo   CapNhatUSB.bat /L             chi liet ke khac biet, khong ghi gi
echo   CapNhatUSB.bat /C             chep file da thay doi roi doi chieu
echo   CapNhatUSB.bat /F             ghi lai moi file cua kit, ke ca file giong het
echo   CapNhatUSB.bat /H             doi chieu MD5 tung cap file
echo.
echo   Them danh sach o ngay sau co, bo qua = tu tim toan bo co %LABEL%:
echo     CapNhatUSB.bat /C E: G:
echo     CapNhatUSB.bat /L F
echo.
echo   Tra ma 0 khi khong phat hien van de, 1 khi co. Chay /C hoac /F
echo   tren USB chua phai USB-DATA thi van ghi vao o do, kiem tra ky danh sach o.
exit /B 0

:OneDrive
set "ROOT=%~1"
echo.
echo ==================================================
echo   USB  !ROOT!
echo ==================================================
dir "!ROOT!\" >nul 2>&1
if errorlevel 1 (
    echo USB !ROOT! khong con truy cap duoc, bo qua.
    set /a ERRTOT+=1
    exit /B
)
if "!MODE!"=="H" (
    call :HashAll "!ROOT!\soft\Soft"
    for %%R in (!ROOTFILES!) do call :HashPair "%SRCROOT%\%%R" "!ROOT!\%%R" "%%R"
    exit /B
)
set "FLAG="
set "DRY=0"
if "!MODE!"=="L" (
    set "FLAG=/L"
    set "DRY=1"
)
if "!MODE!"=="F" set "FLAG=/IS /IT"
call :Copy "!ROOT!" !FLAG!
call :Verify "!ROOT!"
exit /B

:Copy
set "CROOT=%~1"
set "FL=%~2"
echo.
echo -- scripts + Tools
robocopy "%PAYLOAD%" "!CROOT!\soft\Soft" /E /XF App.zip !FL! /COPY:DAT /R:1 /W:1 /NDL /NP /NJH
call :Mark !ERRORLEVEL!
echo.
echo -- App.zip
robocopy "%PAYLOAD%" "!CROOT!\soft\Soft" App.zip !FL! /COPY:DAT /R:1 /W:1 /NDL /NP /NJH
call :Mark !ERRORLEVEL!
echo.
echo -- File o goc USB
for %%R in (!ROOTFILES!) do (
    robocopy "%SRCROOT%" "!CROOT!" %%R !FL! /COPY:DAT /R:1 /W:1 /NDL /NP /NJH
    call :Mark !ERRORLEVEL!
)
exit /B

:Mark
set "ACT=da chep"
set "KEEP=da giu lai"
if "!DRY!"=="1" (
    set "ACT=se chep"
    set "KEEP=se giu lai"
)
if "%~1"=="0" echo     khong co file nao khac
if "%~1"=="1" echo     !ACT! file thay doi
if "%~1"=="2" echo     USB con file ngoai kit, !KEEP!
if "%~1"=="3" echo     !ACT! file thay doi, USB con file ngoai kit !KEEP!
if not "%~1"=="0" if not "%~1"=="1" if not "%~1"=="2" if not "%~1"=="3" (
    echo     [LOI] robocopy tra ma %~1
    set /a ERRTOT+=1
)
exit /B

:Verify
set "VROOT=%~1"
set /a VOK=0
set /a VBAD=0
set /a VMISS=0
set /a VEX=0
echo.
echo -- doi chieu tung file trong kit
for /f "delims=" %%F in ('dir /b /s /a-d "%PAYLOAD%" 2^>nul') do (
    set "SSZ=%%~zF"
    set "REL=%%F"
    set "REL=!REL:%PAYLOAD%=!"
    set "DEST=!VROOT!\soft\Soft!REL!"
    if exist "!DEST!" (
        for %%G in ("!DEST!") do (
            if "%%~zG"=="!SSZ!" ( set /a VOK+=1 ) else (
                set /a VBAD+=1
                echo     [LECH] !REL!   nguon !SSZ! B   usb %%~zG B
            )
        )
    ) else (
        set /a VMISS+=1
        echo     [THIEU] !REL!
    )
)
for /f "delims=" %%F in ('dir /b /s /a-d "!VROOT!\soft\Soft" 2^>nul') do (
    set "REL=%%F"
    set "REL=!REL:%VROOT%\soft\Soft=!"
    if not exist "%PAYLOAD%!REL!" (
        set /a VEX+=1
        echo     [THUA tren USB, van giu lai] !REL!
    )
)
for %%R in (!ROOTFILES!) do (
    set "SSZ="
    for %%F in ("%SRCROOT%\%%R") do set "SSZ=%%~zF"
    if not defined SSZ (
        set /a VMISS+=1
        echo     [THIEU] %%R o nguon
    ) else (
        if exist "!VROOT!\%%R" (
            for %%G in ("!VROOT!\%%R") do (
                if "%%~zG"=="!SSZ!" ( set /a VOK+=1 ) else (
                    set /a VBAD+=1
                    echo     [LECH] %%R   nguon !SSZ! B   usb %%~zG B
                )
            )
        ) else (
            set /a VMISS+=1
            echo     [THIEU] %%R o goc USB
        )
    )
)
echo.
echo Tong USB !VROOT!: khop !VOK!, lech !VBAD!, thieu !VMISS!, thua !VEX!
if not "!VBAD!"=="0" set /a ERRTOT+=1
if not "!VMISS!"=="0" set /a ERRTOT+=1
exit /B

:HashAll
set "HROOT=%~1"
echo.
echo -- MD5 tung cap file, co the mat vai phut vi App.zip 790 MB
for /f "delims=" %%F in ('dir /b /s /a-d "%PAYLOAD%" 2^>nul') do (
    set "REL=%%F"
    set "REL=!REL:%PAYLOAD%=!"
    call :HashPair "%%F" "!HROOT!!REL!" "!REL!"
)
exit /B

:HashPair
call :HashOne "%~1"
set "HSRC=!HASH!"
call :HashOne "%~2"
if "!HASH!"=="!HSRC!" (
    echo     [KHOP] %~3
) else (
    echo     [LECH] %~3
    echo            nguon !HSRC!
    echo            usb   !HASH!
    set /a ERRTOT+=1
)
exit /B

:HashOne
set "HASH="
if not exist "%~1" (
    set "HASH=khong-co-file"
    exit /B
)
for /f "skip=1 tokens=1 delims=" %%H in ('certutil -hashfile "%~1" MD5 2^>nul') do if not defined HASH set "HASH=%%H"
if not defined HASH set "HASH=khong-doc-duoc"
exit /B

:Scan
set "DRIVES="
for /f "tokens=1,2" %%A in ('powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=Get-CimInstance Win32_LogicalDisk | Where-Object { ($_.DriveType -eq 2 -or $_.DriveType -eq 3) -and $_.VolumeName -eq '%LABEL%' }; foreach($d in $s){ $d.DeviceID + ' ' + [math]::Round($d.FreeSpace/1GB,1) }" 2^>nul') do (
    echo     USB %%A  con trong %%B GB
    set "DRIVES=!DRIVES! %%A"
)
exit /B
