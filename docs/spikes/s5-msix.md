# Spike S5 (with part of S4): full-trust MSIX with the real packs, WACK, install into WindowsApps

Date: 2026-12-22. Status: **passed.** WACK passed locally and Partner Center **validated** the uploaded package (2026-12-23). Full certification is deliberately deferred to an early Phase 01 build.
Code: [`experiments/popup-spike/msix`](../../experiments/popup-spike/msix/).

## 1. Question

Does the popup app from [spike S1](s1-windows-popup.md), packaged as a full-trust MSIX that holds all 16 packs, pass the
Windows App Certification Kit? Does it install into the read-only `WindowsApps` folder, and can the SDK open the packs there?
The section also records the size and timing numbers that spike S4 asks for.

## 2. Package

| Item | Value |
|---|---|
| Manifest | `Windows.FullTrustApplication` entry point, `rescap:runFullTrust`, a `windows.startupTask` (disabled by default), `TargetDeviceFamily Windows.Desktop` min 10.0.17763.0. Identity `QuickLookup.Spike`, publisher `CN=QuickLookupSpike` (placeholders) |
| Content | Flutter release build plus `packs/` holding `catalog.json` and the 16 packs of 2026.12.18, byte-identical |
| Layout size | 2,834 MB |
| `.msix` size | **1,431 MB** (makeappx compression; LKP's gzip estimate was 1,462 MB) |
| Build time | `makeappx pack` 217 s; copying the packs into the layout 43 s; signing 11 s |
| Tooling | Windows SDK 10.0.26100 `makeappx` and `signtool`, by hand. The `msix` pub package was not used |

## 3. Windows App Certification Kit

WACK 10.0.26100 on Windows 11 Pro 10.0.22631, x64, run against the signed `.msix`. It took 495 s.
**Overall result: PASS.** 22 of 24 tests passed. The two optional tests that failed are both false positives:

| Test | Result | Reason | Action |
|---|---|---|---|
| Package sanity: Archive files usage (optional) | FAIL | `data\flutter_assets\NOTICES.Z` is Flutter's compressed license file. It is not an archive containing PE files | None. Explain in the certification notes if asked |
| Package sanity: Blocked executables (optional) | FAIL | Strings such as "cmd", "cdb", "REG" and "csi" appear in `flutter_windows.dll` (it references `CreateProcessW`) and in the binary content of the SQLite packs (for example `knowledge_de-audio`) | None. Explain in the certification notes |
| All others: signing, UAC run level, manifest, registry, banned files, private code signing, branding, debug configuration, special-use capabilities, WinRT metadata, platform files, DPI awareness | PASS | | |

Important: **WACK passing is not Store certification.** Partner Center reviews the `runFullTrust` justification and the app's behavior
separately. The local WACK result removes the technical blockers only.

## 4. Install and run from WindowsApps

The package was signed with a self-signed test certificate (`CN=QuickLookupSpike`, 30 days). The certificate was trusted in
`LocalMachine\TrustedPeople` only for the install, then removed again (verified: no longer trusted). The package itself stays installed.

| Check | Result |
|---|---|
| `Add-AppxPackage` of the 1.43 GB package | **63 s** |
| Install location | `C:\Program Files\WindowsApps\QuickLookup.Spike_0.0.1.0_x64__bkra21rcrn0w8` |
| App start from the Start menu entry (AUMID) | Runs full trust, registers the hotkey |
| SDK opens the packs from the read-only install folder | **Yes**: 16 packs, 0 problems, 1,227 ms. The verification state from earlier runs was reused, so no hashing happened; a new app version re-hashes (about 30 s) |
| Sidecar files (`-wal`, `-shm`, `-journal`) in the install folder | None |
| Pack integrity after install | SHA-256 of `vi-media` matches `catalog.json` |
| Pack files readable by the normal user | Yes (hash computed without elevation). Relevant to the CC BY-SA question in [licensing](../distribution/licensing-and-attribution.md#4-risk-store-packaging-and-cc-by-sa): the files are not locked away from the user |
| User data and temp | The full-trust packaged app wrote its state file and user database to the normal `%TEMP%` (`C:\Users\<user>\AppData\Local\Temp`), not to a virtualized package folder. The product must use `getApplicationSupportDirectory()` and confirm where that resolves when packaged |
| Packaged app, hotkey and capture (dev-mode registration, earlier run) | Hotkey, simulated copy, popup and focus return worked. 45 of 50 captures succeeded; the 5 failures were caused by the test file in Notepad having lost its last line, not by packaging |
| Packaged app memory | 120 to 132 MB working set |
| Owner hands-on test of the package installed in WindowsApps | **Passed** (2026-12-22): popup works on hotkey |

### Repack with the Partner Center identity (2026-12-23)

The same layout was repacked with `inV.QuickLookupDictionary` / `CN=6EEFC71B-DF39-4D0E-91FB-8C7C92F84485` / `Điền Vũ`, version `1.0.0.0` ([identity and notes](../distribution/microsoft-store-certification-notes.md)). Two files: an unsigned `.msix` for upload (1,431 MB, makeappx 223 s) and a copy signed with a local test certificate that has the same subject. WACK on the signed copy: **OVERALL PASS**, 22 of 24, the same two optional false positives (489 s). The test certificate was trusted only during the run and removed afterwards.

### Partner Center upload (2026-12-23, done by the owner)

`QuickLookupDictionary_1.0.0.0_x64_store.msix` (1,431 MB, unsigned) was uploaded to submission 1 in the browser. Status: **Validated** (Packages: Complete). Submission options: Complete, set not to publish automatically. Not submitted for certification. Still "Not started": Pricing and availability, Properties, Age ratings, Store listings. The page also showed that IARC has updated its age-rating questionnaire.

Finding: the submission lists "Languages supported in packages" from the manifest `<Resources>`. The spike declares only `en-us`. To have a Vietnamese Store listing, the Phase 01 manifest must also declare `vi-vn` (Flutter's `msix` tooling or the hand-written manifest).

## 5. Findings

1. **MSIX with packs inside works on the technical level.** No blocker was found for the Store path recommended in [Microsoft Store readiness](../distribution/microsoft-store-readiness.md). ADR 0004's Windows choice (one MSIX with all 16 packs) stands.
2. A 1.43 GB download is what each user gets, and an app update that changes any file may download much of it again. Delta-update behavior is still unmeasured. If it is poor, the audio packs (521 MB on disk) move to an optional package.
3. Certification notes must explain `runFullTrust`, the global hotkey, simulated Ctrl+C (`SendInput`), the startup task, and that nothing goes over the network.
4. Building the MSIX by hand with `makeappx` and `signtool` is simple and scriptable, so the release CI can use it directly. A Store submission needs a `.msixupload` (or the `.msix`) with the Partner Center identity.
5. Test-harness lesson (process, not product): automated keystrokes once went into another window because Windows refused the foreground change. Harnesses now open a new file each run and must only run when the desktop is not in use. Each keystroke must be preceded by a foreground check.

## 6. Pending

| Item | Needs |
|---|---|
| Partner Center upload validation (no publishing) | Identity received and packaged. Owner uploads `QuickLookupDictionary_1.0.0.0_x64_store.msix` in the browser; full certification is deferred to an early Phase 01 build ([why](../distribution/microsoft-store-certification-notes.md#how-to-do-the-dry-run-without-publishing)) |
| Update over an installed version (S4) | Build 0.0.2.0, install over 0.0.1.0, measure time and check that user data survives |
| Delta size of an update | Only measurable through the Store |
| Uninstall behavior | `Remove-AppxPackage`, then check what remains in `%TEMP%` and AppData |

## 7. Cleanup on this machine

The spike package `QuickLookup.Spike` is still installed (remove it with `Get-AppxPackage QuickLookup.Spike | Remove-AppxPackage`).
The test certificate remains only in the current user's personal store (`Cert:\CurrentUser\My`, subject `CN=QuickLookupSpike`). It expires on 2027-01-21 and is no longer trusted machine-wide.
The layout and `.msix` (about 4.3 GB) are in `C:\Users\Dienv\ql-msix`, outside the repository.
