[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$scriptRoot = $PSScriptRoot
$packageRoot = Split-Path -Parent $scriptRoot
$vbsPath = Join-Path $scriptRoot "launch-chatgpt-zh-cn.vbs"
$launcherPath = Join-Path $scriptRoot "launch-chatgpt-zh-cn.ps1"
$iconPath = Join-Path $packageRoot "assets\chatgpt-app-light.ico"
$backupRoot = Join-Path $packageRoot "backup"
$desktop = Join-Path $env:USERPROFILE "Desktop"
$desktopLink = Join-Path $desktop "ChatGPT.lnk"
$desktopBackup = Join-Path $backupRoot "ChatGPT-原始快捷方式.lnk"
$startMenu = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
$startMenuLink = Join-Path $startMenu "ChatGPT 中文.lnk"
$startupLink = Join-Path $startMenu "Startup\ChatGPT 中文.lnk"

foreach ($path in @($vbsPath, $launcherPath, $iconPath)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Required file is missing: $path"
    }
}

New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
if ((Test-Path -LiteralPath $desktopLink) -and
    -not (Test-Path -LiteralPath $desktopBackup)) {
    Copy-Item -LiteralPath $desktopLink -Destination $desktopBackup -Force
}

$shell = New-Object -ComObject WScript.Shell
function New-PatchedShortcut {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Description
    )

    $shortcut = $shell.CreateShortcut($Path)
    $shortcut.TargetPath = "C:\Windows\System32\wscript.exe"
    $shortcut.Arguments = '"' + $vbsPath + '"'
    $shortcut.WorkingDirectory = $packageRoot
    $shortcut.IconLocation = $iconPath + ",0"
    $shortcut.Description = $Description
    $shortcut.Save()
}

New-PatchedShortcut $desktopLink "ChatGPT（简体中文）"
New-PatchedShortcut $startMenuLink "ChatGPT（简体中文）"
New-PatchedShortcut $startupLink "在登录时启动 ChatGPT 中文版"

Write-Host "Installed ChatGPT Simplified Chinese launcher."
Write-Host "Desktop: $desktopLink"
Write-Host "Start menu: $startMenuLink"
Write-Host "Startup: $startupLink"
Write-Host "Keep this package folder in place because shortcuts point to it."
