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

**Be careful:** never paste `del`, `rd`, `format` or `diskpart` from the internet. They can erase files for good.
