# Creates a "Claude Code" shortcut on the Desktop that opens Windows Terminal
# in the user's home directory and runs `claude`, using claude.ico as the icon.
$ErrorActionPreference = 'Stop'

$here     = $PSScriptRoot
$icon     = Join-Path $here 'claude.ico'
$launcher = Join-Path $here 'launch-claude.cmd'
$desktop  = [Environment]::GetFolderPath('Desktop')
$lnkPath  = Join-Path $desktop 'Claude Code.lnk'

$wt = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\wt.exe'
$useWT = Test-Path $wt

$wsh      = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut($lnkPath)

if ($useWT) {
    $shortcut.TargetPath       = $wt
    $shortcut.Arguments        = '-d "%USERPROFILE%" cmd /k claude'
    $shortcut.WorkingDirectory = "$env:USERPROFILE"
} else {
    $shortcut.TargetPath       = $launcher
    $shortcut.WorkingDirectory = "$env:USERPROFILE"
}
$shortcut.IconLocation = "$icon,0"
$shortcut.Description  = 'Launch Claude Code'
$shortcut.WindowStyle  = 1
$shortcut.Save()

Write-Host "Shortcut created: $lnkPath"
if ($useWT) { Write-Host "(Using Windows Terminal)" } else { Write-Host "(Using cmd launcher)" }
