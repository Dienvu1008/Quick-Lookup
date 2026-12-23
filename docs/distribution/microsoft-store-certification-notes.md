# Microsoft Store: package identity and notes for certification

## Product identity (from Partner Center, 2026-12-23)

| Manifest field | Value |
|---|---|
| `Package/Identity/Name` | `inV.QuickLookupDictionary` |
| `Package/Identity/Publisher` | `CN=6EEFC71B-DF39-4D0E-91FB-8C7C92F84485` |
| `Package/Properties/PublisherDisplayName` | `Điền Vũ` |
| Reserved name used as `DisplayName` | `Quick Lookup Dictionary` (assumed from the identity name; confirm it equals the reserved name exactly) |

These values are public (they appear in every installed package). The values must match the manifest exactly, case-sensitive.
Version rule: the first part may not be 0 and the fourth must be 0 (Verified, Microsoft Learn). The spike package uses `1.0.0.0`; real releases use `1.0.BUILD.0` with BUILD ≥ 1.

## Restricted capability justification (`runFullTrust`)

Observed 2026-12-23: the justification box truncated the first draft after about 486 characters, so its limit is probably 500 (*not confirmed by documentation*). Use this text (341 characters):

> Offline dictionary with system-wide lookup. The user selects a word in any app and presses a global shortcut (RegisterHotKey, Ctrl+Alt+D). The app copies the selection by sending Ctrl+C (SendInput), restores the clipboard, and shows a small window at the cursor. These Win32 APIs need full trust. No network access, no account, no analytics.

Shorter fallback (250 characters):

> System-wide dictionary lookup: a global hotkey (RegisterHotKey) copies the selected text from any app (SendInput Ctrl+C, clipboard restored) and shows a popup at the cursor. These Win32 APIs need full trust. Offline; no network, account or analytics.

## Notes for certification (separate field in Submission options)

The rest of the explanation goes into the **Notes for certification** field of the submission, not into the capability box (801 characters; the field's limit is *unverified*):

> Offline multilingual dictionary (English, Vietnamese, German, Chinese). All data ships in the package; no network, account or analytics.
>
> How to test: start the app (it waits in the background), open Notepad, type "house", select it, press Ctrl+Alt+D. A small dictionary window appears at the cursor. Press Esc to close it; focus returns to Notepad.
>
> Start at sign-in uses a startupTask that is disabled by default.
>
> WACK reports two optional Package sanity warnings: NOTICES.Z is Flutter's compressed license file, not an archive of executables; the "blocked executables" strings occur in the Flutter engine DLL and in the SQLite dictionary data. The app never starts other processes.
>
> Dictionary data: Wiktionary (via Kaikki.org), CC-CEDICT, Tatoeba and others, CC BY-SA 4.0 and compatible licenses.

For the real application, update "How to test" (tray icon, visible main window) and mention the Credits screen.
## How to do the dry run without publishing

1. In the product, start a submission. Under **Submission options**, choose that the submission is **not published automatically** after certification ("Publish manually" / do not publish until you select Publish now), and under **Pricing and availability → Visibility** choose a private or hidden option. *Unverified option labels; check the current Partner Center wording.*
2. **Packages**: upload `QuickLookupDictionary_1.0.0.0_x64_store.msix` (unsigned; the Store signs it). Upload-time validation checks the identity, version and package format. This is the main thing the dry run can prove today.
3. **Stop before "Submit to the Store"** for the spike. Reason: the spike starts with its window parked off-screen and has no visible main window, Credits screen or tray icon. A reviewer would likely see "nothing happens" and fail it under the functionality requirements. A rejection is harmless but costs a review cycle and tells us nothing new. Full certification is best done with an early Phase 01 build that has a visible window, the tray icon and the Credits screen.
