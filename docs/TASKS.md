## 2026-12-09 — E1 PDF/CBZ reader chrome QA verified

Reproduced/fixed persistent idle previous/next buttons; all buttons +zoom row share hide/reveal. Reused existing text ProgressLine2dp overlay without source insets. Final serial gate GREEN42s:163tests/33skip/0fail, lint131existing warnings/0errors/no new. Final APK installed; actual PDF/CBZ6s drag-hold/release, pinch/+/-/1x, navigation/bookmark cold reopen and text-reference matrix PASS. Real visibility scenario CBZrun37/PDF guardedrun39 PASS. Original PDF2/CBZ3/hollow bookmarks restored, settings unchanged; no E1 blocker or running command. Report `docs/qa/book-formats/QA-2026-12-09.md`; latest handoff has exact paths. Existing tablet/audio hardware/TalkBack limits and Claude external-review wait remain; no export/commit.

## 2026-12-08 — full-screen PDF/CBZ correction

Removed page64dp/42dp reserved bands and root safe-area padding. Curl/zoom fill the same edge-to-edge parent as text; only floating chrome uses safeDrawingPadding. Source/mutation layout contracts PASS; final serial lint/unit/build GREEN41s,163tests/33skip/0fail,131existing lint warnings/0errors/no new; final app/test APKs installed via SimDeck. Actual E1 full-screen visible/hidden chrome matrix still pending exclusive device window. See `docs/qa/book-formats/QA-2026-12-08.md` and latest handoff; no native logic changes or settings/input/export/commit.

## 2026-12-08 — fixed reader chrome correction (Android agent)

- **In progress:** PDF/CBZ share text reader icon chrome and transparent1–4x zoom controls; old Zoom text button removed, pinch/slider/+/- synchronize and1x returns curl. Native first-pinch +500turn/clamp/reuse/exit regression GREEN; JVM163tests/33skip/0fail. Final title/slider gate GREEN24s (lint131existing warnings/0errors/no new findings); final APKs installed and native GREEN.
- **Pending device window:** actual E1 AFTER PDF/CBZ +text reference and pinch/slider/navigation/bookmark matrix; another app competed for foreground input, UI input paused by parent until user response. E2 external ownership unchanged.
- Evidence: `docs/qa/book-formats/QA-2026-12-08.md`. Claude review remains waiting, no code export/commit.

# Tasks

## Final Android EXIF gate — 2026-12-07

CBZ JPEG EXIF6 native RED reproduced100x200; bounded orientation/display-size fix GREEN200x100 with clockwise pixel checks. Platform ExifInterface only, no dependency. Required serial lint/tests/buildPASS163tests33skip0fail (`android-cbz-exif-checks.log`); native parity+EXIF+32page500turn10zoomPASS max36,987,752retained bytes (`android-cbz-exif-green.log`). Original E1 System/night=no retained. Detailed source/evidence and remaining hardware limits: [QA report](qa/book-formats/QA-2026-12-07.md). No active commands; Android ownership returned to root. Claude Code review waiting; no source export/commit/push.


## Android QA follow-up 2026-12-07

Viewport clipping/header/zoom leak fixed and observed on E1; explicit FB2 cover regression RED/GREEN; previous/next semantics localized. Serial lint/tests/build PASS163 tests33skips; latest native harness PASS incl Kindle TOC. Detailed evidence and remaining gaps: [QA report](qa/book-formats/QA-2026-12-07.md). Focused continuation:32page500turn+10zoom session PASS max36,987,752 retained bytes; vi/en Home light/dark and vi fixed/grid zoom/pan inspected; original E1 System/night=no restored. Tablet blocked by no catalog images/E2 external ownership. Next: remaining hardware/accessibility and annotation/audio matrix in QA report; do not repeat passed checks without new edits. Claude Code review waiting by user instruction.

## Checkpoint 2026-12-07 — multi-format WIP

- User approved PDF/CBZ fixed-page curl/zoom and FB2/MOBI/AZW3 through existing text engine; both platforms authorized. libmobi v0.12 conditional integration approved. Changes remain uncommitted.
- New format detection/import, resource limits, fixed-page state/rendering and bounded native Kindle bridge are present. Fixtures include authored cases and upstream HUFF/hybrid with attribution.
- Android native instrumentation `build/qa/book-formats/device-huff-formats.log`: PASS for PDF/CBZ/FB2/MOBI/AZW3, DRM, XXE, cancellation and import. iOS Kindle focused suite `huff-native-tests.log`: 3 tests, 0 failures.
- iOS queued-prefetch-after-close regression reproduced, then fixed with serial document worker + generation invalidation; full suite rerun PASS: 170 tests, 5 skipped, 0 failures (`resumed-suite-retry.log`). First full rerun was interrupted by app reinstall, not a passing check.
- Remaining: UI phone/tablet, curl/zoom/rotation/lifecycle/accessibility/memory checks and independent Claude Code review. On 2026-12-07 user explicitly declined sending source to Anthropic: keep review waiting, never retry external review or substitute builder self-review.
- Native LGPL distribution/relink packaging not independently verified. No store release, signing changes, commit or push authorized.
- Exact next action: continue local UI QA through SimDeck: zoom, rotation, lifecycle, accessibility, tablet, memory, text-format audio/search/annotations. PDF enlarged-output regression reproduced and fixed by explicit CGContext scaling; `pdf-scale-suite.log` PASS (170 tests, 5 skips), touched Swift lint PASS; simulator screenshot confirms fit. Android final lint/build PASS (162 JVM tests, 33 skips). Independent review remains waiting. Shared acceptance: root `docs/product-loop/acceptance.md`.



2026-12-09: PDF/CBZ unused viewport now uses white page paper at fit/curl/zoom, keeping source aspect ratio. Native pixel checks and installed-device visual PASS; see root build/qa/real-books/QA-page-paper.md for scoped validation.
