# Microsoft Store readiness

Verification date for sourced facts: **2026-12-22**. *Unverified* items come from general knowledge and must be re-checked in Partner Center.
Sources: [research sources](../research-sources.md).

## 1. Requirements verified from official pages

| Requirement | Detail | Source |
|---|---|---|
| Developer account | Individual and Company accounts. With the new onboarding flow at `storedeveloper.microsoft.com` there is **no registration fee** for either type. Individual accounts require identity verification with a government ID and a selfie and must use a personal Microsoft account. Individual is for developers not publishing in relation to a business, trade or profession; otherwise use Company. Changing Individual to Company is not supported | Microsoft Learn, open a developer account (updated 2026-10-29) |
| Package size | `.msix`, `.appx`, `.msixbundle`: 25 GB maximum per package or bundle | Microsoft Learn, app package requirements |
| Upload file | `.msixupload` for Store submission, created by Visual Studio, contains a symbols file for crash analytics | same |
| Signing | MSIX and AppX packages submitted to the Store need no CA-trusted certificate; the Store re-signs with a Microsoft certificate after certification. **MSI or EXE installers are not re-signed**: you must Authenticode-sign them yourself. A package distributed outside the Store must be signed with your own certificate | same |
| Version numbers | For Windows 10/11 packages the fourth section is reserved for the Store and must be `0` at build time; other sections 0 to 65535, the first not 0. You can roll back to a previously shipped package | same |
| Certification tooling | Run the Windows App Certification Kit before submitting | same |
| Flutter guidance | MSIX via the `msix` pub package; the Store handles certificates | docs.flutter.dev, building Windows apps |

## 2. Packaging options compared

| Option | Store listing | Install and update | Signing cost | Fit for 2.94 GB of packs | Verdict |
|---|---|---|---|---|---|
| **MSIX in the Microsoft Store** | Yes | Store-managed, clean uninstall, delta updates (*Unverified* detail) | Free (Store re-signs) | Fits (25 GB limit). Store hosts the bytes at no cost to us | **Recommended for 1.0** |
| EXE/MSI installer submitted to the Store (unpackaged Win32) | Yes (*Unverified*: the Store links to an installer URL that we host) | Our installer's logic | Requires our own Authenticode certificate (paid) | We would host 1.46 GB (cost, bandwidth) | Not for 1.0 |
| MSIX sideloaded from our site | No | App Installer file, auto-update possible | Needs a trusted certificate (paid) | Hosting cost | Later, optional |
| Classic installer (Inno Setup) from our site | No | Our updater | Certificate recommended to avoid SmartScreen warnings | Hosting cost | Later, optional |
| Portable zip | No | Manual | None | Manual | Developer or fallback only |

MSIX also confines installation and removal (no stray files) but runs desktop apps with limited file-system virtualization. A packaged full-trust app can still register a global hotkey, show a tray icon and use `SendInput`, but this has to be demonstrated by spike S5 (certification for the restricted `runFullTrust` capability is *Unverified* here).

## 3. Package identity and manifest

- Reserve the app name in Partner Center first. The reserved name and the identity values (`Identity Name`, `Publisher`, `PublisherDisplayName`) come from the dashboard and must match the manifest exactly (case-sensitive) (Verified, Microsoft Learn).
- `msix` package settings: `display_name`, `publisher_display_name`, `identity_name`, `publisher`, `msix_version`, `capabilities`, `store: true`, and a startup task for "start at sign-in" (*Unverified* option names; confirm when implementing).
- Architecture: x64 first. ARM64 Flutter Windows builds are supported by recent Flutter, to be evaluated after 1.0 (*Unverified*).
- Minimum OS: Windows 10 version supported by Flutter; set `MinVersion` consistently.

## 4. Submission checklist

| Item | Status |
|---|---|
| Partner Center account | Done (owner, 2026-12-23) |
| Name reservation | Done: identity `inV.QuickLookupDictionary`, see [identity and notes](microsoft-store-certification-notes.md) |
| Upload validation in Partner Center | Done 2026-12-23: spike package **Validated** in submission 1 (draft, not submitted) |
| MSIX built from release CI, WACK clean | WACK PASS on a hand-built package with all 16 packs (spike S5, 2026-12-22); two optional false positives to explain. CI build to do |
| `runFullTrust` justification text and test notes for certification | Draft in [certification notes](microsoft-store-certification-notes.md) |
| Age rating questionnaire (IARC) | To do (*Unverified*: standard Store flow) |
| Privacy policy URL (required when the app accesses personal data or the network; provide anyway) | To do |
| Listing: description, screenshots (at least one), icons and logos, search keywords, support URL | To do. Each listing language must be declared in the package manifest `<Resources>` (spike declared only en-us; add vi-vn) |
| Notes for certification | To do: explain hotkey, tray, simulated copy, and that nothing is sent over the network |
| Pricing and availability | Free (owner decision OQ-8 if paid) |
| Third-party notices and Credits screen | To do |
| Clean install, upgrade and uninstall tests | To do |
| Crash and error handling, offline operation, accessibility | See testing strategy |
| Rollback plan | Keep every released package; the Store allows choosing a previous package |

## 5. Windows-specific acceptance

A-01, A-08 to A-12, A-14, A-15; install size and update time recorded in spike S4; memory targets P-08, P-09, P-11.

## 6. Risks specific to the Store

- Certification may question `SendInput` or a global mouse hook; keep hook and simulated copy optional and documented.
- Store install of a 1.46 GB download: time, interrupted installs and update behavior (spike S4).
- The WindowsApps folder is read-only and permission-restricted; check pack opening and CC BY-SA "no technical measures" concerns ([licensing](licensing-and-attribution.md#4-risk-store-packaging-and-cc-by-sa)).
