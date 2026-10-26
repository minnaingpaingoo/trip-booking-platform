@echo off
title Trip Booking Platform - Admin Web Portal
echo ==========================================================
echo Starting Trip Booking Platform - Admin Web Portal (Web Only)
echo Opening on Google Chrome...
echo URL: http://localhost:8085
echo ==========================================================

cd /d "%~dp0\trip_booking_mobile"
"D:\src\flutter3440\bin\flutter.bat" run -d chrome --web-port=8085 --web-hostname=localhost
pause
