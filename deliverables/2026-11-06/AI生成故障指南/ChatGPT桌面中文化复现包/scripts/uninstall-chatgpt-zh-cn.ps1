[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$packageRoot = Split-Path -Parent $PSScriptRoot
$desktop = Join-Path $env:USERPROFILE "Desktop"
$startMenu = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
$desktopLink = Join-Path $desktop "ChatGPT.lnk"
$desktopBackup = Join-Path $packageRoot "backup\ChatGPT-原始快捷方式.lnk"
$startMenuLink = Join-Path $startMenu "ChatGPT 中文.lnk"
$startupLink = Join-Path $startMenu "Startup\ChatGPT 中文.lnk"

foreach ($path in @($startupLink, $startMenuLink)) {
    if (Test-Path -LiteralPath $path) {
        Remove-Item -LiteralPath $path -Force
    }
}

if (Test-Path -LiteralPath $desktopBackup) {
    Copy-Item -LiteralPath $desktopBackup -Destination $desktopLink -Force
}

Write-Host "ChatGPT 中文启动入口已移除。"
Write-Host "补丁程序与日志仍保留在：$packageRoot"
