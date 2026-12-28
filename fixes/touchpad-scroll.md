# Touchpad: two-finger scroll stopped working

Do these on the laptop. Paste each line in **cmd** (or press **Win+R**).

### 1. Turn two-finger scroll back on
```
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad" /v PanEnabled /t REG_DWORD /d 1 /f
```
Then **sign out and back in**.

### 2. Check the setting is on
```
start ms-settings:devices-touchpad
```
Under **Scroll & zoom**, make sure *"Drag two fingers to scroll"* is on.

### Still not working? Reinstall the touchpad
```
devmgmt.msc
```
In **Mice and other pointing devices**, right-click the touchpad → **Uninstall device** → then **restart**. Windows puts it back fresh.
