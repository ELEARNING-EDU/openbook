# Mobile formats — acceptance (from approved design)

- AC-01 Android/iOS import EPUB/PDF/MOBI/AZW3/CBZ/FB2 through picker and external-open, offline.
- AC-02 EPUB behavior/data/IDs survive; FB2 and reflowable Kindle support curl, styling, TOC, search, highlights/notes/export and sentence TTS.
- AC-03 PDF/CBZ preserve source appearance, curl, fit full page, zoom 1–4x and pan; no text-only tools; one source page per view. UI correction2026-12-08: reuse text-reader chrome, transparent floating minus-magnifier/slider/plus-magnifier (no separate Zoom button), pinch/slider synchronized and1x restores curl. Zoom row and supported buttons must idle-hide/tap-reveal together and remain visible while dragging the slider. Page viewport must span the entire screen behind all chrome, with no reserved header/footer/safe-area bands.
- AC-04 Progress/page bookmarks persist and feed Home/Library; delete/replace clears stale data and clamps valid positions; existing text preferences untouched.
- AC-05 Metadata/cover/fallback work for each format; failed/cancelled import preserves existing file and metadata.
- AC-06 Protected, corrupt, unsupported-layout/codec and oversized input fail clearly in vi/en; ZIP/XML/image resource limits checked before allocation; no external entity/network fetch.
- AC-07 Cache <=48 MiB including active/prefetch/zoom, render <=8 MP/4096 per edge, source images <=100 MP; stale renders/closed handles never publish; prefetch <=±1.
- AC-08 Kindle decoder/version/license/build/limits explicitly approved before adding; PalmDOC/HUFF-CDIC/KF8/hybrid parity on both platforms.
- AC-09 Durable checked fixtures; Android lint/tests/build and iOS tests/build pass, skips accurately reported.
- AC-10 Real app QA phone/tablet, vi/en, light/dark, rotation, lifecycle, accessibility, curl/zoom/audio; independent Claude Code user-review round has all AC pass, 0 blocker/major, all minor fixed or accepted.

Status: implementation has local verification evidence; see [local QA matrix](local-qa-2026-12-07.md). Full acceptance and independent review are not claimed complete.
