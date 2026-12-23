@echo off
setlocal EnableExtensions
title INDIAVERSE installer
set "URL=https://github.com/Raj-max-pixal/Indiaverse/releases/download/v0.6.1/INDIAVERSE-Windows.zip"
set "SHA=@SHA@"
set "WHERE=%~1"
if "%WHERE%"=="" if exist "D:\indie\" set "WHERE=D:\indie"
if "%WHERE%"=="" set "WHERE=%USERPROFILE%\Games"
set "GAME=%WHERE%\INDIAVERSE"
set "NEW=%WHERE%\INDIAVERSE_new"
set "ZIP=%WHERE%\INDIAVERSE-download.zip"
echo.
echo  INDIAVERSE 0.6.1 will be installed in  %GAME%
echo  Close the game first if it is running. Your saved game is kept.
echo.
pause
if not exist "%WHERE%\" mkdir "%WHERE%"
if exist "%NEW%\" (
  echo  "%NEW%" is left over from an earlier try. Please delete or rename it, then start again.
  goto :bad
)
if exist "%ZIP%" call :check
if not errorlevel 1 if exist "%ZIP%" goto :unpack
echo  Downloading about 520 MB. This can take some minutes...
curl.exe -L --fail --retry 5 -C - -o "%ZIP%" "%URL%"
if errorlevel 1 (
  echo  The download did not finish. Start this file again, it goes on where it stopped.
  goto :bad
)
echo  Checking the download...
call :check
if errorlevel 1 (
  echo  The download is damaged. It is deleted now; please start this file again.
  del "%ZIP%"
  goto :bad
)
:unpack
echo  Unpacking...
mkdir "%NEW%"
tar.exe -xf "%ZIP%" -C "%NEW%"
if not exist "%NEW%\INDIAVERSE\INDIAVERSE.exe" (
  echo  Unpacking failed. Is the disk full, or did the virus scanner stop it?
  goto :bad
)
set "OLD="
if exist "%GAME%\" call :setaside
if exist "%GAME%\" (
  echo  The old folder is in use. Close the game and any window that shows it, delete "%NEW%", then start again.
  goto :bad
)
move "%NEW%\INDIAVERSE" "%GAME%" >nul
if not exist "%GAME%\INDIAVERSE.exe" (
  echo  The new game could not be moved. It is in "%NEW%".
  goto :bad
)
rmdir "%NEW%" 2>nul
del "%ZIP%"
echo.
echo  Done. The new game is in  %GAME%
if defined OLD call :askold
echo.
echo  Starting the game...
start "" /D "%GAME%" "%GAME%\INDIAVERSE.exe"
pause
exit /b 0

:check
certutil -hashfile "%ZIP%" SHA256 | findstr /i "%SHA%" >nul
exit /b %errorlevel%

:setaside
set /a N=0
:nextname
set /a N+=1
if exist "%WHERE%\INDIAVERSE_old_%N%" goto :nextname
set "OLD=INDIAVERSE_old_%N%"
ren "%GAME%" "%OLD%"
exit /b

:askold
echo.
echo  Your old files are in  %WHERE%\%OLD%
echo  This is what is inside:
dir /b "%WHERE%\%OLD%"
echo.
set "A="
set /p "A=Delete these old files for good? Type Y and press Enter, or just Enter to keep them: "
if /i "%A%"=="Y" rmdir /s /q "%WHERE%\%OLD%"
exit /b

:bad
echo.
echo  Nothing of your old game was deleted.
pause
exit /b 1
