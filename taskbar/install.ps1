# Installs the battery + time strip clock. Run with Windows PowerShell.
param([string]$Dir = "$env:LOCALAPPDATA\StripClock", [string]$Startup = [Environment]::GetFolderPath('Startup'))
$ErrorActionPreference = 'Stop'
$base = 'https://github.com/dedaralyas/cmd/raw/main/taskbar'
New-Item -ItemType Directory -Force $Dir | Out-Null
foreach ($n in 'stripclock.ps1','notify.ps1') { curl.exe -sL "$base/$n" -o (Join-Path $Dir $n) }
$pwsh = "$env:LOCALAPPDATA\Microsoft\WindowsApps\pwsh.exe"
if (-not (Test-Path $pwsh)) { $pwsh = (Get-Command pwsh -EA SilentlyContinue).Source }
if (-not $pwsh) { Write-Host "Install PowerShell 7 first (it is on your apps page), then run this again."; return }
$lnk = Join-Path $Startup 'Strip clock.lnk'
$w = New-Object -ComObject WScript.Shell; $sc = $w.CreateShortcut($lnk)
$sc.TargetPath = "$env:WINDIR\System32\conhost.exe"
$sc.Arguments = "--headless `"$pwsh`" -NoProfile -STA -ExecutionPolicy Bypass -File `"$(Join-Path $Dir 'stripclock.ps1')`""
$sc.WindowStyle = 7; $sc.Save()
Start-Process $env:WINDIR\System32\conhost.exe -ArgumentList "--headless","`"$pwsh`"","-NoProfile","-STA","-ExecutionPolicy","Bypass","-File","`"$(Join-Path $Dir 'stripclock.ps1')`""
Write-Host "Done. Battery and time are on the taskbar strip, and it will start with Windows."