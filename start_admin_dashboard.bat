@echo off
title LINE LAND - Admin Dashboard & Sync Server
cd /d "%~dp0"
echo ====================================================
echo   Starting LINE LAND Admin Dashboard on Laptop...
echo   Admin URL:  http://localhost:8080/admin/
echo   Public URL: http://localhost:8080/
echo ====================================================
start "" http://localhost:8080/admin/
if exist "D:\flutter_sdk\bin\dart.bat" (
  "D:\flutter_sdk\bin\dart.bat" run server/bin/server.dart
) else (
  dart run server/bin/server.dart
)
pause
