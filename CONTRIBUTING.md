# Contributing

Thank you for considering a contribution to NetFix / 上网一键修复.

## Guidelines

- Keep the default experience **zero-config**. A new Windows PC should work without a `config.yaml`.
- Do not hard-code one person's install path, drive letter, package family name, game, or proxy port as a default.
- Do not turn the Windows system proxy off except behind an explicit, well-warned advanced action.
- Do not delete application login data. A cache reset must back up first.
- User-facing text should be available in both Simplified Chinese and English.
- Target Windows 10/11 and Windows PowerShell 5.1 (Windows Terminal / PowerShell 7 is fine, but 5.1 must keep working).

## Development

The runnable scripts live in `src/`. After a code change, run `scripts/Install-NetFix.ps1` to copy them to `%LOCALAPPDATA%\NetFix`, or run `src/Start-NetFix.vbs` directly from a clone.
