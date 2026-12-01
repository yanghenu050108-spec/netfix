# Security Policy

NetFix only changes the current Windows user's proxy environment:

- User-level environment variables: `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, `NO_PROXY` (and the lowercase names of the same variables)
- The current-user Internet Settings keys that control the Windows system proxy (`ProxyEnable`, `ProxyServer`, and `ProxyOverride` when localhost bypass is missing)

It does **not** require administrator rights, does not read or write proxy subscription URLs or node credentials, and does not log passwords or tokens.

A Codex cache reset, if you ask for one, only renames the app's own proxy cache folder after making a timestamped backup. It never deletes Codex login data or `CODEX_HOME`.

## Reporting a vulnerability

Please open a GitHub issue or security advisory on the project's repository, without including subscription links, node credentials, or personal machine paths.
