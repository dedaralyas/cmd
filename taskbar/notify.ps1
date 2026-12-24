param([string]$Title, [string]$Text)
# Shows one Windows notification. Run with Windows PowerShell 5.1.
$id = 'Grace.Battery'; $k = "HKCU:\Software\Classes\AppUserModelId\$id"
if (-not (Test-Path $k)) { $null = New-Item $k -Force; $null = New-ItemProperty $k DisplayName -Value 'Battery' }
$null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
$null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom, ContentType = WindowsRuntime]
$x = New-Object Windows.Data.Xml.Dom.XmlDocument
$x.LoadXml("<toast scenario='reminder'><visual><binding template='ToastGeneric'><text>$([Security.SecurityElement]::Escape($Title))</text><text>$([Security.SecurityElement]::Escape($Text))</text></binding></visual><actions><action content='OK' arguments='dismiss' activationType='system'/></actions></toast>")
$n = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($id)
"setting: $($n.Setting)"
# stays on screen until OK is tapped (scenario "reminder"); a new one replaces the old one
$o = New-Object Windows.UI.Notifications.ToastNotification $x
[Windows.UI.Notifications.ToastNotificationManager]::History.Clear($id)
$o.Tag = 'battery'; $n.Show($o)
Start-Sleep 2