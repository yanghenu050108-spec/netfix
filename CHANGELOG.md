# Changelog

All notable changes to this project are documented in this file.
本项目的重要变更会记录在此。

## 1.0.0 — 2026-12-01

First public release of **上网一键修复 (NetFix)**.

- Auto-detect a listening local HTTP proxy on common Windows client ports, and identify well-known clients when possible.
- Align current-user `HTTP_PROXY` / `HTTPS_PROXY` / `ALL_PROXY` / `NO_PROXY` and the Windows system proxy; broadcast the change to running apps.
- Let the user pick a port when several proxies are listening; never invent a port when none are.
- Never turn the system proxy off unless the user explicitly chooses that advanced action.
- Optional, config-driven helpers for apps that only read proxy settings at process start, including auto-detected OpenAI Codex desktop and Steam.
- Visual UI in Chinese and English, per-user install, desktop and Start Menu shortcuts.
- MIT license.
