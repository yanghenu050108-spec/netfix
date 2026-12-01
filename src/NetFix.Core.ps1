#requires -Version 5.1
# Core logic for 上网一键修复 (NetFix): config, discovery, diagnosis, and repairs.

Set-StrictMode -Version Latest

$script:Version = '1.0.0'
$script:InstallDir = Join-Path $env:LOCALAPPDATA 'NetFix'
$script:LogDir = Join-Path $script:InstallDir 'logs'
$script:LogFile = Join-Path $script:LogDir ("netfix-{0}.log" -f (Get-Date -Format 'yyyyMMdd'))
$script:SettingsPath = Join-Path $script:InstallDir 'settings.json'
$script:DefaultNoProxy = 'localhost,127.0.0.1,::1'
$script:NoProxy = $script:DefaultNoProxy
$script:Lang = 'zh'
$script:Busy = $false
$script:LastDiagnosis = $null
$script:Config = $null
$script:ConfigPath = $null
$script:LogBox = $null
$script:MainForm = $null
$script:ProxyRadios = @()
$script:CustomRestartButtons = @()

# Ports that are almost never a local HTTP proxy (APIs, Windows services, etc.)
$script:PortBlocklist = @(
    80, 443, 135, 139, 445, 902, 912, 1900, 2179, 3389, 5040, 5357,
    5985, 5986, 7680, 47001, 9090, 9091, 9097, 9098, 9099
)

# Common HTTP / mixed-port values used by Windows proxy clients.
# Labels are only hints; a running process name wins when it can be identified.
$script:WellKnownPorts = @(
    @{ Port = 7890;  Label = 'Clash' },
    @{ Port = 7891;  Label = 'Clash' },
    @{ Port = 7892;  Label = 'Clash' },
    @{ Port = 7893;  Label = 'Clash' },
    @{ Port = 7897;  Label = 'Clash Verge' },
    @{ Port = 10809; Label = 'v2rayN' },
    @{ Port = 10808; Label = 'v2rayN' },
    @{ Port = 1080;  Label = 'SOCKS/HTTP' },
    @{ Port = 1087;  Label = 'HTTP proxy' },
    @{ Port = 12000; Label = 'FlClash' },
    @{ Port = 20170; Label = 'Qv2ray' },
    @{ Port = 20171; Label = 'Qv2ray' },
    @{ Port = 20172; Label = 'Qv2ray' },
    @{ Port = 2080;  Label = 'sing-box' },
    @{ Port = 2334;  Label = 'Hiddify' },
    @{ Port = 12334; Label = 'Hiddify' },
    @{ Port = 8080;  Label = 'HTTP proxy' },
    @{ Port = 8118;  Label = 'Privoxy' },
    @{ Port = 8888;  Label = 'HTTP proxy' },
    @{ Port = 8889;  Label = 'HTTP proxy' },
    @{ Port = 6152;  Label = 'HTTP proxy' },
    @{ Port = 10080; Label = 'HTTP proxy' },
    @{ Port = 18080; Label = 'HTTP proxy' }
)

$script:ProxyClientCatalog = @(
    @{ Id = 'clash-verge'; Name = 'Clash Verge'; ProcessPattern = 'clash-verge|verge-mihomo|clash-meta'; ExeNames = @('clash-verge.exe'); Ports = @(7897, 7890);
       PathHints = @(
           '%LOCALAPPDATA%\Programs\Clash Verge\clash-verge.exe',
           '%LOCALAPPDATA%\Programs\clash-verge-rev\clash-verge.exe',
           '%LOCALAPPDATA%\Programs\Clash Verge Rev\clash-verge.exe',
           '%ProgramFiles%\Clash Verge\clash-verge.exe',
           '%ProgramFiles%\Clash Verge Rev\clash-verge.exe'
       ); StartMenuPattern = 'Clash Verge|clash-verge' },
    @{ Id = 'clash-nyanpasu'; Name = 'Clash Nyanpasu'; ProcessPattern = 'clash-nyanpasu|nyanpasu'; ExeNames = @('clash-nyanpasu.exe'); Ports = @(7890);
       PathHints = @('%LOCALAPPDATA%\Programs\Clash Nyanpasu\clash-nyanpasu.exe'); StartMenuPattern = 'Clash Nyanpasu|Nyanpasu' },
    @{ Id = 'mihomo-party'; Name = 'Mihomo Party'; ProcessPattern = 'Mihomo Party|mihomo-party'; ExeNames = @('Mihomo Party.exe', 'mihomo-party.exe'); Ports = @(7890);
       PathHints = @('%LOCALAPPDATA%\Programs\Mihomo Party\Mihomo Party.exe'); StartMenuPattern = 'Mihomo Party' },
    @{ Id = 'clash-for-windows'; Name = 'Clash for Windows'; ProcessPattern = 'Clash for Windows|ClashforWindows|clash-win64'; ExeNames = @('Clash for Windows.exe', 'Clash.exe'); Ports = @(7890);
       PathHints = @(
           '%LOCALAPPDATA%\Programs\Clash for Windows\Clash for Windows.exe',
           '%ProgramFiles%\Clash for Windows\Clash for Windows.exe'
       ); StartMenuPattern = 'Clash for Windows' },
    @{ Id = 'ikuuu'; Name = 'iKuuu'; ProcessPattern = 'iKuuuVPNCore|iKuuuVPN|iKuuu'; ExeNames = @('iKuuuVPN.exe', 'iKuuu.exe'); Ports = @(12000, 7890);
       PathHints = @(
           '%ProgramFiles%\FlClash\app\iKuuuVPN.exe',
           '%ProgramFiles%\FlClash\iKuuuVPN.exe',
           '%ProgramFiles%\iKuuu\iKuuuVPN.exe',
           '%LOCALAPPDATA%\Programs\iKuuu\iKuuuVPN.exe'
       ); StartMenuPattern = 'iKuuu' },
    @{ Id = 'flclash'; Name = 'FlClash'; ProcessPattern = 'FlClash|flclash'; ExeNames = @('FlClash.exe'); Ports = @(7890, 12000);
       PathHints = @(
           '%ProgramFiles%\FlClash\FlClash.exe',
           '%LOCALAPPDATA%\Programs\FlClash\FlClash.exe'
       ); StartMenuPattern = 'FlClash' },
    @{ Id = 'v2rayn'; Name = 'v2rayN'; ProcessPattern = 'v2rayN|v2rayn'; ExeNames = @('v2rayN.exe'); Ports = @(10809, 10808);
       PathHints = @(
           '%LOCALAPPDATA%\v2rayN\v2rayN.exe',
           '%LOCALAPPDATA%\Programs\v2rayN\v2rayN.exe',
           '%ProgramFiles%\v2rayN\v2rayN.exe'
       ); StartMenuPattern = 'v2rayN' },
    @{ Id = 'hiddify'; Name = 'Hiddify'; ProcessPattern = 'Hiddify|hiddify'; ExeNames = @('Hiddify.exe', 'hiddify.exe'); Ports = @(12334, 2334, 2080);
       PathHints = @(
           '%LOCALAPPDATA%\Programs\Hiddify\Hiddify.exe',
           '%ProgramFiles%\Hiddify\Hiddify.exe'
       ); StartMenuPattern = 'Hiddify' },
    @{ Id = 'sing-box'; Name = 'sing-box'; ProcessPattern = 'sing-box|singbox|GUI.for.SingBox'; ExeNames = @('sing-box.exe', 'singbox.exe', 'GUI.for.SingBox.exe'); Ports = @(2080, 7890);
       PathHints = @(
           '%LOCALAPPDATA%\Programs\GUI.for.SingBox\GUI.for.SingBox.exe',
           '%ProgramFiles%\sing-box\sing-box.exe'
       ); StartMenuPattern = 'sing-box|GUI.for.SingBox|Sing Box' },
    @{ Id = 'nekoray'; Name = 'Nekoray'; ProcessPattern = 'nekoray|nekobox|Throne'; ExeNames = @('nekoray.exe', 'nekobox.exe', 'Throne.exe'); Ports = @(2080, 10809);
       PathHints = @('%ProgramFiles%\Nekoray\nekoray.exe', '%LOCALAPPDATA%\Programs\Nekoray\nekoray.exe'); StartMenuPattern = 'Nekoray|NekoBox|Throne' },
    @{ Id = 'karing'; Name = 'Karing'; ProcessPattern = 'Karing|karing'; ExeNames = @('karing.exe', 'Karing.exe'); Ports = @(3067, 7890);
       PathHints = @('%LOCALAPPDATA%\Programs\Karing\karing.exe'); StartMenuPattern = 'Karing' },
    @{ Id = 'gui-for-clash'; Name = 'GUI.for.Clash'; ProcessPattern = 'GUI.for.Clash'; ExeNames = @('GUI.for.Clash.exe'); Ports = @(7890);
       PathHints = @('%LOCALAPPDATA%\Programs\GUI.for.Clash\GUI.for.Clash.exe'); StartMenuPattern = 'GUI.for.Clash' },
    @{ Id = 'shadowsocks'; Name = 'Shadowsocks'; ProcessPattern = 'Shadowsocks|ss-local'; ExeNames = @('Shadowsocks.exe', 'ss-local.exe'); Ports = @(1080, 1087);
       PathHints = @('%ProgramFiles%\Shadowsocks\Shadowsocks.exe'); StartMenuPattern = 'Shadowsocks' }
)

function Get-Prop {
    param($Object, [string]$Name, $Default = $null)
    if ($null -eq $Object) { return $Default }
    $p = $Object.PSObject.Properties[$Name]
    if ($null -eq $p) { return $Default }
    return $p.Value
}

function Ensure-NetFixDirs {
    foreach ($d in @($script:InstallDir, $script:LogDir)) {
        if (-not (Test-Path $d)) { [void](New-Item -ItemType Directory -Path $d -Force) }
    }
}

function Write-NetLog {
    param([string]$Message)
    Ensure-NetFixDirs
    $line = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    try { Add-Content -Path $script:LogFile -Value $line -Encoding UTF8 } catch {}
    if ($null -ne $script:LogBox -and -not $script:LogBox.IsDisposed) {
        $script:LogBox.AppendText($line + [Environment]::NewLine)
        $script:LogBox.SelectionStart = $script:LogBox.Text.Length
        $script:LogBox.ScrollToCaret()
    }
}

function Get-UserEnv([string]$Name) {
    return [Environment]::GetEnvironmentVariable($Name, 'User')
}

function Get-NetFixAssetPath([string]$FileName) {
    $candidates = @(
        (Join-Path $PSScriptRoot $FileName),
        (Join-Path (Split-Path -Parent $PSScriptRoot) (Join-Path 'assets' $FileName)),
        (Join-Path $script:InstallDir $FileName)
    )
    foreach ($p in $candidates) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

# ---- language & settings ----

function Get-AutoLanguage {
    try {
        $name = [System.Globalization.CultureInfo]::CurrentUICulture.Name
        if ($name -like 'zh*') { return 'zh' }
    } catch {}
    return 'en'
}

function Read-SettingsFile {
    $data = @{ language = $null }
    if (-not (Test-Path $script:SettingsPath)) { return $data }
    try {
        $raw = Get-Content -Path $script:SettingsPath -Raw -Encoding UTF8
        $obj = $raw | ConvertFrom-Json
        $lang = [string](Get-Prop $obj 'language')
        if ($lang -in @('zh', 'en')) { $data.language = $lang }
    } catch {}
    return $data
}

function Save-SettingsFile {
    param([string]$Language)
    try {
        Ensure-NetFixDirs
        $json = @{ language = $Language } | ConvertTo-Json -Compress
        Set-Content -Path $script:SettingsPath -Value $json -Encoding UTF8
    } catch {}
}

function Resolve-Language {
    $fromConfig = Get-Prop $script:Config 'language'
    if ($fromConfig -in @('zh', 'en')) { return $fromConfig }
    $settings = Read-SettingsFile
    if ($settings.language -in @('zh', 'en')) { return $settings.language }
    return Get-AutoLanguage
}

# ---- simple YAML / JSON config ----

function ConvertFrom-SimpleYaml {
    param([string]$Text)
    $lines = @()
    foreach ($raw in ($Text -split "`r?`n")) {
        $line = $raw
        $inQuote = $false
        $quote = [char]0
        $sb = New-Object System.Text.StringBuilder
        for ($i = 0; $i -lt $line.Length; $i++) {
            $ch = $line[$i]
            if ($inQuote) {
                [void]$sb.Append($ch)
                if ($ch -eq $quote) { $inQuote = $false }
                elseif ($ch -eq [char]'\' -and $i + 1 -lt $line.Length) {
                    [void]$sb.Append($line[$i + 1]); $i++
                }
            } else {
                if ($ch -eq [char]'#' -and ($i -eq 0 -or $line[$i - 1] -match '\s')) { break }
                if ($ch -eq [char]'"' -or $ch -eq [char]"'") { $inQuote = $true; $quote = $ch }
                [void]$sb.Append($ch)
            }
        }
        $trimmedRight = $sb.ToString().TrimEnd()
        if ($trimmedRight.Trim().Length -eq 0) { continue }
        $indent = 0
        foreach ($c in $raw.ToCharArray()) {
            if ($c -eq [char]' ') { $indent++ }
            elseif ($c -eq [char]"`t") { $indent += 2 }
            else { break }
        }
        $lines += ,[pscustomobject]@{ Indent = $indent; Text = $trimmedRight.Trim() }
    }

    $script:YamlIndex = 0
    $script:YamlLines = $lines

    function Parse-YamlValue([string]$s) {
        $s = $s.Trim()
        if ($s -eq '') { return $null }
        if ($s -eq '~' -or $s -eq 'null' -or $s -eq 'Null') { return $null }
        if ($s -eq 'true' -or $s -eq 'True' -or $s -eq 'yes') { return $true }
        if ($s -eq 'false' -or $s -eq 'False' -or $s -eq 'no') { return $false }
        if ($s -match '^\[(.*)\]$') {
            $inner = $matches[1].Trim()
            if ($inner -eq '') { return @() }
            $arr = New-Object System.Collections.Generic.List[object]
            foreach ($part in ($inner -split ',')) { $arr.Add((Parse-YamlValue $part)) }
            return @($arr)
        }
        if (($s.StartsWith('"') -and $s.EndsWith('"')) -or ($s.StartsWith("'") -and $s.EndsWith("'"))) {
            return $s.Substring(1, $s.Length - 2)
        }
        $n = 0
        if ([int]::TryParse($s, [ref]$n)) { return $n }
        return $s
    }

    function Parse-YamlBlock([int]$minIndent) {
        $map = [ordered]@{}
        $list = New-Object System.Collections.Generic.List[object]
        $mode = $null
        while ($script:YamlIndex -lt $script:YamlLines.Count) {
            $item = $script:YamlLines[$script:YamlIndex]
            if ($item.Indent -lt $minIndent) { break }
            $script:YamlIndex++
            $t = $item.Text
            if ($t -match '^-(\s+|$)') {
                if ($null -eq $mode) { $mode = 'list' }
                $rest = $t.Substring(1).Trim()
                if ($rest -eq '') {
                    $list.Add((Parse-YamlBlock ($item.Indent + 1)))
                } elseif ($rest -match '^([^:]+):\s*(.*)$') {
                    $obj = [ordered]@{}
                    $k = $matches[1].Trim()
                    $v = $matches[2]
                    if ($v.Trim() -eq '') {
                        $obj[$k] = Parse-YamlBlock ($item.Indent + 1)
                    } else {
                        $obj[$k] = Parse-YamlValue $v
                        $child = Parse-YamlBlock ($item.Indent + 1)
                        if ($child -is [System.Collections.IDictionary]) {
                            foreach ($ck in $child.Keys) { $obj[$ck] = $child[$ck] }
                        }
                    }
                    $list.Add($obj)
                } else {
                    $list.Add((Parse-YamlValue $rest))
                }
            } elseif ($t -match '^([^:]+):\s*(.*)$') {
                if ($null -eq $mode) { $mode = 'map' }
                $k = $matches[1].Trim()
                $v = $matches[2]
                if ($v.Trim() -eq '') {
                    $map[$k] = Parse-YamlBlock ($item.Indent + 1)
                } else {
                    $map[$k] = Parse-YamlValue $v
                }
            }
        }
        if ($mode -eq 'list') { return @($list) }
        return $map
    }

    $parsed = Parse-YamlBlock 0
    if ($parsed -is [System.Collections.IDictionary] -or $parsed -is [hashtable]) { return $parsed }
    return [ordered]@{}
}


function ConvertTo-NetFixObject($Value) {
    if ($null -eq $Value) { return $null }
    if ($Value -is [System.Collections.IDictionary]) {
        $map = [ordered]@{}
        foreach ($k in $Value.Keys) { $map[[string]$k] = ConvertTo-NetFixObject $Value[$k] }
        return $map
    }
    if ($Value -is [System.Management.Automation.PSCustomObject]) {
        $map = [ordered]@{}
        foreach ($prop in $Value.PSObject.Properties) { $map[$prop.Name] = ConvertTo-NetFixObject $prop.Value }
        return $map
    }
    if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string]) {
        $arr = New-Object System.Collections.Generic.List[object]
        foreach ($item in $Value) { $arr.Add((ConvertTo-NetFixObject $item)) }
        return @($arr)
    }
    return $Value
}

function Get-DefaultConfig {
    return [ordered]@{
        language       = 'auto'
        extra_ports    = @()
        preferred_port = $null
        no_proxy       = $script:DefaultNoProxy
        helpers        = [ordered]@{
            codex        = 'auto'
            steam        = 'auto'
            restart_apps = @()
        }
    }
}

function Merge-Config($base, $overlay) {
    if ($null -eq $overlay) { return $base }
    if ($overlay -isnot [System.Collections.IDictionary]) { return $base }
    foreach ($k in @($overlay.Keys)) {
        $ov = $overlay[$k]
        if ($base.Contains($k) -and $base[$k] -is [System.Collections.IDictionary] -and $ov -is [System.Collections.IDictionary]) {
            [void](Merge-Config $base[$k] $ov)
        } else {
            $base[$k] = $ov
        }
    }
    return $base
}

function Get-ConfigSearchPaths {
    $list = New-Object System.Collections.Generic.List[string]
    if ($env:NETFIX_CONFIG) { $list.Add($env:NETFIX_CONFIG) }
    foreach ($dir in @($script:InstallDir, $PSScriptRoot, (Split-Path -Parent $PSScriptRoot))) {
        if ([string]::IsNullOrWhiteSpace($dir)) { continue }
        foreach ($name in @('config.yaml', 'config.yml', 'config.json')) {
            $list.Add((Join-Path $dir $name))
        }
    }
    return @($list)
}

function Read-NetFixConfig {
    $cfg = Get-DefaultConfig
    $script:ConfigPath = $null
    foreach ($p in Get-ConfigSearchPaths) {
        if (-not (Test-Path $p)) { continue }
        try {
            $raw = Get-Content -Path $p -Raw -Encoding UTF8
            $overlay = $null
            if ($p -match '\.json$') {
                $overlay = ConvertTo-NetFixObject ($raw | ConvertFrom-Json)
            } else {
                $overlay = ConvertFrom-SimpleYaml $raw
            }
            $cfg = Merge-Config $cfg $overlay
            $script:ConfigPath = $p
            break
        } catch {
            Write-NetLog ("Failed to read config ${p}: $($_.Exception.Message)")
        }
    }
    $script:Config = $cfg
    $np = Get-Prop $cfg 'no_proxy'
    if ($np) { $script:NoProxy = [string]$np } else { $script:NoProxy = $script:DefaultNoProxy }
    $script:Lang = Resolve-Language
    return $cfg
}

function Get-HelperFlag([string]$Name) {
    $helpers = Get-Prop $script:Config 'helpers'
    $v = Get-Prop $helpers $Name 'auto'
    if ($v -is [bool]) { return $v }
    $s = ([string]$v).ToLowerInvariant()
    if ($s -eq 'true' -or $s -eq 'yes' -or $s -eq '1') { return $true }
    if ($s -eq 'false' -or $s -eq 'no' -or $s -eq '0') { return $false }
    return 'auto'
}

# ---- port probes ----

function Test-LocalPort {
    param([int]$Port)
    try {
        $c = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
            Where-Object {
                $_.LocalPort -eq $Port -and (
                    $_.LocalAddress -in @('127.0.0.1', '0.0.0.0', '::', '::1') -or
                    [string]::IsNullOrEmpty($_.LocalAddress)
                )
            }
        if ($c) { return $true }
    } catch {}
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $iar = $tcp.BeginConnect('127.0.0.1', $Port, $null, $null)
        $ok = $iar.AsyncWaitHandle.WaitOne(350)
        if ($ok) { try { $tcp.EndConnect($iar) } catch { $ok = $false } }
        else { try { $tcp.Close() } catch {} ; return $false }
        $tcp.Close()
        return [bool]$ok
    } catch { return $false }
}

function Get-PortProcessName {
    param([int]$Port)
    try {
        $c = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
            Where-Object { $_.LocalPort -eq $Port } | Select-Object -First 1
        if ($c -and (Get-Prop $c 'OwningProcess')) {
            $p = Get-Process -Id $c.OwningProcess -ErrorAction SilentlyContinue
            if ($p) { return $p.Name }
        }
    } catch {}
    return $null
}

function Test-HttpProxyPort {
    param([int]$Port)
    $tcp = $null
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $iar = $tcp.BeginConnect('127.0.0.1', $Port, $null, $null)
        if (-not $iar.AsyncWaitHandle.WaitOne(400)) { return $false }
        try { $tcp.EndConnect($iar) } catch { return $false }
        $stream = $tcp.GetStream()
        $stream.ReadTimeout = 700
        $stream.WriteTimeout = 700
        $payload = [System.Text.Encoding]::ASCII.GetBytes("CONNECT 127.0.0.1:9 HTTP/1.1`r`nHost: 127.0.0.1:9`r`n`r`n")
        $stream.Write($payload, 0, $payload.Length)
        $buf = New-Object byte[] 160
        $n = 0
        try { $n = $stream.Read($buf, 0, $buf.Length) } catch { return $false }
        if ($n -le 0) { return $false }
        $text = [System.Text.Encoding]::ASCII.GetString($buf, 0, $n)
        return [bool]($text -match '^HTTP/\d')
    } catch { return $false }
    finally { if ($tcp) { try { $tcp.Close() } catch {} } }
}

function Expand-PathHint([string]$Hint) {
    return [Environment]::ExpandEnvironmentVariables($Hint)
}

function Resolve-CatalogByProcess([string]$ProcessName) {
    if ([string]::IsNullOrWhiteSpace($ProcessName)) { return $null }
    foreach ($c in $script:ProxyClientCatalog) {
        if ($ProcessName -match $c.ProcessPattern) { return $c }
    }
    return $null
}

function Get-LabelForPort {
    param([int]$Port, [string]$ProcessName)
    $cat = Resolve-CatalogByProcess $ProcessName
    if ($cat) { return $cat.Name }
    # Core clash / mihomo binaries are used by several clients
    if ($ProcessName -and $ProcessName -match '^(clash|mihomo|clash-meta)$') {
        return 'Clash'
    }
    foreach ($w in $script:WellKnownPorts) {
        if ($w.Port -eq $Port) { return $w.Label }
    }
    return (T 'GenericProxy')
}

function Get-ListeningLoopbackConnections {
    $list = New-Object System.Collections.Generic.List[object]
    try {
        $conns = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object {
            $_.LocalAddress -in @('127.0.0.1', '0.0.0.0', '::', '::1') -or [string]::IsNullOrEmpty($_.LocalAddress)
        }
        foreach ($c in @($conns)) {
            $list.Add($c)
        }
    } catch {}
    return @($list)
}

function Get-ListeningProxies {
    $found = @{}  # port -> object
    $well = @{}
    foreach ($w in $script:WellKnownPorts) { $well[$w.Port] = $w }

    $extra = @(Get-Prop $script:Config 'extra_ports')
    $extraPorts = @()
    foreach ($e in $extra) {
        $n = 0
        if ([int]::TryParse([string]$e, [ref]$n) -and $n -gt 0 -and $n -lt 65536) { $extraPorts += $n }
    }

    $scanPorts = New-Object System.Collections.Generic.List[int]
    foreach ($w in $script:WellKnownPorts) { $scanPorts.Add([int]$w.Port) }
    foreach ($n in $extraPorts) { if ($scanPorts -notcontains $n) { $scanPorts.Add($n) } }

    foreach ($port in $scanPorts) {
        if ($script:PortBlocklist -contains $port) { continue }
        if (-not (Test-LocalPort $port)) { continue }
        $proc = Get-PortProcessName $port
        $ambiguous = ($port -in @(1080, 8080, 8888, 8889, 10080, 18080, 6152))
        $knownProc = [bool](Resolve-CatalogByProcess $proc)
        if ($ambiguous -and -not $knownProc) {
            if (-not (Test-HttpProxyPort $port)) { continue }
        }
        $label = Get-LabelForPort $port $proc
        $found[$port] = [pscustomobject]@{
            Port    = $port
            Label   = $label
            Alive   = $true
            Process = $proc
            Display = (T 'DisplayListen' $label $port)
        }
    }

    # Also pick up listening ports owned by known proxy clients, even if not in the well-known list
    foreach ($c in Get-ListeningLoopbackConnections) {
        $port = 0
        try { $port = [int]$c.LocalPort } catch { continue }
        if ($found.ContainsKey($port)) { continue }
        if ($script:PortBlocklist -contains $port) { continue }
        if ($port -lt 80) { continue }
        $proc = $null
        try {
            if (Get-Prop $c 'OwningProcess') {
                $p = Get-Process -Id $c.OwningProcess -ErrorAction SilentlyContinue
                if ($p) { $proc = $p.Name }
            }
        } catch {}
        $cat = Resolve-CatalogByProcess $proc
        $isCore = ($proc -and $proc -match '^(clash|mihomo|clash-meta|xray|v2ray|sing-box)$')
        if (-not $cat -and -not $isCore) { continue }
        if (-not (Test-HttpProxyPort $port)) { continue }
        $label = Get-LabelForPort $port $proc
        $found[$port] = [pscustomobject]@{
            Port    = $port
            Label   = $label
            Alive   = $true
            Process = $proc
            Display = (T 'DisplayListen' $label $port)
        }
    }

    $list = @($found.Values | Sort-Object Port)
    return $list
}

function Get-InstalledProxyClients {
    $results = New-Object System.Collections.Generic.List[object]
    $seen = @{}

    function Add-Client($id, $name, $launch) {
        if ([string]::IsNullOrWhiteSpace($launch)) { return }
        $key = ($id + '|' + $launch).ToLowerInvariant()
        if ($seen.ContainsKey($key)) { return }
        $seen[$key] = $true
        $results.Add([pscustomobject]@{ Id = $id; Name = $name; Launch = $launch })
    }

    foreach ($cat in $script:ProxyClientCatalog) {
        foreach ($hint in $cat.PathHints) {
            $path = Expand-PathHint $hint
            if ($path -and (Test-Path $path)) { Add-Client $cat.Id $cat.Name $path; break }
        }
    }

    try {
        $apps = @(Get-StartApps -ErrorAction SilentlyContinue)
        foreach ($cat in $script:ProxyClientCatalog) {
            $hit = $apps | Where-Object { $_.Name -match $cat.StartMenuPattern } | Select-Object -First 1
            if ($hit) { Add-Client $cat.Id $cat.Name $hit.AppID }
        }
    } catch {}

    # Running processes whose image path we can read
    try {
        foreach ($cat in $script:ProxyClientCatalog) {
            $procs = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $cat.ProcessPattern })
            foreach ($p in $procs) {
                $path = $null
                try { $path = $p.Path } catch {}
                if ($path -and (Test-Path $path)) { Add-Client $cat.Id $cat.Name $path }
            }
        }
    } catch {}

    return @($results)
}

function Open-LaunchTarget {
    param([string]$Target)
    if ([string]::IsNullOrWhiteSpace($Target)) { return $false }
    Write-NetLog (T 'LogOpenClient' $Target)
    try {
        if ($Target -match '^[A-Za-z0-9._]+!') {
            Start-Process 'explorer.exe' -ArgumentList "shell:AppsFolder\$Target" | Out-Null
        } else {
            Start-Process $Target | Out-Null
        }
        return $true
    } catch {
        Write-NetLog (T 'ActionFailed' $Target $_.Exception.Message)
        return $false
    }
}

function Get-SystemProxy {
    $ie = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
    $enable = 0
    $server = ''
    $override = ''
    if ($ie) {
        $enable = 0
        try { $enable = [int](Get-Prop $ie 'ProxyEnable' 0) } catch {}
        $server = [string](Get-Prop $ie 'ProxyServer' '')
        $override = [string](Get-Prop $ie 'ProxyOverride' '')
    }
    return [pscustomobject]@{ Enable = $enable; Server = $server; Override = $override }
}

function Get-PortFromServerString([string]$Server) {
    if ([string]::IsNullOrWhiteSpace($Server)) { return $null }
    $m = [regex]::Match($Server, ':(\d+)\s*$')
    if ($m.Success) { return [int]$m.Groups[1].Value }
    return $null
}

function Get-TunAdapterUp {
    try {
        $a = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object {
            $_.Status -eq 'Up' -and (
                $_.Name -match 'Meta|Clash|mihomo|TUN|Wintun|iKuuu|sing-box|Hiddify|FlClash|Neko' -or
                $_.InterfaceDescription -match 'Meta|Clash|Wintun|TUN|Mihomo|sing-box|Hiddify|FlClash|iKuuu'
            )
        }
        return [bool]$a
    } catch { return $false }
}

function Get-ProcProxyMap([int]$ProcessId) {
    $map = @{}
    try {
        $vars = [NetFixNative]::GetProcessEnv($ProcessId)
        if ($null -eq $vars) { return $map }
        if ($vars.Length -eq 1 -and $vars[0] -match 'FAILED') { return $map }
        foreach ($v in $vars) {
            if ($v -match '^(?i)(HTTP_PROXY|HTTPS_PROXY|ALL_PROXY|NO_PROXY)=(.*)$') {
                $map[$matches[1].ToUpper()] = $matches[2]
            }
        }
    } catch {}
    return $map
}

function Get-AnyProcProxy([object[]]$Procs) {
    foreach ($p in @($Procs)) {
        if ($null -eq $p) { continue }
        $map = Get-ProcProxyMap $p.Id
        if ($map.ContainsKey('HTTP_PROXY') -and $map['HTTP_PROXY']) { return $map }
    }
    return @{}
}

function Get-PreferredPort($Proxies, $Sys) {
    $alive = @($Proxies | Where-Object { $_.Alive })
    if ($alive.Count -eq 0) { return $null }
    if ($alive.Count -eq 1) { return [int]$alive[0].Port }

    $cfgPort = Get-Prop $script:Config 'preferred_port'
    if ($null -ne $cfgPort -and $cfgPort -ne '') {
        $n = 0
        if ([int]::TryParse([string]$cfgPort, [ref]$n)) {
            $hit = $alive | Where-Object { $_.Port -eq $n } | Select-Object -First 1
            if ($hit) { return [int]$hit.Port }
        }
    }

    if ($Sys -and $Sys.Server) {
        $sp = Get-PortFromServerString $Sys.Server
        if ($sp) {
            $hit = $alive | Where-Object { $_.Port -eq $sp } | Select-Object -First 1
            if ($hit) { return [int]$hit.Port }
        }
    }

    foreach ($name in @('HTTP_PROXY', 'HTTPS_PROXY', 'ALL_PROXY')) {
        $val = Get-UserEnv $name
        if ($val) {
            $ep = Get-PortFromServerString $val
            if ($ep) {
                $hit2 = $alive | Where-Object { $_.Port -eq $ep } | Select-Object -First 1
                if ($hit2) { return [int]$hit2.Port }
            }
        }
    }
    return [int]$alive[0].Port
}

# ---- Codex / Steam / configured apps ----

function Get-CodexInfo {
    $info = [pscustomobject]@{
        Installed  = $false
        Running    = $false
        Processes  = @()
        AppId      = $null
        FamilyName = $null
        HeliumDir  = $null
        ExePath    = $null
    }
    try {
        $procs = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match '^(ChatGPT|codex|codex-computer-use-swift)$'
        })
        # Avoid matching the consumer ChatGPT app if Codex is clearly not present:
        # keep ChatGPT.exe because the official Codex desktop currently uses that name.
        $info.Processes = $procs
        $info.Running = ($procs.Count -gt 0)
    } catch {}

    try {
        $pkgs = @(Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match 'OpenAI\.Codex' -or $_.PackageFamilyName -match 'OpenAI\.Codex'
        })
        if ($pkgs) {
            $pkg = $pkgs | Select-Object -First 1
            $info.Installed = $true
            $info.FamilyName = $pkg.PackageFamilyName
            if ($info.FamilyName) {
                $info.HeliumDir = Join-Path $env:LOCALAPPDATA ("Packages\{0}\SystemAppData\Helium" -f $info.FamilyName)
            }
            try {
                $exe = Get-ChildItem -Path (Join-Path $pkg.InstallLocation 'app\ChatGPT.exe') -ErrorAction SilentlyContinue |
                    Select-Object -First 1
                if (-not $exe) {
                    $exe = Get-ChildItem -Path $pkg.InstallLocation -Filter 'ChatGPT.exe' -Recurse -ErrorAction SilentlyContinue |
                        Select-Object -First 1
                }
                if ($exe) { $info.ExePath = $exe.FullName }
            } catch {}
        }
    } catch {}

    try {
        $app = Get-StartApps -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match 'Codex' -and $_.Name -notmatch 'Visual Studio|VS Code|Code'
        } | Select-Object -First 1
        if ($app) {
            $info.Installed = $true
            $info.AppId = $app.AppID
        }
    } catch {}

    if ($info.Running) { $info.Installed = $true }
    return $info
}

function Test-HelperEnabled([string]$Name, [bool]$Detected) {
    $flag = Get-HelperFlag $Name
    if ($flag -eq $true) { return $true }
    if ($flag -eq $false) { return $false }
    return $Detected
}

function Stop-CodexProcesses {
    $procs = @()
    try {
        $procs = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match '^(ChatGPT|codex|codex-computer-use-swift)\.exe$'
        })
    } catch {
        $procs = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match '^(ChatGPT|codex|codex-computer-use-swift)$'
        } | ForEach-Object { [pscustomobject]@{ Name = ($_.Name + '.exe'); ProcessId = $_.Id } })
    }
    if (-not $procs) {
        Write-NetLog (T 'LogCodexNone')
        return
    }
    foreach ($p in $procs) {
        Write-NetLog (T 'LogCodexStop' $p.Name $p.ProcessId)
        try { Stop-Process -Id $p.ProcessId -Force -ErrorAction Stop } catch {
            Write-NetLog (T 'StopFailed' $p.Name $_.Exception.Message)
        }
    }
    Start-Sleep -Seconds 2
}

function Start-CodexApp {
    param($Info)
    if ($null -eq $Info) { $Info = Get-CodexInfo }
    Write-NetLog (T 'LogCodexStart')
    if ($Info.AppId) {
        try {
            Start-Process 'explorer.exe' -ArgumentList "shell:AppsFolder\$($Info.AppId)" | Out-Null
            Write-NetLog (T 'LogCodexStarted')
            return $true
        } catch {
            Write-NetLog (T 'LogCodexStartFail' $_.Exception.Message)
        }
    }
    if ($Info.FamilyName) {
        try {
            Start-Process 'explorer.exe' -ArgumentList "shell:AppsFolder\$($Info.FamilyName)!App" | Out-Null
            Write-NetLog (T 'LogCodexStarted')
            return $true
        } catch {
            Write-NetLog (T 'LogCodexStartFail' $_.Exception.Message)
        }
    }
    if ($Info.ExePath -and (Test-Path $Info.ExePath)) {
        try {
            Start-Process -FilePath $Info.ExePath | Out-Null
            Write-NetLog (T 'LogCodexStarted')
            return $true
        } catch {
            Write-NetLog (T 'LogCodexStartFail' $_.Exception.Message)
        }
    }
    return $false
}

function Reset-HeliumCache {
    param($Info)
    if ($null -eq $Info) { $Info = Get-CodexInfo }
    $dir = $Info.HeliumDir
    if ([string]::IsNullOrWhiteSpace($dir) -or -not (Test-Path $dir)) {
        Write-NetLog (T 'LogHeliumMissing' $(if ($dir) { $dir } else { '(unknown)' }))
        return 'missing'
    }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $leaf = (Split-Path $dir -Leaf) + ".bak-$stamp"
    $parent = Split-Path $dir -Parent
    $bak = Join-Path $parent $leaf
    Write-NetLog (T 'LogHeliumBackup' $dir $bak)
    try {
        Rename-Item -Path $dir -NewName $leaf -ErrorAction Stop
        Write-NetLog (T 'LogHeliumOk')
        return 'ok'
    } catch {
        Write-NetLog (T 'LogHeliumFail' $_.Exception.Message)
        return 'failed'
    }
}

function Get-SteamExePath {
    $candidates = New-Object System.Collections.Generic.List[string]
    foreach ($root in @('HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')) {
        try {
            $key = Get-ItemProperty $root -ErrorAction SilentlyContinue
            if ($key) {
                $sp = Get-Prop $key 'SteamExe'
                if ($sp) { $candidates.Add($sp) }
                $dir = Get-Prop $key 'SteamPath'
                if ($dir) { $candidates.Add((Join-Path $dir 'Steam.exe')) }
            }
        } catch {}
    }
    try {
        $running = Get-Process steam -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($running) {
            $path = $null
            try { $path = $running.Path } catch {}
            if ($path) { $candidates.Add($path) }
        }
    } catch {}
    foreach ($hint in @(
            "$env:ProgramFiles\Steam\Steam.exe",
            "${env:ProgramFiles(x86)}\Steam\Steam.exe",
            "$env:LOCALAPPDATA\Steam\Steam.exe"
        )) {
        if ($hint) { $candidates.Add($hint) }
    }
    foreach ($p in $candidates) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

function Get-SteamInfo {
    $exe = Get-SteamExePath
    $running = $null
    try { $running = Get-Process steam -ErrorAction SilentlyContinue } catch {}
    $games = @()
    if ($running) {
        try {
            $steamPid = $running.Id
            $children = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
                $_.ParentProcessId -eq $steamPid -and $_.Name -notmatch '^(steam|steamwebhelper|steamservice|GameOverlayUI)\.exe$'
            })
            $games = @($children)
        } catch {}
    }
    return [pscustomobject]@{
        Installed     = [bool]$exe
        ExePath       = $exe
        Running       = [bool]$running
        Process       = $running
        GamesRunning  = @($games)
        HasGames      = ($games.Count -gt 0)
    }
}

function Stop-SteamAndChildren {
    param($Info)
    if ($null -eq $Info) { $Info = Get-SteamInfo }
    foreach ($g in @($Info.GamesRunning)) {
        Write-NetLog (T 'LogRestart' $g.Name $g.ProcessId)
        try { Stop-Process -Id $g.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
    }
    Start-Sleep -Seconds 1
    Get-Process steam, steamwebhelper -ErrorAction SilentlyContinue | ForEach-Object {
        Write-NetLog (T 'LogRestart' $_.Name $_.Id)
        try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch {}
    }
    Start-Sleep -Seconds 2
}

function Start-SteamApp {
    param($Info)
    if ($null -eq $Info) { $Info = Get-SteamInfo }
    if (-not $Info.ExePath -or -not (Test-Path $Info.ExePath)) { return $false }
    Write-NetLog (T 'LogStartApp' 'Steam')
    Start-Process -FilePath $Info.ExePath | Out-Null
    $deadline = (Get-Date).AddSeconds(35)
    do {
        Start-Sleep -Seconds 2
        if (Get-Process steam -ErrorAction SilentlyContinue) { return $true }
    } while ((Get-Date) -lt $deadline)
    return [bool](Get-Process steam -ErrorAction SilentlyContinue)
}

function Get-ConfiguredRestartApps {
    $list = New-Object System.Collections.Generic.List[object]
    $helpers = Get-Prop $script:Config 'helpers'
    $apps = @(Get-Prop $helpers 'restart_apps')
    foreach ($a in $apps) {
        if ($null -eq $a) { continue }
        $name = [string](Get-Prop $a 'name')
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        $procNames = @()
        $rawNames = Get-Prop $a 'process_names'
        if ($null -eq $rawNames) { $rawNames = Get-Prop $a 'process' }
        if ($rawNames -is [string]) { $procNames = @($rawNames) }
        elseif ($rawNames) { $procNames = @($rawNames | ForEach-Object { [string]$_ }) }
        $exe = [string](Get-Prop $a 'exe')
        $list.Add([pscustomobject]@{
            Name          = $name
            ProcessNames  = $procNames
            Exe           = $exe
        })
    }
    return @($list)
}

function Get-AppRuntime([string]$Name, [string[]]$ProcessNames, [string]$Exe) {
    $procs = @()
    foreach ($n in @($ProcessNames)) {
        if ([string]::IsNullOrWhiteSpace($n)) { continue }
        $short = $n -replace '\.exe$', ''
        try { $procs += @(Get-Process $short -ErrorAction SilentlyContinue) } catch {}
    }
    $procs = @($procs | Where-Object { $_ } | Sort-Object Id -Unique)
    $path = $Exe
    if ([string]::IsNullOrWhiteSpace($path) -or -not (Test-Path $path)) {
        foreach ($p in $procs) {
            try {
                if ($p.Path -and (Test-Path $p.Path)) { $path = $p.Path; break }
            } catch {}
        }
    }
    $envMap = $null
    if ($procs) { $envMap = Get-AnyProcProxy $procs }
    return [pscustomobject]@{
        Name          = $Name
        Running       = ($procs.Count -gt 0)
        Processes     = $procs
        ProcessNames  = @($ProcessNames)
        Exe           = $path
        Env           = $envMap
    }
}

function Stop-NamedProcesses {
    param([object[]]$Processes)
    foreach ($p in @($Processes)) {
        if ($null -eq $p) { continue }
        Write-NetLog (T 'LogRestart' $p.Name $p.Id)
        try { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } catch {
            Write-NetLog (T 'StopFailed' $p.Name $_.Exception.Message)
        }
    }
    Start-Sleep -Seconds 2
}

function Start-ExeIfPresent {
    param([string]$Name, [string]$Exe)
    if ([string]::IsNullOrWhiteSpace($Exe) -or -not (Test-Path $Exe)) { return $false }
    Write-NetLog (T 'LogStartApp' $Name)
    try { Start-Process -FilePath $Exe | Out-Null; return $true } catch { return $false }
}

# ---- env + system proxy ----

function Set-UserProxyEnv {
    param([string]$Url)
    foreach ($n in @('HTTP_PROXY', 'HTTPS_PROXY', 'ALL_PROXY', 'http_proxy', 'https_proxy', 'all_proxy')) {
        [Environment]::SetEnvironmentVariable($n, $Url, 'User')
        Set-Item -Path "Env:$n" -Value $Url
    }
    [Environment]::SetEnvironmentVariable('NO_PROXY', $script:NoProxy, 'User')
    [Environment]::SetEnvironmentVariable('no_proxy', $script:NoProxy, 'User')
    $env:NO_PROXY = $script:NoProxy
    $env:no_proxy = $script:NoProxy
    try { [NetFixNative]::BroadcastEnv() } catch {}
    Write-NetLog (T 'LogSetEnv' $Url $script:NoProxy)
}

function Set-SystemProxyOn {
    param([string]$Server)
    $reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    $cur = Get-ItemProperty $reg -ErrorAction SilentlyContinue
    $override = ''
    if ($cur) { $override = [string](Get-Prop $cur 'ProxyOverride' '') }
    if ([string]::IsNullOrWhiteSpace($override) -or $override -notmatch 'localhost|127\.0\.0\.1|<local>') {
        $override = 'localhost;127.0.0.1;*.local;<local>'
    } else {
        $need = @()
        if ($override -notmatch 'localhost') { $need += 'localhost' }
        if ($override -notmatch '127\.0\.0\.1') { $need += '127.0.0.1' }
        if ($need.Count -gt 0) { $override = (($need -join ';') + ';' + $override) }
    }
    Set-ItemProperty -Path $reg -Name ProxyEnable -Value 1 -Type DWord
    Set-ItemProperty -Path $reg -Name ProxyServer -Value $Server
    Set-ItemProperty -Path $reg -Name ProxyOverride -Value $override
    try { [NetFixNative]::BroadcastInet() } catch {}
    Write-NetLog (T 'LogSetSysProxy' $Server)
}

function Disable-SystemProxy {
    $reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    Set-ItemProperty -Path $reg -Name ProxyEnable -Value 0 -Type DWord
    # Leave ProxyServer in place so One-click repair can turn it back on easily.
    try { [NetFixNative]::BroadcastInet() } catch {}
    Write-NetLog (T 'LogDisableSysProxy')
}

function Invoke-SyncProxy {
    param([int]$Port)
    $url = "http://127.0.0.1:$Port"
    $server = "127.0.0.1:$Port"
    Set-UserProxyEnv $url
    Set-SystemProxyOn $server
}

# ---- diagnosis ----

function Get-Diagnosis {
    $proxies = @(Get-ListeningProxies)
    $sys = Get-SystemProxy
    $http = Get-UserEnv 'HTTP_PROXY'
    $https = Get-UserEnv 'HTTPS_PROXY'
    $all = Get-UserEnv 'ALL_PROXY'
    $no = Get-UserEnv 'NO_PROXY'
    $tun = Get-TunAdapterUp
    $alive = @($proxies | Where-Object { $_.Alive })
    $preferred = Get-PreferredPort $proxies $sys
    $clients = @(Get-InstalledProxyClients)

    $codexInfo = Get-CodexInfo
    $codexEnabled = Test-HelperEnabled 'codex' $codexInfo.Installed
    $steamInfo = Get-SteamInfo
    $steamEnabled = Test-HelperEnabled 'steam' ($steamInfo.Installed -or $steamInfo.Running)

    $codexEnv = $null
    if ($codexInfo.Running) { $codexEnv = Get-AnyProcProxy $codexInfo.Processes }
    $steamEnv = $null
    if ($steamInfo.Running -and $steamInfo.Process) { $steamEnv = Get-ProcProxyMap $steamInfo.Process.Id }

    $customApps = @()
    foreach ($def in Get-ConfiguredRestartApps) {
        $customApps += , (Get-AppRuntime $def.Name $def.ProcessNames $def.Exe)
    }

    $items = New-Object System.Collections.Generic.List[object]
    $problems = New-Object System.Collections.Generic.List[string]
    $level = 'ok'

    if ($alive.Count -eq 0) {
        $items.Add([pscustomobject]@{ Status = 'bad'; Title = (T 'LocalProxy'); Text = (T 'LocalProxyNone') })
        $problems.Add((T 'ProblemNoProxy'))
        $level = 'bad'
    } else {
        $names = ($alive | ForEach-Object { $_.Display }) -join $(if ($script:Lang -eq 'zh') { '，' } else { ', ' })
        $items.Add([pscustomobject]@{ Status = 'ok'; Title = (T 'LocalProxy'); Text = (T 'LocalProxyOk' $names) })
        if ($alive.Count -gt 1) {
            $items.Add([pscustomobject]@{ Status = 'warn'; Title = (T 'MultipleProxy'); Text = (T 'MultipleProxyWarn') })
            if ($level -eq 'ok') { $level = 'warn' }
        }
    }

    $expectUrl = $null
    $expectServer = $null
    if ($preferred) {
        $expectUrl = "http://127.0.0.1:$preferred"
        $expectServer = "127.0.0.1:$preferred"
    }

    if ($sys.Enable -ne 1) {
        $items.Add([pscustomobject]@{ Status = 'bad'; Title = (T 'SystemProxy'); Text = (T 'SystemProxyOff') })
        $problems.Add((T 'ProblemSysOff'))
        $level = 'bad'
    } elseif ($expectServer -and ($sys.Server -notmatch [regex]::Escape($expectServer))) {
        $items.Add([pscustomobject]@{ Status = 'bad'; Title = (T 'SystemProxy'); Text = (T 'SystemProxyMismatch' $sys.Server $expectServer) })
        $problems.Add((T 'ProblemSysPort'))
        $level = 'bad'
    } else {
        $shown = if ($sys.Server) { $sys.Server } else { (T 'NotSet') }
        $items.Add([pscustomobject]@{ Status = 'ok'; Title = (T 'SystemProxy'); Text = (T 'SystemProxyOk' $shown) })
    }

    $envWrong = $false
    if ($expectUrl) {
        foreach ($pair in @(@{ N = 'HTTP_PROXY'; V = $http }, @{ N = 'HTTPS_PROXY'; V = $https }, @{ N = 'ALL_PROXY'; V = $all })) {
            if ([string]$pair.V -ne $expectUrl) { $envWrong = $true }
        }
        if ($envWrong) {
            $shown = if ($http) { $http } else { (T 'Empty') }
            $items.Add([pscustomobject]@{ Status = 'bad'; Title = (T 'EnvVars'); Text = (T 'EnvWrong' $shown $expectUrl) })
            $problems.Add((T 'ProblemEnv'))
            $level = 'bad'
        } else {
            $noText = if ($no) { $no } else { (T 'NotSet') }
            $items.Add([pscustomobject]@{ Status = 'ok'; Title = (T 'EnvVars'); Text = (T 'EnvOk' $expectUrl $noText) })
            if (-not $no -or $no -notmatch 'localhost') {
                $items.Add([pscustomobject]@{ Status = 'warn'; Title = 'NO_PROXY'; Text = (T 'NoProxyWarn') })
                if ($level -eq 'ok') { $level = 'warn' }
            }
        }
    } else {
        $shown = if ($http) { $http } else { (T 'Empty') }
        $items.Add([pscustomobject]@{ Status = 'warn'; Title = (T 'EnvVars'); Text = (T 'EnvNoProxyAvail' $shown) })
        if ($level -eq 'ok') { $level = 'warn' }
    }

    $codexStale = $false
    if ($codexEnabled) {
        if ($codexInfo.Running) {
            $ce = $null
            if ($codexEnv -and $codexEnv.ContainsKey('HTTP_PROXY')) { $ce = $codexEnv['HTTP_PROXY'] }
            if ($expectUrl -and $ce -and $ce -ne $expectUrl) {
                $codexStale = $true
                $items.Add([pscustomobject]@{ Status = 'bad'; Title = (T 'Codex'); Text = (T 'CodexStale' $ce $expectUrl) })
                $problems.Add((T 'ProblemCodex'))
                $level = 'bad'
            } elseif ($expectUrl -and -not $ce) {
                $items.Add([pscustomobject]@{ Status = 'ok'; Title = (T 'Codex'); Text = (T 'CodexRunningOpaque') })
            } else {
                $items.Add([pscustomobject]@{ Status = 'ok'; Title = (T 'Codex'); Text = (T 'CodexRunning' $(if ($ce) { $ce } else { (T 'Unread') })) })
            }
        } elseif ($codexInfo.Installed) {
            $items.Add([pscustomobject]@{ Status = 'ok'; Title = (T 'Codex'); Text = (T 'CodexNotRunning') })
        }
    }

    $staleApps = New-Object System.Collections.Generic.List[object]
    $appRows = New-Object System.Collections.Generic.List[object]

    if ($steamEnabled -and $steamInfo.Running) {
        $se = $null
        if ($steamEnv -and $steamEnv.ContainsKey('HTTP_PROXY')) { $se = $steamEnv['HTTP_PROXY'] }
        $row = [pscustomobject]@{ Kind = 'steam'; Name = 'Steam'; Info = $steamInfo; Stale = $false; Env = $se }
        if ($expectUrl -and $se -and $se -ne $expectUrl) {
            $row.Stale = $true
            $staleApps.Add($row)
            $appRows.Add([pscustomobject]@{ Status = 'warn'; Title = 'Steam'; Text = (T 'AppStale' 'Steam' $se) })
            $problems.Add((T 'ProblemApp' 'Steam'))
            if ($level -eq 'ok') { $level = 'warn' }
        } else {
            $suffix = if ($se) { " ($se)" } else { '' }
            $appRows.Add([pscustomobject]@{ Status = 'ok'; Title = 'Steam'; Text = (T 'AppRunning' 'Steam' $suffix) })
        }
    }

    foreach ($app in $customApps) {
        $ce = $null
        if ($app.Env -and $app.Env.ContainsKey('HTTP_PROXY')) { $ce = $app.Env['HTTP_PROXY'] }
        $row = [pscustomobject]@{ Kind = 'custom'; Name = $app.Name; Info = $app; Stale = $false; Env = $ce }
        if ($app.Running -and $expectUrl -and $ce -and $ce -ne $expectUrl) {
            $row.Stale = $true
            $staleApps.Add($row)
            $appRows.Add([pscustomobject]@{ Status = 'warn'; Title = $app.Name; Text = (T 'AppStale' $app.Name $ce) })
            $problems.Add((T 'ProblemApp' $app.Name))
            if ($level -eq 'ok') { $level = 'warn' }
        } elseif ($app.Running) {
            $suffix = if ($ce) { " ($ce)" } else { '' }
            $appRows.Add([pscustomobject]@{ Status = 'ok'; Title = $app.Name; Text = (T 'AppRunning' $app.Name $suffix) })
        }
    }

    foreach ($r in $appRows) { $items.Add($r) }

    $tip = $null
    if ($alive.Count -gt 0) {
        $tunText = if ($tun) { T 'TipTunOn' } else { T 'TipTunOff' }
        $tip = $tunText + (T 'TipSlow')
    }

    $summary = if ($problems.Count -eq 0) {
        if ($level -eq 'warn') { T 'SummaryWarn' } else { T 'SummaryOk' }
    } else {
        $join = if ($script:Lang -eq 'zh') { '；' } else { '; ' }
        T 'SummaryBad' ($problems -join $join)
    }

    return [pscustomobject]@{
        Proxies        = $proxies
        Alive          = $alive
        Preferred      = $preferred
        ExpectUrl      = $expectUrl
        ExpectServer   = $expectServer
        System         = $sys
        UserHttp       = $http
        UserHttps      = $https
        UserAll        = $all
        UserNo         = $no
        Items          = $items
        Problems       = $problems
        Level          = $level
        Summary        = $summary
        Tip            = $tip
        Tun            = $tun
        Clients        = $clients
        Codex          = $codexInfo
        CodexEnabled   = $codexEnabled
        CodexStale     = $codexStale
        Steam          = $steamInfo
        SteamEnabled   = $steamEnabled
        CustomApps     = $customApps
        StaleApps      = @($staleApps)
        HasStaleApps   = ($staleApps.Count -gt 0)
    }
}

function Save-VerifySnapshot {
    $dir = $env:NETFIX_VERIFY_DIR
    if ([string]::IsNullOrWhiteSpace($dir)) { return }
    try {
        if (-not (Test-Path $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
        $d = $script:LastDiagnosis
        if ($null -eq $d) { return }
        $lines = @()
        $lines += 'TIME=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
        $lines += 'SUMMARY=' + $d.Summary
        $lines += 'LEVEL=' + $d.Level
        $lines += 'PREFERRED=' + $d.Preferred
        $lines += 'SYSPROXY=' + ("Enable={0};Server={1}" -f $d.System.Enable, $d.System.Server)
        $lines += 'USER_HTTP=' + $d.UserHttp
        foreach ($it in $d.Items) { $lines += ("ITEM`t{0}`t{1}`t{2}" -f $it.Status, $it.Title, $it.Text) }
        if ($d.Tip) { $lines += 'TIP=' + $d.Tip }
        Set-Content -Path (Join-Path $dir 'diagnosis.txt') -Value $lines -Encoding UTF8
        if ($script:MainForm) {
            $bmp = New-Object System.Drawing.Bitmap $script:MainForm.Width, $script:MainForm.Height
            $script:MainForm.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle 0, 0, $script:MainForm.Width, $script:MainForm.Height))
            $bmp.Save((Join-Path $dir 'window.png'), [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp.Dispose()
        }
    } catch {
        Write-NetLog ("Failed to write verification snapshot: $($_.Exception.Message)")
    }
}
