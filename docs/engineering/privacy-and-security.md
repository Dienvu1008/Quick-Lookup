# Privacy and security

Principles: offline by default, no account, no analytics SDK, no network calls in Phase 01 beyond what the store delivers, least permissions.
This document is the engineering basis for the privacy policy and the store declarations. It is not legal advice; a legal review is an open question (OQ-1).

## 1. Data inventory

| Data | Where | Leaves device? | Notes |
|---|---|---|---|
| Dictionary packs | App storage (read-only) | No | Public data |
| Saved items, collections, tags, notes | User Database (SQLite) in the app support directory | When the user exports a backup file; on Android also Android Auto Backup of `user.sqlite` only (Google account backup, encrypted by the platform; rules in `android/app/src/main/res/xml/`) | Notes may be personal |
| Lookup history, with optional sentence context | User Database | Only via a backup file or Android Auto Backup | Can be switched off and cleared; default on (owner decision OQ-8) |
| Settings | JSON file | No | Excluded from backups by default |
| Clipboard text and selected text | Memory only, used for one lookup | No | Not logged, not stored unless the user saves or history is on |
| Logs | Local rotating file | Only if the user shares the diagnostic bundle | Never contains lookup text, notes or clipboard content |
| Crash information | Local only in Phase 01 | No | A "copy diagnostics" action lets the user attach it to a report |

## 2. Permissions and capabilities

| Platform | Phase 01 | Not requested |
|---|---|---|
| Android | None beyond defaults. Intent filters for `SEND` and `PROCESS_TEXT`. Play Asset Delivery: spike S3 showed the library does **not** add `INTERNET`, but adds `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `WAKE_LOCK`, `ACCESS_NETWORK_STATE` and `RECEIVE_BOOT_COMPLETED`; removal is to be tested | Overlay, accessibility, storage-wide access, notifications, background location, contacts, microphone, camera, `QUERY_ALL_PACKAGES` |
| Windows | Full-trust desktop app for hotkey, tray and input synthesis (`runFullTrust`, to be confirmed in spike S5) | Network capabilities, broad file system access, microphone |

A CI step audits the merged Android manifest and the MSIX manifest against these lists.

## 3. Native integration risks

| Risk | Mitigation |
|---|---|
| Simulated copy exposes the user's selection to clipboard history and cloud clipboard | Done in step 5: UI Automation first (reads the selection without the clipboard); the copy puts every saved format back and marks the restored copy so history and cloud clipboard skip it; the copied selection itself can still enter clipboard history, which the settings text says; "Accessibility only" never touches the clipboard |
| Low-level mouse hook could be read as a keylogger by security software | Hook is opt-in, off by default, handles only the configured middle-click gesture, no logging of events, source is public |
| Always-on-top popup could cover sensitive windows | Popup is small, dismisses on Esc and focus loss, never captures keystrokes beyond its own controls |
| Global hotkey conflicts | Registration failure is reported and the key can be changed |
| Android clipboard reads | Only on explicit user action in the foreground |
| Logging | Structured events without text; SDK `LkpLogger` adapter drops user content |
| Synchronization (future) | End-to-end encrypted operations, explicit opt-in, see [synchronization strategy](../architecture/synchronization-strategy.md) |

## 4. Storage security

User data is stored in the app sandbox (Android app-private storage; Windows `%LOCALAPPDATA%` of the package). No additional at-rest encryption in Phase 01; the platform's disk encryption and sandbox apply. Backup files are plain SQLite files; the export message says the file is not encrypted. An encrypted backup option is a Phase 02 candidate.

## 5. Supply chain

Public repository, secret scanning with push protection, signed commits not required, Dependabot grouped updates reviewed by hand, Actions pinned, signing keys outside the repository, release environment with required reviewers. The LKP dependency is a tagged git ref verified against the lock file.

## 6. AI and speech providers (Phase 03 and later)

Disabled by default. The SDK's `ConsentStore` requires explicit per-provider consent, and a cloud TTS or AI provider is skipped before any call when consent is missing (LKP requirement, covered by LKP tests). Quick Lookup shows the provider name, what is sent, and a revoke button. AI output is labeled and never replaces dictionary data.

## 7. Privacy policy requirements

The policy page (hosted on GitHub Pages or the repository, free) must state: no account; no analytics; what is stored locally; clipboard and selection behavior; optional backups; contact address; the data-sharing answer "none" for the Play Data safety form; the dataset licenses by link to the Credits screen.
