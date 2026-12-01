#requires -Version 5.1
# Visual UI for 上网一键修复 (NetFix).

Set-StrictMode -Version Latest

$script:CBg      = [System.Drawing.Color]::FromArgb(245, 247, 250)
$script:CCard    = [System.Drawing.Color]::White
$script:CLine    = [System.Drawing.Color]::FromArgb(226, 232, 240)
$script:CText    = [System.Drawing.Color]::FromArgb(30, 41, 55)
$script:CMuted   = [System.Drawing.Color]::FromArgb(100, 116, 139)
$script:CAccent  = [System.Drawing.Color]::FromArgb(29, 78, 216)
$script:CAccent2 = [System.Drawing.Color]::FromArgb(30, 64, 175)
$script:COk      = [System.Drawing.Color]::FromArgb(21, 128, 61)
$script:CBad     = [System.Drawing.Color]::FromArgb(185, 28, 28)
$script:CWarn    = [System.Drawing.Color]::FromArgb(180, 83, 9)
$script:CTipBg   = [System.Drawing.Color]::FromArgb(255, 251, 235)
$script:CTipBd   = [System.Drawing.Color]::FromArgb(253, 230, 138)
$script:CLogBg   = [System.Drawing.Color]::FromArgb(15, 23, 42)
$script:CLogFg   = [System.Drawing.Color]::FromArgb(226, 232, 240)
$script:CBtn     = [System.Drawing.Color]::FromArgb(241, 245, 249)
$script:CBtnBd   = [System.Drawing.Color]::FromArgb(203, 213, 225)
$script:CHeader  = [System.Drawing.Color]::FromArgb(15, 23, 42)
$script:CSub     = [System.Drawing.Color]::FromArgb(191, 219, 254)
$script:CChoice  = [System.Drawing.Color]::FromArgb(239, 246, 255)

function Get-UiFont {
    param(
        [float]$Size,
        [System.Drawing.FontStyle]$Style = [System.Drawing.FontStyle]::Regular
    )
    foreach ($name in @('Microsoft YaHei UI', 'Microsoft YaHei', 'Segoe UI')) {
        try { return New-Object System.Drawing.Font $name, $Size, $Style } catch {}
    }
    return New-Object System.Drawing.Font 'Tahoma', $Size, $Style
}

function Show-NetInfo([string]$Text, [string]$Icon = 'Information') {
    [void][System.Windows.Forms.MessageBox]::Show(
        $Text,
        (T 'ProductName'),
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::$Icon
    )
}

function Show-NetYesNo([string]$Text, [string]$Title) {
    if ([string]::IsNullOrWhiteSpace($Title)) { $Title = T 'ProductName' }
    return [System.Windows.Forms.MessageBox]::Show(
        $Text,
        $Title,
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question
    )
}

function Get-SelectedPortFromUi {
    foreach ($r in @($script:ProxyRadios)) {
        if ($r -and -not $r.IsDisposed -and $r.Visible -and $r.Checked) {
            return [int]$r.Tag
        }
    }
    if ($script:LastDiagnosis -and $script:LastDiagnosis.Preferred) {
        return [int]$script:LastDiagnosis.Preferred
    }
    return $null
}

function New-SecButton([string]$Text) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.Font = $script:FontSmall
    $b.AutoSize = $true
    $b.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
    $b.MinimumSize = New-Object System.Drawing.Size(110, 36)
    $b.Padding = New-Object System.Windows.Forms.Padding(10, 4, 10, 4)
    $b.Margin = New-Object System.Windows.Forms.Padding(0, 0, 8, 0)
    $b.FlatStyle = 'Flat'
    $b.BackColor = $script:CBtn
    $b.ForeColor = $script:CText
    $b.FlatAppearance.BorderColor = $script:CBtnBd
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    $script:BtnRow.Controls.Add($b)
    return $b
}

function Initialize-NetFixUi {
    $script:FontTitle = Get-UiFont 18 ([System.Drawing.FontStyle]::Bold)
    $script:FontSub   = Get-UiFont 9.5
    $script:FontBody  = Get-UiFont 9.5
    $script:FontItem  = Get-UiFont 9.5
    $script:FontBold  = Get-UiFont 9.5 ([System.Drawing.FontStyle]::Bold)
    $script:FontBtn   = Get-UiFont 12 ([System.Drawing.FontStyle]::Bold)
    $script:FontSmall = Get-UiFont 9
    $script:FontLog   = Get-UiFont 8.5
    $script:FontDot   = Get-UiFont 12 ([System.Drawing.FontStyle]::Bold)
    $script:FontLang  = Get-UiFont 8.5

    $form = New-Object System.Windows.Forms.Form
    $form.Text = T 'WindowTitle'
    $form.StartPosition = 'CenterScreen'
    $form.Size = New-Object System.Drawing.Size(880, 800)
    $form.MinimumSize = New-Object System.Drawing.Size(820, 700)
    $form.BackColor = $script:CBg
    $form.Font = $script:FontBody
    $form.ForeColor = $script:CText
    $form.KeyPreview = $true
    $script:MainForm = $form

    $ico = Get-NetFixAssetPath 'NetFix.ico'
    if ($ico) {
        try { $form.Icon = New-Object System.Drawing.Icon $ico } catch {}
    }

    $header = New-Object System.Windows.Forms.Panel
    $header.Dock = 'Top'
    $header.Height = 92
    $header.BackColor = $script:CHeader
    $script:Header = $header

    $iconBox = New-Object System.Windows.Forms.PictureBox
    $iconBox.Size = New-Object System.Drawing.Size(44, 44)
    $iconBox.Location = New-Object System.Drawing.Point(22, 22)
    $iconBox.SizeMode = 'Zoom'
    $iconBox.BackColor = [System.Drawing.Color]::Transparent
    $png = Get-NetFixAssetPath 'NetFix.png'
    if (-not $png) { $png = Get-NetFixAssetPath 'NetFix.ico' }
    if ($png) {
        try { $iconBox.Image = [System.Drawing.Image]::FromFile($png) } catch {}
    }
    $header.Controls.Add($iconBox)
    $script:HeaderIcon = $iconBox

    $lblTitle = New-Object System.Windows.Forms.Label
    $lblTitle.Text = T 'ProductName'
    $lblTitle.ForeColor = [System.Drawing.Color]::White
    $lblTitle.Font = $script:FontTitle
    $lblTitle.Location = New-Object System.Drawing.Point(76, 14)
    $lblTitle.AutoSize = $true
    $header.Controls.Add($lblTitle)
    $script:LblTitle = $lblTitle

    $lblSub = New-Object System.Windows.Forms.Label
    $lblSub.Text = T 'Subtitle'
    $lblSub.ForeColor = $script:CSub
    $lblSub.Font = $script:FontSub
    $lblSub.Location = New-Object System.Drawing.Point(78, 52)
    $lblSub.AutoSize = $false
    $lblSub.Size = New-Object System.Drawing.Size(620, 28)
    $lblSub.Anchor = 'Top,Left,Right'
    $header.Controls.Add($lblSub)
    $script:LblSub = $lblSub

    $langPanel = New-Object System.Windows.Forms.FlowLayoutPanel
    $langPanel.AutoSize = $true
    $langPanel.WrapContents = $false
    $langPanel.Anchor = 'Top,Right'
    $langPanel.BackColor = $script:CHeader
    $langPanel.Location = New-Object System.Drawing.Point(700, 14)
    $header.Controls.Add($langPanel)
    $script:LangPanel = $langPanel

    $lnkZh = New-Object System.Windows.Forms.LinkLabel
    $lnkZh.Text = T 'LangZh'
    $lnkZh.Font = $script:FontLang
    $lnkZh.AutoSize = $true
    $lnkZh.LinkColor = [System.Drawing.Color]::FromArgb(191, 219, 254)
    $lnkZh.ActiveLinkColor = [System.Drawing.Color]::White
    $lnkZh.VisitedLinkColor = [System.Drawing.Color]::FromArgb(191, 219, 254)
    $lnkZh.Margin = New-Object System.Windows.Forms.Padding(0, 4, 0, 0)
    $lnkZh.LinkBehavior = 'HoverUnderline'
    $langPanel.Controls.Add($lnkZh)
    $script:LnkZh = $lnkZh

    $sep = New-Object System.Windows.Forms.Label
    $sep.Text = ' | '
    $sep.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
    $sep.Font = $script:FontLang
    $sep.AutoSize = $true
    $sep.Margin = New-Object System.Windows.Forms.Padding(0, 4, 0, 0)
    $langPanel.Controls.Add($sep)

    $lnkEn = New-Object System.Windows.Forms.LinkLabel
    $lnkEn.Text = T 'LangEn'
    $lnkEn.Font = $script:FontLang
    $lnkEn.AutoSize = $true
    $lnkEn.LinkColor = [System.Drawing.Color]::FromArgb(191, 219, 254)
    $lnkEn.ActiveLinkColor = [System.Drawing.Color]::White
    $lnkEn.VisitedLinkColor = [System.Drawing.Color]::FromArgb(191, 219, 254)
    $lnkEn.Margin = New-Object System.Windows.Forms.Padding(0, 4, 0, 0)
    $lnkEn.LinkBehavior = 'HoverUnderline'
    $langPanel.Controls.Add($lnkEn)
    $script:LnkEn = $lnkEn

    $main = New-Object System.Windows.Forms.Panel
    $main.Dock = 'Fill'
    $main.Padding = New-Object System.Windows.Forms.Padding(20, 16, 20, 16)
    $main.BackColor = $script:CBg
    $script:MainPanel = $main

    # Fill first, then Top, so the header keeps its space
    $form.Controls.Add($main)
    $form.Controls.Add($header)

    $statusCard = New-Object System.Windows.Forms.Panel
    $statusCard.Location = New-Object System.Drawing.Point(20, 12)
    $statusCard.Size = New-Object System.Drawing.Size(820, 250)
    $statusCard.Anchor = 'Top,Left,Right'
    $statusCard.BackColor = $script:CCard
    $main.Controls.Add($statusCard)
    $script:StatusCard = $statusCard

    $statusHead = New-Object System.Windows.Forms.Label
    $statusHead.Text = T 'StatusHead'
    $statusHead.Font = $script:FontBold
    $statusHead.Location = New-Object System.Drawing.Point(18, 12)
    $statusHead.AutoSize = $true
    $statusCard.Controls.Add($statusHead)
    $script:StatusHead = $statusHead

    $lblSummary = New-Object System.Windows.Forms.Label
    $lblSummary.Text = T 'Refreshing'
    $lblSummary.Font = $script:FontBody
    $lblSummary.ForeColor = $script:CMuted
    $lblSummary.Location = New-Object System.Drawing.Point(18, 36)
    $lblSummary.Size = New-Object System.Drawing.Size(640, 22)
    $lblSummary.Anchor = 'Top,Left,Right'
    $statusCard.Controls.Add($lblSummary)
    $script:LblSummary = $lblSummary

    $btnRefresh = New-Object System.Windows.Forms.Button
    $btnRefresh.Text = T 'RefreshBtn'
    $btnRefresh.Font = $script:FontSmall
    $btnRefresh.Location = New-Object System.Drawing.Point(700, 14)
    $btnRefresh.Size = New-Object System.Drawing.Size(108, 32)
    $btnRefresh.Anchor = 'Top,Right'
    $btnRefresh.FlatStyle = 'Flat'
    $btnRefresh.BackColor = $script:CBtn
    $btnRefresh.FlatAppearance.BorderColor = $script:CBtnBd
    $btnRefresh.Cursor = [System.Windows.Forms.Cursors]::Hand
    $statusCard.Controls.Add($btnRefresh)
    $script:BtnRefresh = $btnRefresh

    $itemPanel = New-Object System.Windows.Forms.Panel
    $itemPanel.Location = New-Object System.Drawing.Point(12, 62)
    $itemPanel.Size = New-Object System.Drawing.Size(796, 178)
    $itemPanel.Anchor = 'Top,Left,Right,Bottom'
    $itemPanel.AutoScroll = $true
    $itemPanel.BackColor = $script:CCard
    $statusCard.Controls.Add($itemPanel)
    $script:ItemPanel = $itemPanel

    $choicePanel = New-Object System.Windows.Forms.Panel
    $choicePanel.Location = New-Object System.Drawing.Point(20, 270)
    $choicePanel.Size = New-Object System.Drawing.Size(820, 58)
    $choicePanel.Anchor = 'Top,Left,Right'
    $choicePanel.BackColor = $script:CChoice
    $choicePanel.Visible = $false
    $main.Controls.Add($choicePanel)
    $script:ChoicePanel = $choicePanel

    $lblChoice = New-Object System.Windows.Forms.Label
    $lblChoice.Text = T 'ChoiceLabel'
    $lblChoice.Location = New-Object System.Drawing.Point(16, 6)
    $lblChoice.AutoSize = $true
    $lblChoice.Font = $script:FontSmall
    $choicePanel.Controls.Add($lblChoice)
    $script:LblChoice = $lblChoice

    $radioHost = New-Object System.Windows.Forms.FlowLayoutPanel
    $radioHost.Location = New-Object System.Drawing.Point(10, 26)
    $radioHost.Size = New-Object System.Drawing.Size(800, 28)
    $radioHost.Anchor = 'Top,Left,Right'
    $radioHost.BackColor = $script:CChoice
    $radioHost.WrapContents = $true
    $choicePanel.Controls.Add($radioHost)
    $script:RadioHost = $radioHost
    $script:ProxyRadios = @()

    $tipBox = New-Object System.Windows.Forms.Panel
    $tipBox.Location = New-Object System.Drawing.Point(20, 270)
    $tipBox.Size = New-Object System.Drawing.Size(820, 64)
    $tipBox.Anchor = 'Top,Left,Right'
    $tipBox.BackColor = $script:CTipBg
    $tipBox.Visible = $false
    $main.Controls.Add($tipBox)
    $script:TipBox = $tipBox

    $lblTip = New-Object System.Windows.Forms.Label
    $lblTip.Location = New-Object System.Drawing.Point(14, 8)
    $lblTip.Size = New-Object System.Drawing.Size(792, 48)
    $lblTip.Anchor = 'Top,Left,Right'
    $lblTip.Font = $script:FontSmall
    $lblTip.ForeColor = [System.Drawing.Color]::FromArgb(120, 53, 15)
    $tipBox.Controls.Add($lblTip)
    $script:LblTip = $lblTip

    $btnFix = New-Object System.Windows.Forms.Button
    $btnFix.Text = T 'Fix'
    $btnFix.Font = $script:FontBtn
    $btnFix.Size = New-Object System.Drawing.Size(820, 52)
    $btnFix.Location = New-Object System.Drawing.Point(20, 344)
    $btnFix.Anchor = 'Top,Left,Right'
    $btnFix.BackColor = $script:CAccent
    $btnFix.ForeColor = [System.Drawing.Color]::White
    $btnFix.FlatStyle = 'Flat'
    $btnFix.FlatAppearance.BorderSize = 0
    $btnFix.Cursor = [System.Windows.Forms.Cursors]::Hand
    $main.Controls.Add($btnFix)
    $script:BtnFix = $btnFix

    $btnRow = New-Object System.Windows.Forms.FlowLayoutPanel
    $btnRow.Location = New-Object System.Drawing.Point(20, 408)
    $btnRow.Size = New-Object System.Drawing.Size(820, 44)
    $btnRow.Anchor = 'Top,Left,Right'
    $btnRow.BackColor = $script:CBg
    $btnRow.WrapContents = $true
    $main.Controls.Add($btnRow)
    $script:BtnRow = $btnRow

    $script:BtnSync = New-SecButton (T 'SyncOnly')
    $script:BtnOpen = New-SecButton (T 'OpenClient')
    $script:BtnHelium = New-SecButton (T 'ResetCodexCache')
    $script:BtnSteam = New-SecButton (T 'RestartSteam')
    $script:BtnAdvanced = New-SecButton (T 'Advanced')
    $script:CustomRestartButtons = @()

    $advMenu = New-Object System.Windows.Forms.ContextMenuStrip
    $itemDisable = $advMenu.Items.Add((T 'DisableSysProxy'))
    $itemLogs    = $advMenu.Items.Add((T 'OpenLogFolder'))
    $itemConfig  = $advMenu.Items.Add((T 'OpenConfigFolder'))
    [void]$advMenu.Items.Add('-')
    $itemAbout   = $advMenu.Items.Add((T 'About'))
    $script:AdvMenu = $advMenu
    $script:MenuDisable = $itemDisable
    $script:MenuLogs = $itemLogs
    $script:MenuConfig = $itemConfig
    $script:MenuAbout = $itemAbout

    $logCard = New-Object System.Windows.Forms.Panel
    $logCard.Location = New-Object System.Drawing.Point(20, 460)
    $logCard.Size = New-Object System.Drawing.Size(820, 180)
    $logCard.Anchor = 'Top,Bottom,Left,Right'
    $logCard.BackColor = $script:CLogBg
    $main.Controls.Add($logCard)
    $script:LogCard = $logCard

    $lblLog = New-Object System.Windows.Forms.Label
    $lblLog.Text = $(if ($script:Lang -eq 'en') { 'Log' } else { '运行日志' })
    $lblLog.ForeColor = [System.Drawing.Color]::FromArgb(148, 163, 184)
    $lblLog.Font = $script:FontSmall
    $lblLog.Location = New-Object System.Drawing.Point(12, 6)
    $lblLog.AutoSize = $true
    $logCard.Controls.Add($lblLog)
    $script:LblLog = $lblLog

    $logBox = New-Object System.Windows.Forms.TextBox
    $logBox.Multiline = $true
    $logBox.ReadOnly = $true
    $logBox.ScrollBars = 'Vertical'
    $logBox.BorderStyle = 'None'
    $logBox.BackColor = $script:CLogBg
    $logBox.ForeColor = $script:CLogFg
    $logBox.Font = $script:FontLog
    $logBox.Location = New-Object System.Drawing.Point(12, 28)
    $logBox.Size = New-Object System.Drawing.Size(796, 144)
    $logBox.Anchor = 'Top,Bottom,Left,Right'
    $logCard.Controls.Add($logBox)
    $script:LogBox = $logBox

    $lnkZh.Add_LinkClicked({ Set-UiLanguage 'zh' })
    $lnkEn.Add_LinkClicked({ Set-UiLanguage 'en' })
    $btnRefresh.Add_Click({ Invoke-Refresh })
    $btnFix.Add_Click({ Invoke-PrimaryAction })
    $script:BtnSync.Add_Click({ Invoke-SyncOnly })
    $script:BtnOpen.Add_Click({ Invoke-OpenClient })
    $script:BtnHelium.Add_Click({ Invoke-HeliumReset })
    $script:BtnSteam.Add_Click({ Invoke-RestartSteam })
    $script:BtnAdvanced.Add_Click({
        $pt = $script:BtnAdvanced.Parent.PointToScreen((New-Object System.Drawing.Point($script:BtnAdvanced.Left, ($script:BtnAdvanced.Bottom))))
        $script:AdvMenu.Show($pt)
    })
    $itemDisable.Add_Click({ Invoke-DisableSystemProxy })
    $itemLogs.Add_Click({
        Ensure-NetFixDirs
        if (Test-Path $script:LogDir) { Start-Process explorer.exe $script:LogDir }
        else { Show-NetInfo (T 'LogFolderMissing') }
    })
    $itemConfig.Add_Click({
        Ensure-NetFixDirs
        Start-Process explorer.exe $script:InstallDir
    })
    $itemAbout.Add_Click({ Show-NetInfo (T 'AboutText' $script:Version) })

    $form.Add_Shown({
        Update-LangLinkStyle
        $headerW = $script:Header.ClientSize.Width
        $script:LangPanel.Location = New-Object System.Drawing.Point(($headerW - $script:LangPanel.Width - 16), 14)
        Invoke-Refresh
        Save-VerifySnapshot
    })
    $form.Add_Resize({
        $headerW = $script:Header.ClientSize.Width
        $script:LangPanel.Location = New-Object System.Drawing.Point(([Math]::Max(200, $headerW - $script:LangPanel.Width - 16)), 14)
        if ($script:LastDiagnosis) {
            $showChoice = ($script:LastDiagnosis.Alive.Count -gt 1)
            $showTip = -not [string]::IsNullOrWhiteSpace($script:LastDiagnosis.Tip)
            Update-LayoutForChoiceAndTip $showChoice $showTip
        }
    })

    return $form
}

function Update-LangLinkStyle {
    if ($script:Lang -eq 'zh') {
        $script:LnkZh.LinkColor = [System.Drawing.Color]::White
        $script:LnkZh.Font = Get-UiFont 8.5 ([System.Drawing.FontStyle]::Bold)
        $script:LnkEn.LinkColor = [System.Drawing.Color]::FromArgb(191, 219, 254)
        $script:LnkEn.Font = $script:FontLang
    } else {
        $script:LnkEn.LinkColor = [System.Drawing.Color]::White
        $script:LnkEn.Font = Get-UiFont 8.5 ([System.Drawing.FontStyle]::Bold)
        $script:LnkZh.LinkColor = [System.Drawing.Color]::FromArgb(191, 219, 254)
        $script:LnkZh.Font = $script:FontLang
    }
}

function Apply-StaticUiText {
    $script:MainForm.Text = T 'WindowTitle'
    $script:LblTitle.Text = T 'ProductName'
    $script:LblSub.Text = T 'Subtitle'
    $script:StatusHead.Text = T 'StatusHead'
    $script:BtnRefresh.Text = T 'RefreshBtn'
    $script:LblChoice.Text = T 'ChoiceLabel'
    $script:BtnFix.Text = T 'Fix'
    $script:BtnSync.Text = T 'SyncOnly'
    $script:BtnOpen.Text = T 'OpenClient'
    $script:BtnHelium.Text = T 'ResetCodexCache'
    $script:BtnSteam.Text = T 'RestartSteam'
    $script:BtnAdvanced.Text = T 'Advanced'
    $script:MenuDisable.Text = T 'DisableSysProxy'
    $script:MenuLogs.Text = T 'OpenLogFolder'
    $script:MenuConfig.Text = T 'OpenConfigFolder'
    $script:MenuAbout.Text = T 'About'
    $script:LblLog.Text = $(if ($script:Lang -eq 'en') { 'Log' } else { '运行日志' })
    $script:LnkZh.Text = T 'LangZh'
    $script:LnkEn.Text = T 'LangEn'
    Update-LangLinkStyle
}

function Set-UiLanguage([string]$Lang) {
    if ($Lang -notin @('zh', 'en')) { return }
    if ($script:Lang -eq $Lang) { return }
    $script:Lang = $Lang
    Save-SettingsFile $Lang
    Apply-StaticUiText
    if ($script:LastDiagnosis) {
        # Re-run diagnosis so item text follows the new language
        Invoke-Refresh
    }
}

function Clear-ItemPanel {
    $script:ItemPanel.Controls.Clear()
}

function Add-StatusRow {
    param([string]$Status, [string]$Title, [string]$Text, [int]$Y)
    $color = $script:COk
    if ($Status -eq 'bad') { $color = $script:CBad }
    elseif ($Status -eq 'warn') { $color = $script:CWarn }
    $dot = New-Object System.Windows.Forms.Label
    $dot.Text = [char]0x25CF
    $dot.ForeColor = $color
    $dot.Font = $script:FontDot
    $dot.Location = New-Object System.Drawing.Point(6, $Y)
    $dot.Size = New-Object System.Drawing.Size(22, 22)
    $script:ItemPanel.Controls.Add($dot)
    $t = New-Object System.Windows.Forms.Label
    $t.Text = ("{0}：{1}" -f $Title, $Text)
    if ($script:Lang -eq 'en') { $t.Text = ("{0}: {1}" -f $Title, $Text) }
    $t.ForeColor = $script:CText
    $t.Font = $script:FontItem
    $t.Location = New-Object System.Drawing.Point(30, ($Y + 2))
    $t.Size = New-Object System.Drawing.Size(740, 40)
    $t.Anchor = 'Top,Left,Right'
    $script:ItemPanel.Controls.Add($t)
    return 38
}

function Update-LayoutForChoiceAndTip {
    param([bool]$ShowChoice, [bool]$ShowTip)
    $y = 270
    $w = [Math]::Max(640, $script:MainPanel.ClientSize.Width - 40)
    $script:StatusCard.Width = $w
    if ($ShowChoice) {
        $script:ChoicePanel.Visible = $true
        $script:ChoicePanel.Location = New-Object System.Drawing.Point(20, $y)
        $script:ChoicePanel.Width = $w
        $y = $y + $script:ChoicePanel.Height + 8
    } else {
        $script:ChoicePanel.Visible = $false
    }
    if ($ShowTip) {
        $script:TipBox.Visible = $true
        $script:TipBox.Location = New-Object System.Drawing.Point(20, $y)
        $script:TipBox.Width = $w
        $y = $y + $script:TipBox.Height + 10
    } else {
        $script:TipBox.Visible = $false
    }
    $script:BtnFix.Location = New-Object System.Drawing.Point(20, $y)
    $script:BtnFix.Width = $w
    $y = $y + $script:BtnFix.Height + 12
    $script:BtnRow.Location = New-Object System.Drawing.Point(20, $y)
    $script:BtnRow.Width = $w
    $rowH = [Math]::Max(40, $script:BtnRow.PreferredSize.Height)
    $script:BtnRow.Height = $rowH
    $y = $y + $rowH + 12
    $script:LogCard.Location = New-Object System.Drawing.Point(20, $y)
    $script:LogCard.Width = $w
    $script:LogCard.Height = [Math]::Max(120, $script:MainPanel.ClientSize.Height - $y - 16)
}

function Rebuild-ProxyRadios($Diagnosis) {
    foreach ($r in @($script:ProxyRadios)) {
        try { $r.Dispose() } catch {}
    }
    $script:RadioHost.Controls.Clear()
    $script:ProxyRadios = @()
    if ($null -eq $Diagnosis -or $Diagnosis.Alive.Count -le 1) { return }
    $pref = $Diagnosis.Preferred
    $i = 0
    foreach ($p in $Diagnosis.Alive) {
        $r = New-Object System.Windows.Forms.RadioButton
        $r.Text = $p.Display
        $r.Tag = [int]$p.Port
        $r.AutoSize = $true
        $r.Font = $script:FontSmall
        $r.Margin = New-Object System.Windows.Forms.Padding(6, 0, 12, 0)
        if ($pref -and ([int]$p.Port -eq [int]$pref)) { $r.Checked = $true }
        $script:RadioHost.Controls.Add($r)
        $script:ProxyRadios += , $r
        $i++
    }
    if (-not (@($script:ProxyRadios) | Where-Object { $_.Checked })) {
        if ($script:ProxyRadios.Count -gt 0) { $script:ProxyRadios[0].Checked = $true }
    }
}

function Rebuild-CustomRestartButtons($Diagnosis) {
    foreach ($b in @($script:CustomRestartButtons)) {
        try { $script:BtnRow.Controls.Remove($b); $b.Dispose() } catch {}
    }
    $script:CustomRestartButtons = @()
    foreach ($app in @($Diagnosis.CustomApps)) {
        if (-not $app.Running) { continue }
        $b = New-SecButton (T 'RestartApp' $app.Name)
        # Tag is used instead of a closure: PowerShell 5.1 event blocks can see a stale variable.
        $b.Tag = $app
        $b.Add_Click({ Invoke-RestartCustomApp $this.Tag })
        $script:CustomRestartButtons += , $b
    }
    # Keep Advanced at the end
    try { $script:BtnRow.Controls.SetChildIndex($script:BtnAdvanced, $script:BtnRow.Controls.Count - 1) } catch {}
}

function Update-UiFromDiagnosis($d) {
    $script:LastDiagnosis = $d
    $script:LblSummary.Text = $d.Summary
    if ($d.Level -eq 'bad') { $script:LblSummary.ForeColor = $script:CBad }
    elseif ($d.Level -eq 'warn') { $script:LblSummary.ForeColor = $script:CWarn }
    else { $script:LblSummary.ForeColor = $script:COk }

    Clear-ItemPanel
    $y = 4
    foreach ($it in $d.Items) {
        $y += (Add-StatusRow $it.Status $it.Title $it.Text $y)
    }

    $showChoice = ($d.Alive.Count -gt 1)
    if ($showChoice) { Rebuild-ProxyRadios $d } else {
        foreach ($r in @($script:ProxyRadios)) { try { $r.Dispose() } catch {} }
        $script:RadioHost.Controls.Clear()
        $script:ProxyRadios = @()
    }
    $showTip = -not [string]::IsNullOrWhiteSpace($d.Tip)
    if ($showTip) { $script:LblTip.Text = $d.Tip }

    $hasProxy = ($d.Alive.Count -gt 0)
    $hasClient = ($d.Clients.Count -gt 0)
    if ($hasProxy) {
        $script:BtnFix.Text = T 'Fix'
        $script:BtnFix.BackColor = $script:CAccent
        $script:BtnFix.Enabled = $true
        $script:BtnFix.Tag = 'fix'
    } elseif ($hasClient) {
        $script:BtnFix.Text = T 'OpenClient'
        $script:BtnFix.BackColor = $script:CAccent
        $script:BtnFix.Enabled = $true
        $script:BtnFix.Tag = 'open'
    } else {
        $script:BtnFix.Text = T 'FixNeedClient'
        $script:BtnFix.BackColor = [System.Drawing.Color]::FromArgb(100, 116, 139)
        $script:BtnFix.Enabled = $false
        $script:BtnFix.Tag = 'none'
    }
    $script:BtnSync.Enabled = $hasProxy
    $script:BtnOpen.Enabled = $hasClient
    $script:BtnHelium.Visible = [bool]($d.CodexEnabled -and $d.Codex.Installed)
    $script:BtnSteam.Visible = [bool]($d.SteamEnabled -and ($d.Steam.Installed -or $d.Steam.Running))

    Rebuild-CustomRestartButtons $d
    Update-LayoutForChoiceAndTip $showChoice $showTip
}

function Invoke-Refresh {
    if ($script:Busy) { return }
    $script:Busy = $true
    try {
        $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
        Write-NetLog (T 'LogChecking')
        $d = Get-Diagnosis
        Update-UiFromDiagnosis $d
        Write-NetLog $d.Summary
        foreach ($it in $d.Items) {
            Write-NetLog (T 'LogItem' $it.Status.ToUpper() $it.Title $it.Text)
        }
        if ($d.Tip) { Write-NetLog (T 'LogTip' $d.Tip) }
    } catch {
        Write-NetLog (T 'LogCheckFailed' $_.Exception.Message)
    } finally {
        $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::Default
        $script:Busy = $false
    }
}

function Invoke-OpenClient {
    $d = $script:LastDiagnosis
    if ($null -eq $d) { $d = Get-Diagnosis }
    $clients = @($d.Clients)
    if ($clients.Count -eq 0) {
        Show-NetInfo (T 'ClientNotFound')
        return
    }
    $target = $null
    if ($clients.Count -eq 1) {
        $target = $clients[0]
    } else {
        $menu = New-Object System.Windows.Forms.ContextMenuStrip
        foreach ($c in $clients) {
            $item = $menu.Items.Add($c.Name)
            $item.Tag = $c
            $item.Add_Click({ Open-LaunchTarget $this.Tag.Launch })
        }
        $btn = $script:BtnOpen
        if ($script:BtnFix.Tag -eq 'open') { $btn = $script:BtnFix }
        $pt = $btn.Parent.PointToScreen((New-Object System.Drawing.Point($btn.Left, $btn.Bottom)))
        $menu.Show($pt)
        return
    }
    [void](Open-LaunchTarget $target.Launch)
    Start-Sleep -Seconds 3
    Invoke-Refresh
}

function Invoke-PrimaryAction {
    if ($script:BtnFix.Tag -eq 'open' -or ($script:LastDiagnosis -and $script:LastDiagnosis.Alive.Count -eq 0)) {
        Invoke-OpenClient
        return
    }
    Invoke-OneClick
}

function Invoke-OneClick {
    if ($script:Busy) { return }
    $d = Get-Diagnosis
    Update-UiFromDiagnosis $d
    if ($d.Alive.Count -eq 0) {
        Show-NetInfo (T 'NoProxyFix') 'Warning'
        return
    }
    $port = Get-SelectedPortFromUi
    if (-not $port) { $port = $d.Preferred }
    if (-not (Test-LocalPort $port)) {
        Show-NetInfo (T 'PortNotListening' $port) 'Warning'
        return
    }

    if ($d.Level -eq 'ok' -and -not $d.HasStaleApps) {
        $r = Show-NetYesNo (T 'ConfirmFixWhenOk')
        if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    }

    $restartList = New-Object System.Collections.Generic.List[object]
    if ($d.CodexEnabled -and $d.Codex.Running -and ($d.CodexStale -or $d.Level -ne 'ok')) {
        $restartList.Add([pscustomobject]@{ Kind = 'codex'; Name = 'Codex' })
    }
    if ($d.SteamEnabled -and $d.Steam.Running -and ($d.HasStaleApps -or (@($d.StaleApps | Where-Object { $_.Kind -eq 'steam' }).Count -gt 0))) {
        $restartList.Add([pscustomobject]@{ Kind = 'steam'; Name = 'Steam' })
    }
    foreach ($app in $d.CustomApps) {
        $stale = @($d.StaleApps | Where-Object { $_.Kind -eq 'custom' -and $_.Name -eq $app.Name })
        if ($app.Running -and $stale.Count -gt 0) {
            $restartList.Add([pscustomobject]@{ Kind = 'custom'; Name = $app.Name; App = $app })
        }
    }

    $doRestart = @()
    if ($restartList.Count -gt 0) {
        $names = ($restartList | ForEach-Object { $_.Name }) -join $(if ($script:Lang -eq 'zh') { '、' } else { ', ' })
        $r2 = Show-NetYesNo (T 'ConfirmRestartApps' $names)
        if ($r2 -eq [System.Windows.Forms.DialogResult]::Yes) { $doRestart = @($restartList) }
    }

    $script:Busy = $true
    $script:BtnFix.Enabled = $false
    try {
        $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
        Write-NetLog (T 'LogFixStart' $port)
        Invoke-SyncProxy $port

        foreach ($item in $doRestart) {
            if ($item.Kind -eq 'codex') {
                Stop-CodexProcesses
                [void](Start-CodexApp $d.Codex)
            } elseif ($item.Kind -eq 'steam') {
                Stop-SteamAndChildren $d.Steam
                if (-not (Start-SteamApp $d.Steam)) {
                    Write-NetLog (T 'SteamMissing')
                }
            } elseif ($item.Kind -eq 'custom') {
                Stop-NamedProcesses $item.App.Processes
                if (-not (Start-ExeIfPresent $item.Name $item.App.Exe)) {
                    Write-NetLog (T 'AppRestartMissing' $item.Name)
                }
            }
        }

        Start-Sleep -Seconds 1
        Write-NetLog (T 'LogFixDone')
        $d2 = Get-Diagnosis
        Update-UiFromDiagnosis $d2
        Write-NetLog $d2.Summary
        if ($d2.Level -eq 'bad') {
            Show-NetInfo (T 'FixStillBad' $d2.Summary) 'Warning'
        } else {
            Show-NetInfo (T 'FixDone' "127.0.0.1:$port" $d2.Summary)
        }
    } catch {
        Write-NetLog (T 'ActionFailed' (T 'Fix') $_.Exception.Message)
        Show-NetInfo (T 'FixFailed' $_.Exception.Message) 'Error'
    } finally {
        $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::Default
        $script:BtnFix.Enabled = $true
        $script:Busy = $false
    }
}

function Invoke-SyncOnly {
    if ($script:Busy) { return }
    $d = Get-Diagnosis
    if ($d.Alive.Count -eq 0) {
        Show-NetInfo (T 'NoProxyFix') 'Warning'
        return
    }
    $port = Get-SelectedPortFromUi
    if (-not $port) { $port = $d.Preferred }
    $script:Busy = $true
    try {
        Write-NetLog (T 'LogSyncStart' $port)
        Invoke-SyncProxy $port
        $d2 = Get-Diagnosis
        Update-UiFromDiagnosis $d2
        Write-NetLog (T 'SyncNote')
        Show-NetInfo (T 'Synced' "127.0.0.1:$port")
    } catch {
        Write-NetLog (T 'ActionFailed' (T 'SyncOnly') $_.Exception.Message)
        Show-NetInfo (T 'FixFailed' $_.Exception.Message) 'Error'
    } finally { $script:Busy = $false }
}

function Invoke-HeliumReset {
    if ($script:Busy) { return }
    $r = Show-NetYesNo (T 'ConfirmHelium') (T 'ResetCodexCache')
    if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    $script:Busy = $true
    try {
        $d = Get-Diagnosis
        $port = Get-SelectedPortFromUi
        if (-not $port) { $port = $d.Preferred }
        if ($port -and (Test-LocalPort $port)) { Invoke-SyncProxy $port }
        Stop-CodexProcesses
        Start-Sleep -Seconds 1
        $result = Reset-HeliumCache $d.Codex
        [void](Start-CodexApp $d.Codex)
        Start-Sleep -Seconds 1
        $d2 = Get-Diagnosis
        Update-UiFromDiagnosis $d2
        if ($result -eq 'missing') { Show-NetInfo (T 'HeliumMissing') }
        else { Show-NetInfo (T 'HeliumDone') }
    } catch {
        Write-NetLog (T 'ActionFailed' (T 'ResetCodexCache') $_.Exception.Message)
        Show-NetInfo (T 'FixFailed' $_.Exception.Message) 'Error'
    } finally { $script:Busy = $false }
}

function Invoke-RestartSteam {
    if ($script:Busy) { return }
    $info = Get-SteamInfo
    $r = Show-NetYesNo (T 'ConfirmRestartSteam') (T 'RestartSteam')
    if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    $script:Busy = $true
    try {
        $d = Get-Diagnosis
        $port = Get-SelectedPortFromUi
        if (-not $port) { $port = $d.Preferred }
        if ($port -and (Test-LocalPort $port)) { Invoke-SyncProxy $port }
        Stop-SteamAndChildren $info
        if (Start-SteamApp $info) {
            Start-Sleep -Seconds 2
            $d2 = Get-Diagnosis
            Update-UiFromDiagnosis $d2
            Show-NetInfo (T 'SteamDone')
        } else {
            Show-NetInfo (T 'SteamMissing') 'Warning'
        }
    } catch {
        Write-NetLog (T 'ActionFailed' 'Steam' $_.Exception.Message)
        Show-NetInfo (T 'FixFailed' $_.Exception.Message) 'Error'
    } finally { $script:Busy = $false }
}

function Invoke-RestartCustomApp($App) {
    if ($script:Busy) { return }
    if ($null -eq $App) { return }
    $r = Show-NetYesNo (T 'ConfirmRestartApp' $App.Name) (T 'RestartApp' $App.Name)
    if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    $script:Busy = $true
    try {
        $d = Get-Diagnosis
        $port = Get-SelectedPortFromUi
        if (-not $port) { $port = $d.Preferred }
        if ($port -and (Test-LocalPort $port)) { Invoke-SyncProxy $port }
        $live = Get-AppRuntime $App.Name $App.ProcessNames $App.Exe
        # $App from diagnosis may not have ProcessNames; fall back to current processes
        $procs = $live.Processes
        if (-not $procs) { $procs = $App.Processes }
        Stop-NamedProcesses $procs
        $exe = $live.Exe
        if (-not $exe) { $exe = $App.Exe }
        if (Start-ExeIfPresent $App.Name $exe) {
            Show-NetInfo (T 'AppRestartDone' $App.Name)
        } else {
            Show-NetInfo (T 'AppRestartMissing' $App.Name) 'Warning'
        }
        $d2 = Get-Diagnosis
        Update-UiFromDiagnosis $d2
    } catch {
        Write-NetLog (T 'ActionFailed' $App.Name $_.Exception.Message)
        Show-NetInfo (T 'FixFailed' $_.Exception.Message) 'Error'
    } finally { $script:Busy = $false }
}

function Invoke-DisableSystemProxy {
    $r = Show-NetYesNo (T 'ConfirmDisableProxy') (T 'DisableSysProxy')
    if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    try {
        Disable-SystemProxy
        Invoke-Refresh
        Show-NetInfo (T 'DisabledProxy')
    } catch {
        Show-NetInfo (T 'FixFailed' $_.Exception.Message) 'Error'
    }
}
