# Microsoft Store submission: Quick Lookup Dictionary 1.0.0

Status on 2026-12-29. The package is built; the steps below are the owner's work in Partner Center. Labels of Partner Center fields change over time; where a label is a guess it is marked *check wording*.

## 1. The package to upload

| Item | Value |
|---|---|
| File | `C:\Users\Dienv\ql-msix\release-1.0.0\QuickLookupDictionary_1.0.0.0_x64.msix` (1,438 MB, unsigned; the Store signs it) |
| SHA-256 | `50E294FF1D2E0A52D43B61D18AFBD7565CEF2EEF45C419519885671C9A919782` |
| Identity | `inV.QuickLookupDictionary`, `CN=6EEFC71B-DF39-4D0E-91FB-8C7C92F84485`, publisher display name `Điền Vũ` |
| Version | `1.0.0.0` (pubspec `1.0.0+1`; the fourth part is always 0) |
| Architecture, minimum OS | x64; Windows 10 1809 (10.0.17763.0) |
| Languages declared | `en-us`, `vi-vn` |
| Contents | App, three app-local VC++ runtime DLLs, 16 dictionary packs and `catalog.json` |
| Local test copy | `QuickLookupDictionary_1.0.0.0_x64_testsigned.msix` in the same folder; install it with `Add-AppxPackage` after trusting the test certificate. Never upload this one |

Built with `tool/windows/make_msix.ps1 -PackDir <packs> -TestSign`, from the commit on branch `feat/phase-01-release` (see the pull request). Rebuild after any change to the code or the manifest; the version must then rise (1.0.1.0 and so on) only if this package was already uploaded to a submission that went to certification.

## 2. Before you start (owner, no Partner Center needed)

| # | Task | Notes |
|---|---|---|
| 1 | Merge pull request #17 | Contains the packaging fix (runtime DLLs) and version 1.0.0 |
| 2 | Run the Windows App Certification Kit on the package | Needs administrator rights, so the agent cannot do it. Install the test-signed package first, then run `appcert.exe` (Windows Kits) as administrator, test "Validate Windows Desktop app" or "Validate Store app" on the installed package. Expected: PASS with the two optional warnings explained in the certification notes (§5) |
| 3 | Clean-machine test | USB test on the other PC (in progress). Check: first start, Ctrl+Alt+D in Notepad, tray menu, Credits and licenses, uninstall. Use the 1.0.0.0 test-signed package, not the 0.1.0.0 one on the USB |
| 4 | Privacy policy URL | Decided: GitHub Pages, source in site/, deployed by .github/workflows/pages.yml after the merge to main. URL: https://dienvu1008.github.io/Quick-Lookup/privacy.html (Vietnamese: privacy-vi.html). Open it in a browser after the merge and before pasting it into Partner Center. When the policy changes, edit docs/distribution/privacy-policy.md and both pages in site/ together |
| 5 | Contact email | Decided: tgb19870810@gmail.com (already in the policy). Use it as the support contact in Partner Center |
| 6 | Screenshots | Done 2026-12-30: five PNG files, 1366 × 768, from the 1.0.0 build with a clean data folder, in `C:\Users\Dienv\ql-store-screenshots`: 01-search, 02-entry, 03-popup (Ctrl+Alt+D over Notepad), 04-settings, 05-credits. Captions: search across four languages; full entry with translations and examples; lookup of the selected word in any app; choose how the selection is read; credits and licenses for every source |
| 7 | Artwork terms | Confirm the image generator allows the picture as a commercial app icon (open item since step 8 part 1) |

## 3. Partner Center steps

Dashboard: Apps and games, Quick Lookup Dictionary, then the pending submission (submission 1 is a draft from the spike; reuse it or start a new one).

1. **Pricing and availability**
   - Markets: all, or at least Vietnam, United States, Germany, China (*China may need extra documents; leave it out if the form asks for them*).
   - Price: Free. Visibility: Public.
   - Schedule: choose **manual publish** for the first submission, so that certification passing does not publish by itself.
2. **Properties**
   - Category: Education, or Books & reference (*check wording*); sub-category if offered.
   - Privacy policy URL: the GitHub Pages link from §2 item 4.
   - Website and support contact: the repository URL and the email.
   - System requirements: leave the defaults; the app needs no minimum RAM beyond what the listing states. Mention about 3 GB of disk space in the description (the packs are 2.7 GB).
3. **Age ratings** (IARC questionnaire)
   - No violence, sexual content, gambling or purchases; no user-generated content shared with others; no chat; no location. Dictionary example sentences come from Tatoeba and Wiktionary, which can contain mild adult words; answer honestly if the form asks about "user-generated or third-party content". Expected result: 3+ or 7+.
4. **Packages**
   - Upload the `.msix` from §1. Wait for "Validated".
   - Device families: Windows 10/11 Desktop only.
   - If Partner Center asks for an `.msixupload`: the spike `.msix` validated in submission 1, so a plain `.msix` is accepted.
5. **Store listings** (add English (United States) and Vietnamese)
   - Description, short title and "What's new" text: copy from [store-listing.md](store-listing.md). Check that each stays under the field limit.
   - Screenshots from §2 item 6, with a one-line caption each.
   - Store logos: the 1:1 (300 × 300) and 2:3 (720 × 1080) images are optional if the package carries logos; add them if the form requires them (*check wording*; generate from `assets/branding` with `tool/branding/make_icons.ps1` if needed).
   - Search terms (up to 7): offline dictionary, English Vietnamese dictionary, German dictionary, Chinese dictionary, translate selected text, hotkey lookup.
   - Copyright and trademark info: `© 2026 Điền Vũ`.
6. **Submission options**
   - Restricted capability `runFullTrust`: paste the justification text from [microsoft-store-certification-notes.md](microsoft-store-certification-notes.md) (341 characters; the box may stop at about 500).
   - Notes for certification: paste the text in §5 below.
   - Publish: manual (see step 1).
7. **Submit to the Store.** Certification usually takes from a few hours to a few days (*unverified*). The package is 1.4 GB, so allow extra time for the upload.

## 4. After certification

| Step | Detail |
|---|---|
| Publish now | Press it yourself after the status is "Certified" and "Release to the Store" shows (*check wording*) |
| Install from the Store | On a PC without developer tooling: first start (pack check takes 30 to 45 s), Ctrl+Alt+D in Notepad, tray, Credits. The WindowsApps folder is read-only; this is the first real test of reading the packs from there (risk in [microsoft-store-readiness.md](microsoft-store-readiness.md) §6) |
| Tag | `v1.0.0` on the release commit; `sdk-v1.0.0` in the LKP repository (OQ-10), or record the exception in the changelog if the release stays on `sdk-v0.10.0` |
| Keep | The submitted `.msix` and its SHA-256; the Store allows rolling back to an earlier package |
| Updates | Raise the version (`pubspec.yaml`, for example 1.0.1), rebuild with `make_msix.ps1`, upload to a new submission |

## 5. Notes for certification (updated for the real application)

> Offline multilingual dictionary (English, Vietnamese, German, Chinese). All data ships in the package; no network, account or analytics.
>
> How to test: start the app from the Start menu. A main window opens with a search box; type "house" and press Enter to see the entry. Closing the window leaves the app in the notification area (tray icon). To test system-wide lookup: open Notepad, type "house", select it, press Ctrl+Alt+D. A small dictionary window appears at the cursor. Press Esc to close it; focus returns to Notepad. The tray icon menu has Open Quick Lookup, Look up the clipboard, Settings and Quit. The Credits screen (the information icon in the top bar, then "Credits and licenses") lists every data source and license. In Settings, "Reading the selection" can be set to "Accessibility only", which never sends a copy command.
>
> Start at sign-in uses a startupTask that is disabled by default; the user turns it on in Windows Settings, Apps, Startup.
>
> The first start checks the dictionary packs (about 30 to 45 seconds on an HDD) before search is available.
>
> WACK reports two optional Package sanity warnings: NOTICES.Z is Flutter's compressed license file, not an archive of executables; the "blocked executables" strings occur in the Flutter engine DLL and in the SQLite dictionary data. The app never starts other processes.
>
> Dictionary data: Wiktionary (via Kaikki.org), CC-CEDICT, Tatoeba and others, CC BY-SA 4.0 and compatible licenses.

## 6. Risks to watch

- Certification may ask why `SendInput` and a global hotkey are needed; the justification text answers it. The simulated copy can be switched off in Settings ("Reading the selection", "Accessibility only").
- A 1.4 GB upload can time out on a slow connection; retry from Packages.
- A rejection costs one review cycle and does not harm the product; fix the reported point, raise nothing unless the package changes, and resubmit.
