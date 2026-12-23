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

## Notes for certification (draft, English, paste into the submission)

> Quick Lookup Dictionary is an offline multilingual dictionary (English, Vietnamese, German, Chinese). All dictionary data ships inside the package; the app makes no network connections and has no account or analytics.
>
> Why the app is a full-trust desktop app (`runFullTrust`): its main feature is system-wide lookup. While the app runs in the notification area, the user selects a word in any application and presses a global shortcut (default Ctrl+Alt+D, registered with `RegisterHotKey`). The app then copies the selection by sending Ctrl+C to the foreground window (`SendInput`), restores the user's previous clipboard content, and shows a small dictionary window next to the cursor. Esc or clicking elsewhere closes it and returns focus to the previous window. These Win32 functions are not available to sandboxed apps.
>
> Start at sign-in uses a `windows.startupTask` that is disabled by default; the user can enable it in Settings.
>
> How to test: start the app, open Notepad, type "house", select it with the mouse, press Ctrl+Alt+D. The dictionary window appears with the entry. Press Esc.
>
> The Windows App Certification Kit reports two optional "Package sanity" warnings: `data\flutter_assets\NOTICES.Z` is the compressed open-source license file of the Flutter framework (not an archive of executables), and the "blocked executables" strings are found in the Flutter engine library and inside the SQLite dictionary data files; the app never starts other processes.
>
> Dictionary data: Wiktionary (via Kaikki.org), CC-CEDICT, Tatoeba and others under CC BY-SA 4.0 and compatible licenses; full credits are shown in the app.

The last two paragraphs must be updated for the real application (Credits screen, Settings, tray icon), which the spike does not have.

## How to do the dry run without publishing

1. In the product, start a submission. Under **Submission options**, choose that the submission is **not published automatically** after certification ("Publish manually" / do not publish until you select Publish now), and under **Pricing and availability → Visibility** choose a private or hidden option. *Unverified option labels; check the current Partner Center wording.*
2. **Packages**: upload `QuickLookupDictionary_1.0.0.0_x64_store.msix` (unsigned; the Store signs it). Upload-time validation checks the identity, version and package format. This is the main thing the dry run can prove today.
3. **Stop before "Submit to the Store"** for the spike. Reason: the spike starts with its window parked off-screen and has no visible main window, Credits screen or tray icon. A reviewer would likely see "nothing happens" and fail it under the functionality requirements. A rejection is harmless but costs a review cycle and tells us nothing new. Full certification is best done with an early Phase 01 build that has a visible window, the tray icon and the Credits screen.
