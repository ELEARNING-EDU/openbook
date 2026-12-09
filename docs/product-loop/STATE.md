Source: docs/superpowers/specs/2026-12-07-mobile-book-formats-design.md
Platform: android + ios
Phase: 4-build
Round: 0
Gates:
- Spec/design/plan approved: 2026-12-07 “Đồng ý thiết kế và kế hoạch, em bắt đầu triển khai cho cả Android và iOS. Sử dụng skill product-loop để hoàn thành công việc cho tới khi không còn lỗi nhé.”
Acceptance criteria: docs/product-loop/acceptance.md
Next action: remaining physical-device audio/accessibility/provider coverage and LGPL store packaging verification when available. Focused zoom/fullscreen task complete: actual E1 PDF/CBZ visibility/long-drag/pinch/navigation/persistence QA PASS; PDF run39 and CBZ run37 PASS, mismatched run38 excluded. Android final163tests/33skip/0fail, lint no new findings, APK installed; iOS unchanged-source visibility/long-drag QA PASS. Claude Code review remains waiting; no source export.

No automatic commits. Existing master docs edits preserved. Android and iOS initially clean at 1c8698d/0ab7f29.
Kindle source evaluation/integration conditionally approved: “Duyệt đánh giá và tích hợp nếu đạt các kiểm tra”; continue native PDF/CBZ/FB2 independently.
Product-loop final user review must be Claude Code per skill, not builder self-review.

Recovery 2026-12-07: last confirmed iOS hardened suite 167 tests, 5 skipped, 0 failures; Android native-hardening lint/tests/build PASS. Subsequent styling + fixture-manifest tests need fresh verification. Native HUFF cancellation crash fixed by null-state checks; ASan sweep89 thresholds PASS. User explicitly declined Anthropic source transmission on 2026-12-07: “Không gửi; giữ bước review chờ”. Do not retry Claude Code or send source externally.

Recovery 2026-12-07 (latest): iOS EXIF6 orientation regression PASS; bounds-driven fixed-page drawing resolves Dynamic Type reverse resize in live installed app. Android EXIF6 RED reproduced; post-fix lint/unit/build PASS in android-cbz-exif-checks.log, native final gate still awaiting agent handoff. See local-qa-2026-12-07.md for acceptance evidence and remaining device/provider/licensing limits.

Final local checkpoint: Android android-cbz-exif-checks.log lint/unit/build PASS163tests33skip0fail; android-cbz-exif-green.log native EXIF6 geometry/render/clockwise pixels + full format harness +32page500turn10zoom PASS, cache36,987,752bytes. iOS175tests5skip0fail and strict lint0. Platform QA reports hold inspected screenshots and explicit remaining limits. No commit/push/release.

## UI correction 2026-12-08
User directly specified PDF/CBZ use text-reader chrome, hide unsupported actions, remove standalone Zoom button and use transparent floating minus-magnifier / slider / plus-magnifier with two-finger pinch. Authorized layout: existing text-reader toolbar tokens/back/bookmark/progress/page footer; no text search/TTS/font/theme actions. Native scale1–4 shared by pinch and overlay;1x restores curl. Android owner android_qa; iOS/root owner main. Next action: implement and verify installed apps with PDF/CBZ and text reference; independent Claude Code review still waiting/no source export.

Latest correction: user requires PDF/CBZ page surface full-screen like text; no reserved header/bottom even chrome hidden. iOS native hosting frame regression reproduced RED (two failed edge assertions); remove page padding and ignore safe area on page only. Android page fullwindow separate from safe-area overlay. Next action: GREEN checks/install/visual evidence; E1 visual availability still pending.

2026-12-09 user: “thanh scroll để zoom cũng ẩn hiện giống các buttons khác nhé”; “Em có thể test android trên E1”. Device availability gate cleared for E1. Verify/fix paired chrome visibility on both formats/platforms without changing page viewport.

Focused UI verification closure2026-12-09: Android E1 availability blocker cleared, all requested page/chrome/zoom/persistence cases passed. CBZ saved accessibility scenario PASS; final PDF saved scenario pending context-correct cold launch, inspected final ProgressLine shown/hidden states. Overall product-loop acceptance is still not declared complete because independent review/hardware/provider/distribution gates remain.

Final evidence reconciled2026-12-09: correct PDF title inspected with cold-launch run39 PASS, CBZ run37 PASS; fixture format guard added and wrong-format rejection checked. E1 original bookmarks/positions restored, no settings changes, E2 untouched, no running commands.
