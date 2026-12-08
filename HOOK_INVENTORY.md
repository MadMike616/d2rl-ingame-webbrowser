# Hook Inventory — Webbrowser In-Game Plugin

## Plugin metadata

| Field | Value |
|---|---|
| Plugin name | Webbrowser In-Game Plugin |
| Plugin ID | d2rl-ingame-webbrowser |
| Release version | 1.2.37 |
| Inventory updated | 2026-12-08 |
| Source revision | Release runtime/config SHA-256 a677e7763fe1d9ee3c3bf4ad04b6f2cef8d511cd2b99ccb0c2dbb7259aa37cce |
| D2R build(s) audited | Not validated |
| D2RLoader SDK / Plugin ABI | SDK 0.5.0, ABI 5 |
| Audit status | Complete |

## Scope and method

Inspected `src/plugin.cpp`, `src/cef_client.cpp`, `src/plugin.rc`, and `CMakeLists.txt` for plugin-owned native or operating-system hook installation and patching. The only direct hook site is a thread-scoped Win32 keyboard hook used while the browser panel is open. Ordinary D2RLoader panel, resource, and shared-event service calls are not hook sites.

## Hook sites

| Site ID | Type | Target | Address / identifier | Operation | Guard / validation | Source reference | Notes |
|---|---|---|---|---|---|---|---|
| H-01 | Win32 input-message | D2RLoader game-host window thread, `WH_KEYBOARD` | N/A | `SetWindowsHookExW` installs `BrowserKeyboardHookProc`; `UnhookWindowsHookEx` removes it | Requires a valid game-host window belonging to the current process and a resolved window thread; only active while CEF is open and removed when the browser closes | `src/plugin.cpp` — `InstallBrowserEscapeHook`, `BrowserKeyboardHookProc`, `RemoveBrowserEscapeHook` | Filters Escape so the in-game panel closes before the pause menu. |

## Known collision overlaps

| Other plugin | Shared target | Relationship | Evidence / notes |
|---|---|---|---|
| Shared Stash Page Text | `WH_KEYBOARD` on the D2RLoader game-host thread | Possible shared thread keyboard-hook chain | Both source snapshots install thread-scoped keyboard hooks for UI input. |

## Audit notes

No native executable hook, patch, vtable replacement, or shared native-slot replacement was found. The hook site is unchanged from v0.2.35. Source audit is complete; in-game validation of v0.2.36 was not performed.

Release 1.2.36 source review: TOML installation completion and configuration mirroring add no native hook, patch, vtable, or OS input-hook targets. Hook-site changes since the previous release: none. Startup completion was checked in the testing environment; the existing native validation limits above still apply.

ABI 5 migration (2026-12-06): source-owned hook sites and expected-byte witnesses are retained from this plugin's own baseline. Rebuilt for D2RLoader 1.4.0-beta. Existing audit limitations remain; in-game verification is pending.


Release preparation 2026-12-08: verified against the authoritative repaired source. Native profiles, assembly adapters, interception addresses and expected byte contracts are unchanged. Only the normal-probability Release build is distributed.
