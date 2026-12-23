@echo off
cd /d "%~dp0..\.."
where python >nul 2>nul || (echo Python 3 is needed: https://www.python.org & pause & exit /b 1)
python tools\agents\run.py %*
pause
