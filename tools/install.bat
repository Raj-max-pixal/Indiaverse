@echo off
setlocal EnableExtensions
title INDIAVERSE @VER@ - find and fix
rem Finds the downloads and every copy of the game, installs the new one, writes a report. Deletes nothing without a Y.
set "VER=@VER@"
set "S1=@S1@"
set "S2=@S2@"
set "SX=@SX@"
set "WHERE=%USERPROFILE%\Games"
if exist "D:\" set "WHERE=D:\indie"
set "GAME=%WHERE%\INDIAVERSE"
set "HERE=%~dp0"
set "REP=%HERE%INDIAVERSE-REPORT.txt"
set "ZIP1="
set "ZIP2="
set "OLD="
set "RESULT=not finished"
echo.
echo  INDIAVERSE %VER% will be put in  %GAME%
echo  If the old game is open it will be closed now. Your saved game is kept.
echo.
pause
echo INDIAVERSE %VER% report > "%REP%"
ver >> "%REP%"
taskkill /im INDIAVERSE.exe >nul 2>nul
if not errorlevel 1 (
  echo The old game was running and was asked to close.>> "%REP%"
  ping -n 7 127.0.0.1 >nul
)

echo  1 of 4  Looking for the two downloads...
for %%D in ("%HERE%" "%USERPROFILE%\Downloads\" "%USERPROFILE%\Desktop\" "%USERPROFILE%\OneDrive\Desktop\" "D:\" "D:\Downloads\" "D:\indie\" "D:\indie\INDIAVERSE\") do call :look "%%~D"
if not defined ZIP1 goto :nozip
if not defined ZIP2 goto :nozip

echo  2 of 4  Unpacking. This takes a minute...
if not exist "%WHERE%\" mkdir "%WHERE%"
set /a N=0
:newname
set /a N+=1
set "NEW=%WHERE%\INDIAVERSE_new_%N%"
if exist "%NEW%\" goto :newname
mkdir "%NEW%"
tar.exe -xf "%ZIP1%" -C "%NEW%" 2>> "%REP%"
tar.exe -xf "%ZIP2%" -C "%NEW%" 2>> "%REP%"
call :isnew "%NEW%\INDIAVERSE\INDIAVERSE.exe"
if not defined GOOD goto :noroom
if not exist "%NEW%\INDIAVERSE\vision-ai\runtime\python.exe" goto :noroom
if not exist "%NEW%\INDIAVERSE\world_maker\maker.py" goto :noroom

echo  3 of 4  Changing old for new...
if exist "%GAME%\" call :setaside
if exist "%GAME%\" goto :locked
move "%NEW%\INDIAVERSE" "%GAME%" >nul
if not exist "%GAME%\INDIAVERSE.exe" goto :locked
rmdir "%NEW%" 2>nul
goto :installed
:locked
set "GAME=%NEW%\INDIAVERSE"
set "OLD="
echo The old folder is locked, so the new game stays in %GAME%>> "%REP%"
:installed
call :isnew "%GAME%\INDIAVERSE.exe"
if not defined GOOD goto :noroom
set "RESULT=version %VER% is installed in %GAME%"
set "DESK=%USERPROFILE%\Desktop"
if exist "%USERPROFILE%\OneDrive\Desktop\" set "DESK=%USERPROFILE%\OneDrive\Desktop"
if not exist "%DESK%\" set "DESK=%WHERE%"
set "LINK=%DESK%\Play INDIAVERSE %VER%.bat"
echo @start "" /D "%GAME%" "%GAME%\INDIAVERSE.exe"> "%LINK%"
echo Start it with: %LINK%>> "%REP%"

echo  4 of 4  Looking for old copies on drive D and in your folders. This can take a few minutes...
call :copies
echo.
echo  ==========================================================
echo   DONE. %RESULT%
echo   From now on start it with  "Play INDIAVERSE %VER%"  on your desktop.
echo   The menu must say  v%VER%  at the bottom left.
echo  ==========================================================
if defined OLD call :askold
call :finish
start "" /D "%GAME%" "%GAME%\INDIAVERSE.exe"
exit /b 0

:look
if not exist "%~1" exit /b
pushd "%~1"
for %%F in (INDIAVERSE*part1*.zip) do call :zip 1 "%%~fF"
for %%F in (INDIAVERSE*part2*.zip) do call :zip 2 "%%~fF"
popd
exit /b
:zip
if not exist "%~2" exit /b
set "OK=wrong size, incomplete or another version"
if "%1%~z2"=="1%S1%" set "ZIP1=%~2"
if "%1%~z2"=="1%S1%" set "OK=good"
if "%1%~z2"=="2%S2%" set "ZIP2=%~2"
if "%1%~z2"=="2%S2%" set "OK=good"
echo Download part %1: %~2  %~z2 bytes  %OK%>> "%REP%"
exit /b
:isnew
set "GOOD="
if exist "%~1" if "%~z1"=="%SX%" set "GOOD=1"
exit /b

:setaside
set /a M=0
:nextname
set /a M+=1
if exist "%WHERE%\INDIAVERSE_old_%M%" goto :nextname
set "OLD=INDIAVERSE_old_%M%"
ren "%GAME%" "%OLD%" 2>nul
exit /b

:copies
echo.>> "%REP%"
echo Copies of the game on this PC:>> "%REP%"
if exist "D:\" for /f "delims=" %%F in ('dir /s /b /a-d "D:\INDIAVERSE.exe" 2^>nul') do call :copy "%%F"
for /f "delims=" %%F in ('dir /s /b /a-d "%USERPROFILE%\INDIAVERSE.exe" 2^>nul') do call :copy "%%F"
exit /b
:copy
set "K=OLD version"
if "%~z1"=="%SX%" set "K=NEW %VER%"
echo   %K%:  %~1
echo   %K%:  %~1  %~z1 bytes  %~t1>> "%REP%"
exit /b

:askold
echo.
echo  The game that was there before is now in  %WHERE%\%OLD%
echo  This is what is inside:
dir /b "%WHERE%\%OLD%"
echo.
set "A="
set /p "A=Delete these old files for good? Type Y and press Enter, or just Enter to keep them: "
if /i "%A%"=="Y" rmdir /s /q "%WHERE%\%OLD%"
if /i "%A%"=="Y" echo Old folder %OLD% deleted, as you asked.>> "%REP%"
exit /b

:nozip
set "RESULT=NOT INSTALLED: "
if not defined ZIP1 set "RESULT=%RESULT% part 1 is missing or incomplete."
if not defined ZIP2 set "RESULT=%RESULT% part 2 is missing or incomplete."
echo.
echo  STOP. %RESULT%
echo  Download INDIAVERSE-%VER%-part1.zip and INDIAVERSE-%VER%-part2.zip completely
echo  on this PC, leave them in Downloads, do not unpack them, then start this file again.
echo.
call :copies
call :finish
exit /b 1
:noroom
set "RESULT=NOT INSTALLED: unpacking failed. Disk full, or the virus scanner stopped it."
echo  STOP. %RESULT%
call :copies
call :finish
exit /b 1

:finish
echo.>> "%REP%"
echo RESULT: %RESULT%>> "%REP%"
if exist "%WHERE%\" dir "%WHERE%" >> "%REP%"
echo.
echo  The report opens now. If anything is wrong, send a photo of it to Claude.
start "" notepad.exe "%REP%"
pause
exit /b
