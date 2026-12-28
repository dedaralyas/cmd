@echo off
REM Fix: touchpad two-finger scroll stopped working (Windows laptop)

REM 1) Turn two-finger scroll back on
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad" /v PanEnabled /t REG_DWORD /d 1 /f

REM 2) Open touchpad settings to check "Drag two fingers to scroll"
start ms-settings:devices-touchpad

echo.
echo Done. Sign out and back in for the fix to take effect.
echo If still not working: open Device Manager, under
echo "Mice and other pointing devices" uninstall the touchpad, then restart.
pause
