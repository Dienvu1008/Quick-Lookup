# ADR 0006: Project license (recommendation, owner decision pending)

Status: **Accepted for Quick Lookup** (owner, 2026-12-23): Apache-2.0, `LICENSE` and `NOTICE` committed. The LKP license (task L1) is a separate change in the LKP repository and still needs its own approval. Date: 2026-12-22.

## Problem
A public repository without a license grants others no rights, and a license is hard to take back once granted. The choice must fit
the dependencies, the store distribution model, intended commercial use, and the data licenses.

## Facts (Verified)
- LKP (the upstream dependency) has **no license** (`gh api` reports `license: null`; no LICENSE file in `git ls-files`).
- Dictionary packs are CC BY-SA 4.0 with source attributions; audio and media items keep their own licenses. ADR 0016 of LKP records the owner's
  decision that code stays separate from share-alike data. It also states that no legal review was made.
- Direct dependencies seen so far are permissive: Flutter and Dart (BSD-3-Clause), `drift` (MIT), `sqlite3` (MIT), `flutter_tts` (MIT). Each must be re-checked by the license check in CI.
- Microsoft Store and Google Play accept open-source and proprietary apps.

## Alternatives
| Option | For | Against |
|---|---|---|
| Apache-2.0 | Permissive, explicit patent grant, compatible with all dependencies seen, no obligation on the owner's store builds | Anyone may publish a rebranded clone (trademark and store-listing names are the defense) |
| MIT | Shortest | No patent grant |
| GPL-3.0 or AGPL-3.0 | Prevents closed forks | Friction with store terms and with any future dual licensing; scares contributors; the owner's own commercial plans stay possible only as sole copyright holder |
| Source-available (PolyForm Noncommercial, BUSL) | Protects against clones | Not open source; may conflict with a public-repo, community-friendly goal |
| No license (all rights reserved) | Keeps every option open | Contributions and forks are not allowed; looks unfinished |

## Recommendation
**Apache-2.0 for Quick Lookup source code**, together with the same license for LKP, with the dictionary data kept under CC BY-SA 4.0 and
distributed outside the repository. Reasoning: the product is meant to be commercially distributed, the dependencies are permissive, and the data
license is already isolated from code by LKP's ADR 0016.

The owner approved this on 2026-12-23. LKP itself still has no license; until task L1 is done, outside contributors can use Quick Lookup's code under Apache-2.0 but have no license for the LKP SDK it depends on. Also required before publishing the license: a legal review of the CC BY-SA boundary between code and packs
(Open Question OQ-1), and a trademark check of the name "Quick Lookup" (OQ-5).

## Revisit when
The owner wants dual licensing, paid features under a different license, or counsel disagrees with the code/data separation.
