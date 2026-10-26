@echo off
title Supabase USB Tunnel Proxy
echo ====================================================
echo Starting Supabase USB Tunnel Proxy for Android...
echo ====================================================
adb reverse tcp:54321 tcp:54321
node tools\usb_proxy.js
pause
