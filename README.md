# Handy cmd commands

Simple Windows commands. They work on any Windows PC.

Open **cmd** (press Start, type cmd), then type a line and press Enter. These work on any Windows PC.

**Apps**

| Does | Line |
|---|---|
| Show all your apps | `winget list` |
| Remove an app | `winget uninstall "Rainmeter"` |
| Update all apps | `winget upgrade --all` |

**Turn off / restart**

| Does | Line |
|---|---|
| Restart now | `shutdown /r /t 0` |
| Shut down now | `shutdown /s /t 0` |
| Shut down in 1 hour | `shutdown /s /t 3600` |
| Cancel the timer | `shutdown /a` |

**Wi-Fi passwords** — shows the names and passwords of every Wi-Fi this PC has joined (English Windows). Don't show it to others.

```
for /f "tokens=1,* delims=:" %a in ('netsh wlan show profiles ^| findstr /c:"All User Profile"') do @for /f "tokens=*" %c in ("%b") do @netsh wlan show profile name="%c" key=clear | findstr /c:"SSID name" /c:"Key Content"
```

One Wi-Fi only:

```
netsh wlan show profile name="WIFI NAME" key=clear
```

**Useful**

| Does | Line |
|---|---|
| Battery report (says where the file is) | `powercfg /batteryreport` |
| Close a frozen app | `taskkill /im notepad.exe /f` |
| Fix websites that won't open | `ipconfig /flushdns` |
| All your PC's details | `systeminfo` |
| Find a file by name | `dir /s /b "%USERPROFILE%\*sorani*"` |
| Open all your apps in one window | `explorer shell:AppsFolder` |

**Just for fun**

| Does | Line |
|---|---|
| Green hacker text (`color` puts it back) | `color 0a` |
| Make the PC talk | `powershell -c "(New-Object -ComObject SAPI.SpVoice).Speak('Hello boss')"` |
| The weather in cmd | `curl wttr.in` |
| All your folders run down the screen (close window to stop) | `tree C:\` |
| Falling green numbers (close window to stop) | `color 0a & for /l %i in (0,0,1) do @echo %random%%random%%random%%random%` |

**Internet & Wi-Fi**

| Does | Line |
|---|---|
| All your network details | `ipconfig /all` |
| Test if the internet works | `ping -n 4 google.com` |
| Get a new internet address | `ipconfig /release` then `ipconfig /renew` |
| Your PC's MAC address | `getmac` |
| What is using the internet | `netstat -b` |

**Fix & clean your PC**

| Does | Line |
|---|---|
| Repair Windows files | `sfc /scannow` |
| Deeper repair of Windows | `DISM /Online /Cleanup-Image /RestoreHealth` |
| Check the disk for errors | `chkdsk C:` |
| Free up space (disk cleanup) | `cleanmgr` |
| See all running programs | `tasklist` |

(`sfc` and `chkdsk` take a while and may ask to run as administrator.)

**Open Windows tools**

| Does | Line |
|---|---|
| Task Manager | `taskmgr` |
| Control Panel | `control` |
| Full system info | `msinfo32` |
| Screen / graphics info | `dxdiag` |
| Open the folder you are in | `start .` |
| Clear the cmd screen | `cls` |

**Files & folders**

| Does | Line |
|---|---|
| Make a new folder | `mkdir myfolder` |
| Copy a file into the clipboard text | `type file.txt \| clip` |
| Rename a file | `ren old.txt new.txt` |
| List files in a folder | `dir` |

**More handy ones**

| Does | Line |
|---|---|
| Lock the screen | `rundll32 user32.dll,LockWorkStation` |
| Put the PC to sleep | `rundll32 powrprof.dll,SetSuspendState 0,1,0` |
| How long the PC has been on | `net statistics workstation \| find "since"` |
| Empty the Recycle Bin | `powershell -c "Clear-RecycleBin -Force"` |
| Close every window of an app | `taskkill /im chrome.exe /f` |
| Turn Wi-Fi off then on | `netsh interface set interface "Wi-Fi" disabled` then `enabled` |
| Your public IP address | `curl ifconfig.me` |

(Wi-Fi off/on asks to run as administrator.)

**Even more**

| Does | Line |
|---|---|
| Battery health report (how worn it is) | `powercfg /batteryreport` |
| See the Wi-Fi password you're on | `netsh wlan show profile name="Wi-Fi" key=clear` |
| Free up disk space | `cleanmgr` |
| See what slows startup | `taskmgr /0 /startup` |
| Fix a frozen taskbar | `taskkill /f /im explorer.exe` then `start explorer` |
| Fix internet hiccups (clear DNS) | `ipconfig /flushdns` |

(Battery report saves an html file - it tells you the path.)
## My taskbar (step by step)

Makes the taskbar a thin dark strip that hides, with the battery and time on it. Swipe up on the strip to open the taskbar. (Needs PowerShell 7, which is on my apps page.)

**Step 1 — thin strip that hides:**

```
powershell -c "$p='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3';$v=(Get-ItemProperty $p).Settings;$v[8]=3;Set-ItemProperty $p -Name Settings -Value $v;Stop-Process -Name explorer -Force"
```

**Step 2 — battery and time on the strip:**

```
curl -Lo %TEMP%\strip.ps1 https://github.com/dedaralyas/cmd/raw/main/taskbar/install.ps1 && powershell -ExecutionPolicy Bypass -File %TEMP%\strip.ps1
```

The strip starts with Windows every time.

**Undo — normal taskbar back:**

```
powershell -c "$p='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3';$v=(Get-ItemProperty $p).Settings;$v[8]=2;Set-ItemProperty $p -Name Settings -Value $v;Stop-Process -Name explorer -Force"
```

**Undo — remove the battery/time strip:**

```
del "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Strip clock.lnk" & rmdir /s /q "%LOCALAPPDATA%\StripClock"
```
**Be careful:** never paste `del`, `rd`, `format` or `diskpart` from the internet. They can erase files for good.

