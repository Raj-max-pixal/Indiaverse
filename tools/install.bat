@echo off
setlocal EnableExtensions
title INDIAVERSE installer
rem Unpacks the two downloads that lie beside this file. An older copy is set aside, and deleted only after a Y.
set "SHA1=@SHA1@"
set "SHA2=@SHA2@"
set "WHERE=%~1"
if "%WHERE%"=="" if exist "D:\indie\" set "WHERE=D:\indie"
if "%WHERE%"=="" set "WHERE=%USERPROFILE%\Games"
set "GAME=%WHERE%\INDIAVERSE"
set "NEW=%WHERE%\INDIAVERSE_new"
set "ZIP1="
set "ZIP2="
set "HERE=%~dp0"
pushd "%HERE%"
for %%F in (INDIAVERSE-0.6.1-part1*.zip) do set "ZIP1=%HERE%%%F"
for %%F in (INDIAVERSE-0.6.1-part2*.zip) do set "ZIP2=%HERE%%%F"
popd
echo.
echo  INDIAVERSE 0.6.1 will be installed in  %GAME%
echo  Close the game first if it is running. Your saved game is kept.
echo.
pause
if not defined ZIP1 goto :nozip
if not defined ZIP2 goto :nozip
if not exist "%WHERE%\" mkdir "%WHERE%"
if exist "%NEW%\" (
  echo  "%NEW%" is left over from an earlier try. Please delete or rename it, then start again.
  goto :bad
)
echo  Checking the two zips...
certutil -hashfile "%ZIP1%" SHA256 | findstr /i "%SHA1%" >nul
if errorlevel 1 (
  echo  Part 1 is not complete. Please download it again, then start this file again.
  goto :bad
)
certutil -hashfile "%ZIP2%" SHA256 | findstr /i "%SHA2%" >nul
if errorlevel 1 (
  echo  Part 2 is not complete. Please download it again, then start this file again.
  goto :bad
)
echo  Unpacking. This takes a minute...
mkdir "%NEW%"
tar.exe -xf "%ZIP1%" -C "%NEW%"
tar.exe -xf "%ZIP2%" -C "%NEW%"
set "FULL=1"
if not exist "%NEW%\INDIAVERSE\INDIAVERSE.exe" set "FULL="
if not exist "%NEW%\INDIAVERSE\vision-ai\runtime\python.exe" set "FULL="
if not defined FULL (
  echo  Unpacking failed. Is the disk full, or did the virus scanner stop it? Delete "%NEW%" before the next try.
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
echo.
echo  Done. The new game is in  %GAME%
if defined OLD call :askold
echo.
echo  Starting the game...
start "" /D "%GAME%" "%GAME%\INDIAVERSE.exe"
pause
exit /b 0

:nozip
echo  Not all files are here. Download INDIAVERSE-0.6.1-part1.zip and INDIAVERSE-0.6.1-part2.zip
echo  into the folder of this file, do not unpack them, then start this file again.
goto :bad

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
