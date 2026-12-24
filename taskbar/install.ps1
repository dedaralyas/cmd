# Installs the taskbar strip: battery + time, and tap-to-open. Run with Windows PowerShell.
param([string]$Root = $env:LOCALAPPDATA, [string]$Startup = [Environment]::GetFolderPath('Startup'))
$ErrorActionPreference = 'Stop'
$base = 'https://github.com/dedaralyas/cmd/raw/main/taskbar'
$pwsh = "$env:LOCALAPPDATA\Microsoft\WindowsApps\pwsh.exe"
if (-not (Test-Path $pwsh)) { $pwsh = (Get-Command pwsh -EA SilentlyContinue).Source }
if (-not $pwsh) { Write-Host "Install PowerShell 7 first (it is on your apps page), then run this again."; return }
$w = New-Object -ComObject WScript.Shell
function Setup($dir, $main, [string[]]$files, $lnkName) {
  New-Item -ItemType Directory -Force $dir | Out-Null
  foreach ($n in $files) { curl.exe -sL "$base/$n" -o (Join-Path $dir $n) }
  $script = Join-Path $dir $main
  $args = "--headless `"$pwsh`" -NoProfile -STA -ExecutionPolicy Bypass -File `"$script`""
  $sc = $w.CreateShortcut((Join-Path $Startup "$lnkName.lnk"))
  $sc.TargetPath = "$env:WINDIR\System32\conhost.exe"; $sc.Arguments = $args; $sc.WindowStyle = 7; $sc.Save()
  Start-Process $env:WINDIR\System32\conhost.exe -ArgumentList "--headless", "`"$pwsh`"", "-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-File", "`"$script`""
}
Setup (Join-Path $Root 'StripClock') 'stripclock.ps1' @('stripclock.ps1','notify.ps1') 'Strip clock'
Setup (Join-Path $Root 'TapStrip')  'tapstrip.ps1'   @('tapstrip.ps1')               'Taskbar tap'
Write-Host "Done. Battery and time are on the strip, and a tap on the strip opens the taskbar. Both start with Windows."
