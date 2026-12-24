# Open questions and decisions needed

"Blocking" means Phase 01 step 1 should not start until the question has an answer.

| ID | Question | Why it matters | Recommended answer | Blocking |
|---|---|---|---|---|
| OQ-1 | Which license for Quick Lookup, and should LKP get a license (task L1)? Is a legal review of the code/data split and the CC BY-SA clause acceptable? | Public repository without a license grants no rights; upstream is unlicensed | **Decided 2026-12-23**: Apache-2.0 for Quick Lookup (committed). LKP: Apache-2.0 decided 2026-12-24 (LKP PR #4). The legal review remains open | L1 and legal review before release |
| OQ-2 | Who is the first audience, and is "en + vi up front, de + zh on demand" right for Android? Which UI languages? | Determines asset-pack layout and first-run experience | **Decided 2026-12-23**: Vietnamese speakers learning en, de, zh; en + vi up front, de + zh on demand; UI in English and Vietnamese | Done |
| OQ-3 | Application identity: Android `applicationId`, Windows `Identity Name`/`Publisher`, brand name and domain | Application ID cannot change after publishing | **Decided 2026-12-23**: Android `com.dienvu1008.quicklookup` (owner chose between `io.` and `com.`; `com.` is the common convention). Windows: `inV.QuickLookupDictionary` / `CN=6EEFC71B-DF39-4D0E-91FB-8C7C92F84485` from Partner Center | Done |
| OQ-4 | Is a native helper process acceptable if the single-window popup fails spike S1? | Changes the Windows architecture | Yes, only if S1 fails | No (decided by spike) |
| OQ-5 | Is the name "Quick Lookup" available and defensible in both stores? Check Play Console, Partner Center, and a trademark search | Name collisions observed | **Decided 2026-12-23**: store name "Quick Lookup Dictionary" in both stores (reserved in Partner Center). Play availability and a trademark search still to check | Play name at Play Console setup |
| OQ-6 | Which physical devices count as the reference set? | Performance and memory targets need hardware | Galaxy Note10+ (Android 12), one low-end Android 10 or 11 device, one newer Android 15 or 16 device, this PC plus a low-spec Windows PC | No |
| OQ-7 | How will Windows get large additional language packs after 1.0? | Own hosting has recurring cost and ToS issues | Decide in Phase 04 by comparing MSIX optional packages, GitHub Releases, and a paid CDN | No |
| OQ-8 | Pricing (free, paid, donation) and default for lookup history (on or off) | Store forms and the privacy policy depend on both | Free for 1.0; history on with a clear switch | Before submission |
| OQ-9 | Play account type: personal (12 testers for 14 days) or organization (needs D-U-N-S) | Release timeline | Personal account is simplest; plan the tester group now | Before step 6 |
| OQ-10 | Release with `sdk-v0.9.0` or wait for `sdk-v1.0.0`? | LKP says 1.0.0 becomes the version at the first app release | Tag `sdk-v1.0.0` from LKP when the app candidate is ready, then upgrade the pin | No |
| OQ-11 | Should LKP publish dataset release 2026.12.18 (tag and release asset with checksums)? | Needed for CI, contributors and the CC BY-SA mitigation | Yes (task L4) | Before accepting contributors |
| OQ-12 | Is middle-click lookup a must-have for 1.0? | It adds hook risk and certification risk | Treat as optional; hotkey and clipboard are the core | No |
| OQ-13 | Does the dataset flag offensive or vulgar entries for the content rating and an optional filter? | Content rating answers | Check LKP schema in Phase 01 step 3 | No |
| OQ-14 | May the project use GitHub Pages for the privacy policy and support page? | Store listings need a URL | Yes, free | Before submission |
