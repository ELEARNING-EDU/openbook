# Tasks

## Zoom visibility verification 2026-12-09

- Existing iOS source confirmed PDF/CBZ toolbar+zoom row idle-hide/tap-reveal together; actual12s slider drag remains visible past6.5s, release+idle hides all. Evidence docs/qa/zoom-visibility/QA-2026-12-09.md; no iOS code changes/new build/test counts. Prior178tests/5skip/0fail unchanged-source gate remains documented.
- User now authorizes Android E1; prior E1availability blocker cleared. Android E1 PDF/CBZ/text-reference/zoom/persistence proof PASS; PDF run39/CBZ run37 saved scenarios PASS with actual fixture titles reconciled. Next action: physical accessibility/audio and independent Claude review remain separate pending gates. No source export/commit.

## Fullscreen correction 2026-12-08

- Removed reserved page header/footer and safe-area padding. Native hosting frame regression RED118..842 vs0..874 →GREEN; fullsuite178tests/5skip/0fail, strict changed lint0. Exactapp SimDeck-installed, fullscreen fit/zoom inspected; see docs/qa/fixed-reader-ui/QA-2026-12-08.md.
- Keep chrome overlay safe but never inset page. Android finalcode/checks/APK installed; E1visualstillpendingavailability. Next action: remaining actual E1 fullscreen visible/hidden QA when available. No commit/sourceexport; Claude review waiting.

## Checkpoint 2026-12-08 — PDF/CBZ UI correction

- User specified existing text-reader chrome, hidden unsupported controls and transparent floating zoom minus/slider/plus. Shared ReaderToolbarGroup extracted from ReaderView; native zoom remains inside each curl page, scale1–4 synchronized with pinch/slider and1x returns curl. No source export or commit.
- Final full suite177tests/5skip/0fail (final-checks.log); strict touched/shared-toolbar lint0. Installed exact app via SimDeck; inspected live first pinch/plus/slider on CBZ and PDF curl/bookmark reopen +text reference. Evidence docs/qa/fixed-reader-ui/QA-2026-12-08.md.
- Final footer alignment inspected on exact reinstalled app; normal launch restored without demoNoAutoHide. Exact next action: Android remaining native/UI handoff; physical-device gesture/VoiceOver matrix when available. Android agent owns Android/E1; UI input waiting for user availability because another app is using E1. Claude Code review remains waiting.

## Checkpoint 2026-12-07 — multi-format local QA

- User approved two-platform implementation and libmobi evaluation/integration. All changes uncommitted; no commit/push/release/signing authorized. User explicitly refuses Anthropic source export; Claude Code review remains waiting.
- Latest full iOS suite: `build/qa/book-formats/qa-jpeg-orientation-suite.log` PASS175 tests,5 skipped,0 failures. Lint all QA-touched Swift files: `qa-final-lint.log`0 findings. Skips are absent external EPUB corpus.
- Fixed FB2 declared-cover selection and missing Kindle TOC labels; new real ReaderViewModel integration tests cover FB2/MOBI/PalmDOC/KF8 search, sentence ranges and restyle/landscape offsets. Existing PDF enlarged-raster and queued-close regressions green.
- PDF session500turn/zoom image-budget test PASS (`qa-500turn-session.log`); proves retained CGImage budget, not whole-process memory or UIKit transient allocations.
- Live iPhone: PDF curl/zoom/bookmark reopen, FB2 Unicode/styles, AZW3 renderer, vi dark shell, grid CBZ dark colour preservation, zoom/pan/pinch observed. iPad compatibility mode CBZ curl and zoom observed after SimDeck restart. Report+inspected screenshots: `docs/qa/book-formats/QA-2026-12-07.md`.
- Exact next action: remaining physical-device audio/VoiceOver/rotation and provider/annotations matrix when available. Dynamic Type live large→normal now preserves aspect via bounds-driven drawing + native pager containment; pixel regression tall→short→tall PASS. JPEG EXIF6 geometry/render PASS. Original content size large/light restored. Do not claim all AC pass or independent review complete. Android agent owns E1 and Android changes; E2 belongs to another session, do not touch.

2026-12-09: PDF/CBZ unused viewport now uses white page paper at fit/curl/zoom, keeping source aspect ratio. Native pixel checks and installed-device visual PASS; see root build/qa/real-books/QA-page-paper.md for scoped validation.

2026-12-09 EPUB last-page/audio crash: fixed incomplete final curl sheet. Boundary regression RED→GREEN; full180tests/5skip/0fail, no new lint findings (10pre-existing pager findings). Actual EPUB audio-playing13/13 forward/reverse PASS; exact signed build installed and launched on physical iPhone. Report docs/qa/epub-audio-crash/QA-2026-12-09.md. Next: user physical retest; external Claude review remains waiting. All user data preserved.
