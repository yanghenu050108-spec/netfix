# NetFix (上网一键修复)

<p align="center">
  <img src="assets/icon-256.png" width="96" alt="NetFix">
</p>

<p align="center">
  Detect a listening local HTTP proxy and align the current user's environment
  variables and the Windows system proxy.<br>
  Zero-config by default. On a new PC, download the project, optionally edit a
  small config file, and keep using it.
</p>

<p align="center">
  <a href="README.md">中文</a> ·
  Windows 10 / 11 · PowerShell 5.1 · <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="assets/screenshots/window-en.png" width="760" alt="NetFix main window">
</p>

## What it does

On Windows, browsers, terminals, and many apps each read the **system proxy** and the user environment variables `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, and `NO_PROXY`. If a proxy client changes its port, only one of those settings is updated, or a program was started before the change, you get the familiar mess: the proxy looks "on", but the app cannot connect.

**NetFix** will:

- Find a **listening** local HTTP proxy and identify common clients when possible (Clash Verge, Clash for Windows, iKuuu, v2rayN, Hiddify, FlClash, sing-box, and similar tools)
- Point the current user's environment variables and the Windows system proxy at that port, then broadcast the change
- Let you pick a port in the UI when several proxies are listening, so they do not fight over the system proxy
- **Never invent a port** if nothing is listening. It will ask you to open your proxy client, and can launch one when it can be discovered
- Optionally help restart apps that only read the proxy when they start (for example OpenAI Codex desktop if it is installed, Steam, or programs you list in the config)

A new Windows PC should work with no config in the common case.

## What it will not do

- **It will not turn the system proxy off unless you explicitly choose that advanced action.** Turning the system proxy off is a common footgun: sites that only work through the proxy (including some search or documentation sites) fail immediately. The Advanced menu warns you before doing this
- **It cannot switch a proxy client's node, or change Global / Rule mode**, unless that client documents a local API (NetFix does not call such APIs today). If downloads are very slow, switch the client to Rule mode, pick a low-latency node, and start the download again
- It does not read or store subscription URLs, node addresses, or passwords
- It does not delete application login data. A Codex proxy-cache reset, if you ask for one, always backs up the cache folder first and leaves `CODEX_HOME` and chat history untouched. You may need to sign in once more
- It does not change DNS, the hosts file, or the firewall, and it does not need administrator rights

## Install

1. Download and extract this repository (or `git clone` it anywhere)
2. If you downloaded a zip from a browser, unblock the files first from a PowerShell prompt in the project folder:

```powershell
Get-ChildItem -Recurse | Unblock-File
```

3. Run the installer (current user only, no administrator rights):

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\Install-NetFix.ps1
```

You can also right-click `scripts\Install-NetFix.ps1` in Explorer and choose "Run with PowerShell".

The program is copied to `%LOCALAPPDATA%\NetFix`. Shortcuts named **上网一键修复** are created on the Desktop and in the Start Menu. An existing `config.yaml` is never overwritten.

To run it without installing, double-click `src\Start-NetFix.vbs`.

## Usage

When a browser, terminal, or app cannot get online:

1. Make sure your proxy client itself is running
2. Open NetFix
3. Read the current status. If several proxies are listening, pick one
4. Click the blue **One-click repair** button

**Sync proxy only** updates the environment variables and the system proxy without restarting anything. Apps that are already open usually need a restart before they see new environment variables. Most browsers follow the system proxy and do not need a restart.

If a program is still using an old proxy, NetFix will ask before restarting it. It will not close a running game without confirmation.

The UI defaults to Chinese on a Chinese Windows install, and to English otherwise. Use the **中文 | English** switch in the title header, or set `language` in the config.

## Optional configuration

Most computers do not need a config file. Add one only if:

- Your proxy port is not in the built-in common list
- Several proxies are listening and you want a preferred port
- You want One-click repair to offer to restart additional apps
- You want to force Codex or Steam helpers on or off

Copy [`config.example.yaml`](config.example.yaml) from the repository root to one of these locations, then edit it:

- `%LOCALAPPDATA%\NetFix\config.yaml` (recommended after install)
- The same folder as `NetFix.ps1` (portable use)

A `.yml` or `.json` file in the same role also works. Set `NETFIX_CONFIG` to use a custom path.

When you change computers, download the project and install it again. If you have a `config.yaml`, copy it to the matching location on the new PC to keep your extra ports, preferred port, and restart list.

## Limitations

- NetFix only fixes the case where a local HTTP proxy is already listening, but the system proxy and user environment are out of sync. It cannot start a working network for you if the client is not running, the node is down, or the remote site itself is failing
- The system proxy is set to an HTTP address (`127.0.0.1:port`). A client that only exposes SOCKS, with no HTTP or mixed port, may not be treated as a usable proxy
- If a protected process's environment cannot be read, the status line will say so. The system proxy and user variables are still aligned to the port you chose
- Logs are written to `%LOCALAPPDATA%\NetFix\logs`. They record diagnoses and local ports, not subscriptions or credentials

## Uninstall

```powershell
.\scripts\Uninstall-NetFix.ps1
```

To keep your config and logs:

```powershell
.\scripts\Uninstall-NetFix.ps1 -KeepUserData
```

Uninstall **does not** change the system proxy or environment variables, so other software does not suddenly lose its proxy. Reinstall and run One-click repair if you need to realign them.

## License

Released under the [MIT License](LICENSE). Use it on your own machines, and contributions are welcome — please keep the default experience zero-config, and do not hard-code one person's paths, drive letters, games, or proxy ports as defaults. See [CONTRIBUTING.md](CONTRIBUTING.md).
