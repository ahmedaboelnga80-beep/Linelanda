@echo off
title LINE LAND - Push to GitHub
cd /d "%~dp0"
echo ====================================================
echo   Pushing LINE LAND to GitHub:
echo   https://github.com/ahmedaboelnga80-beep/Linelanda.git
echo   (If a GitHub sign-in window opens, click Sign in with Browser)
echo ====================================================
git push -u origin main
echo.
if %ERRORLEVEL% EQU 0 (
  echo ====================================================
  echo   PUSH SUCCEEDED!
  echo   Opening GitHub Pages Settings now...
  echo   Select: Branch = main  ^|  Folder = /docs  ^|  Save
  echo.
  echo   Public App:      https://ahmedaboelnga80-beep.github.io/Linelanda/
  echo   Admin Dashboard: https://ahmedaboelnga80-beep.github.io/Linelanda/admin/
  echo   Presentation:    https://ahmedaboelnga80-beep.github.io/Linelanda/presentation.html
  echo ====================================================
  start "" https://github.com/ahmedaboelnga80-beep/Linelanda/settings/pages
) else (
  echo Push failed or needs GitHub sign-in. Please sign in and retry.
)
pause
