@echo off
title LINE LAND - Push to GitHub
cd /d "%~dp0"
echo ====================================================
echo   Pushing LINE LAND to GitHub:
echo   https://github.com/ahmedaboelnga80-beep/Linelanda.git
echo   (If a GitHub sign-in window opens, sign in once)
echo ====================================================
git push -u origin main
echo.
if %ERRORLEVEL% EQU 0 (
  echo SUCCESS! Now open GitHub Repo Settings -> Pages -> Source: GitHub Actions (or Branch: main /docs)
  echo Public App URL: https://ahmedaboelnga80-beep.github.io/Linelanda/
  echo Admin Dashboard: https://ahmedaboelnga80-beep.github.io/Linelanda/admin/
) else (
  echo Push failed or needs GitHub login. Please sign in and retry.
)
pause
