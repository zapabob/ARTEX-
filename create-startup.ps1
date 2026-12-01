
$WScriptShell = New-Object -ComObject WScript.Shell
$Shortcut = $WScriptShell.CreateShortcut("$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\ARTEX-Auto.lnk")
$Shortcut.TargetPath = "C:\Users\downl\Documents\New project\artex-mirror\auto-start-artex.bat"
$Shortcut.WorkingDirectory = "C:\Users\downl\Documents\New project\artex-mirror"
$Shortcut.Save()
Write-Host "Shortcut created successfully"
