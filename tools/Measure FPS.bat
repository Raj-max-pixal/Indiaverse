@echo off
cd /d "%~dp0"
title INDIAVERSE - measure FPS
echo.
echo  Measures how fast the game runs on this PC. It plays by itself for about 25 minutes.
echo  Close other programs, plug in the charger, and do not touch mouse or keyboard.
echo  Your saved game and settings are not changed.
echo.
pause
del "INDIAVERSE-FPS.txt" 2>nul
start "" /wait INDIAVERSE.exe -- --script=fps "--out=%~dp0."
if exist "INDIAVERSE-FPS.txt" (start "" notepad.exe "INDIAVERSE-FPS.txt") else (echo  No report was written. Is this file next to INDIAVERSE.exe? & pause)
