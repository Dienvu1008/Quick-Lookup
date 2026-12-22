# Risks and limitations

Likelihood (L) and impact (I): Low, Medium, High. "Evidence" says whether the risk comes from an observation or is a judgment.

## 1. Risk register

| ID | Risk | L | I | Evidence | Mitigation | Trigger to act |
|---|---|---|---|---|---|---|
| R-01 | LKP has no license; Quick Lookup cannot be openly licensed or built by outsiders on top of it | High | High | Observed: no LICENSE file; `license: null` | Owner decides L1 and ADR 0006 before the first release | Before any public release or outside contribution |
| R-02 | Play Asset Delivery files may not behave like normal files for in-place SQLite (relocation, invalidation after update) | Medium | High | Judgment from PAD docs | Spike S3 on a real device; keep SDK verification on every start; repair flow | S3 fails or updates invalidate packs |
| R-03 | Windows popup cannot meet latency or focus rules from a single Flutter window | Medium | High | Judgment | Spike S1; fallback to native helper process (ADR 0003 option D) | S1 misses P-04 |
| R-04 | Windows resident memory too high for an always-on tray app | Medium | Medium | Observed: empty Flutter app 154 MB before packs | Spike S1 measures; helper process; lower SQLite cache | P-08 exceeded |
| R-05 | Store certification rejects or questions `runFullTrust`, `SendInput` or the mouse hook | Medium | High | Unverified | Spike S5; hooks and simulated copy optional and documented; non-Store build as fallback | Certification feedback |
| R-06 | Closed-test requirement (12 testers, 14 days) delays Play release | High | Medium | Verified requirement | Start recruiting during build; consider an organization account (OQ-9) | Step 6 reached without testers |
| R-07 | Store review rejection cycles | High | Medium | Judgment | Plan one rejection per store; complete declarations carefully | Submission |
| R-08 | Context-aware lookup is weaker than promised | High | Medium | Observed: relevance 0 in 6 of 7 samples; always ambiguous | Present ranked candidates; do not claim automatic sense choice; LKP task L7 | User feedback |
| R-09 | No synonyms, antonyms, word families or collocations in the data | Certain | Medium | Observed: `wordRelation = 0` | Not in Phase 01; LKP task L6 before Phase 02 | Phase 02 planning |
| R-10 | First-run verification of 2.9 GB takes 28 s on desktop and 45 s on a phone, on every app update | High | Medium | Observed and LKP-reported | Preparation screen; task L3 (per-language verification); smaller installs | User complaints or abandonment |
| R-11 | Tests depend on real packs that are not published; contributors and CI cannot reproduce | High | Medium | Observed: packs only on owner's disk | Sample packs for CI; task L4/L5 to publish a dataset release | Before accepting contributors |
| R-12 | CC BY-SA "no technological measures" clause vs store packaging | Low to Medium | High | Judgment, no legal review | Public dataset release, link in Credits, legal review (OQ-1) | Before release |
| R-13 | SDK is 0.9.0; MINOR bumps may break the API until 1.0.0 | Medium | Medium | LKP semver policy rule 2 | Pin tag; upgrade PRs with integration tests; coordinate with LKP 1.0.0 | New `sdk-v*` tag |
| R-14 | One maintainer for both repositories | High | Medium | Observed | Keep decisions in ADRs; automate checks; small PRs | Burnout or absence |
| R-15 | `flutter_tts` applies the Kotlin Gradle plugin (a future Flutter version will reject it) and needs NuGet on Windows | Medium | Low | Observed warning and build failure without nuget | Pin Flutter; watch the plugin; fallback is a small custom channel | Flutter upgrade fails |
| R-16 | Name collision: GTK app `quick-lookup` and a PowerToys plugin use the name | Medium | Medium | Observed via GitHub search | Check Play and Partner Center names; distinctive store title; trademark check | Name rejected |
| R-17 | Clipboard-based capture exposes text to clipboard history | Medium | Medium | Judgment from platform behavior | UI Automation first; restore clipboard; disclose; setting to turn off | Privacy review |
| R-18 | Android tested only on one reference phone (Android 12) | Medium | Medium | Observed: one device attached to the LKP checks, none during this phase | Add a low-end and a newer-Android device; Play pre-launch report | Before closed test |
| R-19 | Policy statements in this repository can go stale (target API level, closed-test rules) | High | Low | Dates recorded | Re-verify at submission; dates on every sourced claim | Each release |
| R-20 | Effort for native modules is unknown | High | Medium | No estimate possible before spikes | Step 0 spikes produce estimates | After spikes |

## 2. Known limitations of the current platform (Observed)

- Search relevance for unscoped one-letter queries is slow (up to 328 ms on desktop).
- German lookups sit at the edge of LKP's 50 ms target on the reference phone (51.9 ms p95).
- Audio coverage is partial: 26,289 en lexemes and 2,392 vi lexemes have recordings. TTS covers the rest, and Vietnamese, German and Chinese device voices depend on the OS.
- Indirect translations through English may be wrong for polysemous words; the UI labels them.
- Dictionary data comes from Wiktionary and CC-CEDICT and contains their errors and omissions. Quality is not claimed beyond the sources.
- The SDK does not play audio or draw images; the application does.
- Some Windows applications (elevated windows, certain games, remote desktop sessions) cannot be captured.

## 3. Findings that LKP should handle

Tasks L1 to L8 in [SDK integration](architecture/sdk-integration.md#6-proposed-lkp-tasks-not-done).
