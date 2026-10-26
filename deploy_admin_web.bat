@echo off
title Deploy Trip Booking Admin Portal to Vercel
echo ==========================================================
echo   Deploying Admin Web Portal to Vercel
echo ==========================================================
echo.

cd /d "%~dp0\trip_booking_mobile"

echo [1/2] Building production release for Web...
call "D:\src\flutter3440\bin\flutter.bat" build web --release --no-wasm-dry-run

if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Flutter Web build failed. Please check the logs above.
    pause
    exit /b %ERRORLEVEL%
)

echo.
echo [2/2] Deploying build\web to Vercel...
echo (If this is your first time, Vercel will ask you to log in in your browser)
echo.

cd build\web
call npx -y vercel --prod

echo.
echo ==========================================================
echo Deployment finished! Your Admin Web Panel is now LIVE!
echo ==========================================================
pause
