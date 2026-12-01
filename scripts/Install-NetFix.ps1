#requires -Version 5.1
<#
.SYNOPSIS
    Install 上网一键修复 (NetFix) for the current user.
.DESCRIPTION
    Copies the program to %LOCALAPPDATA%\NetFix and creates Desktop and
    Start Menu shortcuts. Does not require administrator rights. An existing
    user config.yaml is never overwritten.
.PARAMETER NoShortcut
    Skip creating Desktop and Start Menu shortcuts.
.PARAMETER Launch
    Start NetFix after installation.
#>
[CmdletBinding()]
param(
    [switch]$NoShortcut,
    [switch]$Launch
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-RepoRoot {
    $here = $PSScriptRoot
    if ([string]::IsNullOrWhiteSpace($here)) {
        $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    }
    $root = Split-Path -Parent $here
    if (Test-Path (Join-Path $root 'src\NetFix.ps1')) { return $root }
    if (Test-Path (Join-Path $here 'src\NetFix.ps1')) { return $here }
    if (Test-Path (Join-Path $here 'NetFix.ps1')) { return $here }
    throw "Cannot find the NetFix project files. Run this script from a copy of the repository."
}

function Test-ZhCulture {
    try {
        $name = [System.Globalization.CultureInfo]::CurrentUICulture.Name
        return ($name -like 'zh*')
    } catch { return $true }
}

$zh = Test-ZhCulture
$root = Get-RepoRoot
$srcDir = if (Test-Path (Join-Path $root 'src\NetFix.ps1')) { Join-Path $root 'src' } else { $root }
$assetDir = Join-Path $root 'assets'
$dest = Join-Path $env:LOCALAPPDATA 'NetFix'

Write-Host $(if ($zh) { "正在安装「上网一键修复」到：$dest" } else { "Installing NetFix to: $dest" })

if (-not (Test-Path $dest)) {
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
}

$files = @(
    'NetFix.ps1',
    'NetFix.I18n.ps1',
    'NetFix.Core.ps1',
    'NetFix.UI.ps1',
    'Start-NetFix.vbs'
)
foreach ($name in $files) {
    $from = Join-Path $srcDir $name
    if (-not (Test-Path $from)) { throw "Missing file: $from" }
    Copy-Item -Path $from -Destination (Join-Path $dest $name) -Force
}

$iconSrc = Join-Path $assetDir 'NetFix.ico'
$pngSrc  = Join-Path $assetDir 'NetFix.png'
if (Test-Path $iconSrc) { Copy-Item $iconSrc (Join-Path $dest 'NetFix.ico') -Force }
if (Test-Path $pngSrc)  { Copy-Item $pngSrc  (Join-Path $dest 'NetFix.png') -Force }

$exampleSrc = Join-Path $root 'config.example.yaml'
if (Test-Path $exampleSrc) {
    Copy-Item $exampleSrc (Join-Path $dest 'config.example.yaml') -Force
}

# Never overwrite a user's existing config
# (config.yaml is created only by the user)

Set-Content -Path (Join-Path $dest 'version.txt') -Value '1.0.0' -Encoding ASCII

# Files downloaded from GitHub may be marked as from the Internet
Get-ChildItem -Path $dest -File -ErrorAction SilentlyContinue | ForEach-Object {
    try { Unblock-File -Path $_.FullName -ErrorAction SilentlyContinue } catch {}
}

function Install-Shortcut([string]$path, [string]$title) {
    $vbs = Join-Path $dest 'Start-NetFix.vbs'
    $ico = Join-Path $dest 'NetFix.ico'
    $w = New-Object -ComObject WScript.Shell
    $sc = $w.CreateShortcut($path)
    $sc.TargetPath = (Join-Path $env:SystemRoot 'System32\wscript.exe')
    $sc.Arguments = "`"$vbs`""
    $sc.WorkingDirectory = $dest
    $sc.WindowStyle = 7
    $sc.Description = $title
    if (Test-Path $ico) { $sc.IconLocation = $ico }
    $sc.Save()
}

$display = '上网一键修复'
if (-not $NoShortcut) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    if ($desktop) {
        Install-Shortcut (Join-Path $desktop "$display.lnk") $display
    }
    $programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
    if (-not (Test-Path $programs)) { New-Item -ItemType Directory -Path $programs -Force | Out-Null }
    Install-Shortcut (Join-Path $programs "$display.lnk") $display
    Write-Host $(if ($zh) { '已创建桌面和开始菜单快捷方式。' } else { 'Desktop and Start Menu shortcuts created.' })
}

Write-Host $(if ($zh) {
    @"
安装完成。

以后如果 Codex、浏览器或游戏连不上网，双击桌面上的「上网一键修复」，再点「一键修复」。
本工具不会在未得到你同意时关闭系统代理，也不会删除应用的登录数据。

可选配置示例：$dest\config.example.yaml
卸载：在项目里运行 scripts\Uninstall-NetFix.ps1
"@
} else {
    @"
Installation complete.

If a browser, terminal, or app cannot get online, open "上网一键修复" from the Desktop and click One-click repair.
NetFix will not turn the system proxy off unless you ask, and it will not delete app login data.

Optional config example: $dest\config.example.yaml
Uninstall: run scripts\Uninstall-NetFix.ps1 from the project.
"@
})

if ($Launch) {
    $vbs = Join-Path $dest 'Start-NetFix.vbs'
    Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\wscript.exe') -ArgumentList "`"$vbs`""
}
