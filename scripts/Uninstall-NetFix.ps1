#requires -Version 5.1
<#
.SYNOPSIS
    Remove the current-user install of 上网一键修复 (NetFix).
.DESCRIPTION
    Deletes Desktop and Start Menu shortcuts and the files under
    %LOCALAPPDATA%\NetFix. Does not change the system proxy or environment
    variables (those may still be needed by other software).
.PARAMETER KeepUserData
    Leave config.yaml, settings.json, and logs in place.
#>
[CmdletBinding()]
param(
    [switch]$KeepUserData
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

function Test-ZhCulture {
    try { return ([System.Globalization.CultureInfo]::CurrentUICulture.Name -like 'zh*') } catch { return $true }
}
$zh = Test-ZhCulture
$dest = Join-Path $env:LOCALAPPDATA 'NetFix'
$display = '上网一键修复'

$shortcutPaths = @()
$desktop = [Environment]::GetFolderPath('Desktop')
if ($desktop) { $shortcutPaths += Join-Path $desktop "$display.lnk" }
$programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$shortcutPaths += Join-Path $programs "$display.lnk"

foreach ($p in $shortcutPaths) {
    if (Test-Path $p) {
        Remove-Item $p -Force -ErrorAction SilentlyContinue
        Write-Host $(if ($zh) { "已删除快捷方式：$p" } else { "Removed shortcut: $p" })
    }
}

if (Test-Path $dest) {
    if ($KeepUserData) {
        Get-ChildItem -Path $dest -Force | Where-Object {
            $_.Name -notin @('config.yaml', 'config.yml', 'config.json', 'settings.json', 'logs')
        } | ForEach-Object { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
        Write-Host $(if ($zh) { "已卸载程序文件，并保留 $dest 中的配置和日志。" } else { "Program files removed. Config and logs kept in $dest." })
    } else {
        Remove-Item $dest -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host $(if ($zh) { "已删除 $dest。" } else { "Removed $dest." })
    }
} else {
    Write-Host $(if ($zh) { '没有找到安装目录，可能已经卸载。' } else { 'Install directory not found; it may already have been removed.' })
}

Write-Host $(if ($zh) {
    '卸载不会改动系统代理或环境变量。若要重新对齐，请再次安装后运行「一键修复」。'
} else {
    'Uninstall does not change the system proxy or environment variables. Reinstall and run One-click repair if you need to realign them.'
})
