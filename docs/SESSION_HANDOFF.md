## Android E1 chrome QA — 2026-12-09 (verified complete for this correction)

User cleared E1 availability. Preserved all dirty multi-format work; no export/commit/E2/settings/data reset.

- Reproduced idle PDF arrows remaining visible; both now share chromeVisible. Reused text reader's existing2dp ProgressLine as a fixed-page overlay, also conditional on chrome. Source viewport remains edge-to-edge with no new insets.
- Final serial gate GREEN42s: `./gradlew --max-workers=1 :app:lintDebug :app:testDebugUnitTest :app:assembleDebug :app:assembleDebugAndroidTest`; JVM163tests/33skip/0fail, lint131existing warnings/0errors/no new. Log `build/qa/book-formats/android-chrome-parity-dec9-final.log`. Final APK installed SimDeck; unchanged native suite not repeated.
- Actual PDF/CBZ hidden/reveal, drag-held6s/release6s, first pinch/+/-/slider1x passed. Full source bounds identical in hidden/visible screenshots (1344x2992, blue sourcey489…2502). Text reference and final progress visible/hidden captures inspected.
- PDF swipe2→1→2; CBZ Previous3→2green then settled1x swipe2→1red. Both bookmark toggles persisted force-stop/reopen; original PDF2/CBZ3 and hollow bookmarks restored. E1 final is PDF2; no setting changed.
- Saved scenario `docs/qa/book-formats/reader-chrome-visibility.scenario.json`: Zoom/Previous/Next each hidden6s→tap→visible. CBZ PASS run37(30.973s), correct PDF PASS run39(30.900s). Logs under build/qa/book-formats named cbz/pdf-visibility-scenario-dec9.json. Initial combined-query timing failure retained; run38 was duplicate CBZ and excluded from PDF proof.
- New durable wrapper `run_reader_chrome_scenario.py PDF|CBZ` verifies expected format title before any scenario input; mocked mismatch rejection PASS. Correct PDF run had a pre-input `[PDF]` title guard after cold launch. Do not rely on a hot debug openBookId intent to switch an existing reader.
- Report: `docs/qa/book-formats/QA-2026-12-09.md`; compact final evidence `reader-visibility-dec9.png`, full originals alongside it. Source contract and git diffcheck PASS. No commands running.
- Exact next action: parent integrates Android evidence with iOS/root report; no further Android edits/checks needed for this correction. Existing hardware audio/TalkBack/tablet limitations remain; Claude external review stays waiting by user instruction. No source upload or commit.

## Android full-screen viewport correction — 2026-12-08 (code/checks green, UI pending)

User correction: fixed PDF/CBZ must fill the same edge-to-edge window as text pages. Removed root safeDrawingPadding and explicit page64dp/42dp reserved bands; only separate floating chrome container applies safeDrawingPadding. Curl and zoom share fillMaxSize/clipped viewport; fit/aspect/source pixels/pinch/curl logic unchanged. EpubReaderApp fixed/text routes share the same parent.

- Source contract `python3 docs/qa/book-formats/check_fullscreen_reader.py` PASS; mutation verification rejects both reserved bands and root safe-area inset. This proves source layout constraints, not actual device rendering.
- Final serial gate GREEN41s: `./gradlew --max-workers=1 :app:lintDebug :app:testDebugUnitTest :app:assembleDebug :app:assembleDebugAndroidTest`; JVM163tests/33skip/0fail, lint131existing warnings/0errors/no new. Log `build/qa/book-formats/android-reader-fullscreen-final.log`.
- Final app/test APKs installed via SimDeck E1; no Activity launch, foreground input or settings change. Native prior unchanged logic GREEN at `android-reader-chrome-title-slider-native.log`; not rerun for this Compose-only viewport correction. No commands running.
- **Exact next action:** once parent/user confirms exclusive E1 window, launch installed OpenBook and capture text reference +PDF/CBZ AFTER with chrome visible/hidden; verify full-page viewport (no reserved bands), aspect/colors, pinch/slider/1x curl/page/bookmark. UI remains pending because another app competed for foreground.
- Detailed report `docs/qa/book-formats/QA-2026-12-08.md`. Preserve dirty work, do not touch externally owned E2, no source export/commit. Claude Code review remains waiting.

## Android shared reader chrome correction — 2026-12-08 (code/checks green, UI pending)

- User authorized common text-reader chrome for PDF/CBZ. FixedPageReaderScreen reuses existing icon components/ReaderTheme; unsupported actions and separate Zoom button removed. Transparent magnifier-/slider/magnifier+1–4x synchronize with pinch,1x returns curl; source pixels unchanged.
- Running title stays visible when buttons hide. Slider pressed/dragged interaction pauses4.5s auto-hide; release restarts it. First pinch remains on original CurlView event stream.
- Final serial gate GREEN24s: `./gradlew --max-workers=1 :app:lintDebug :app:testDebugUnitTest :app:assembleDebug :app:assembleDebugAndroidTest`; JVM163tests/33skip/0fail, lint131existing warnings/0errors/no new findings. Log `build/qa/book-formats/android-reader-chrome-title-slider-final.log`. Earlier failed title locale lint log retained; Locale.ROOT fixed it.
- Final APKs installed through SimDeck E1. Final native GREEN incl first pinch/4x clamp/fractional scale/same bitmap reuse/1x exit and500turn/10zoom/EXIF/parity harness; max retained36,987,752bytes. Log `build/qa/book-formats/android-reader-chrome-title-slider-native.log`, marker PASS/code-1. No command remains running.
- BEFORE evidence: docs/qa/book-formats/pdf-ui-before.png and cbz-ui-before.png, inspected actual E1. Full report `docs/qa/book-formats/QA-2026-12-08.md`.
- **Next action:** after parent/user confirms an exclusive E1 window, launch installed OpenBook and capture actual text reference +PDF/CBZ AFTER; verify initial/subsequent pinch, +/-/slider/1x curl, page/bookmark, auto-hide and prolonged slider hold. Another pronunciation app competed for foreground; UI input remains paused by parent. Do not claim visual PASS yet.
- Original app language System/system night no restored before this task; no device settings changed here. E2 remains externally owned/untouched. No source export, Claude review stays waiting, no commit/push. Preserve all dirty implementation.

## Final Android EXIF gate — 2026-12-07

CBZ JPEG EXIF6 native RED reproduced100x200; bounded orientation/display-size fix GREEN200x100 with clockwise pixel checks. Platform ExifInterface only, no dependency. Required serial lint/tests/buildPASS163tests33skip0fail (`android-cbz-exif-checks.log`); native parity+EXIF+32page500turn10zoomPASS max36,987,752retained bytes (`android-cbz-exif-green.log`). Original E1 System/night=no retained. Detailed source/evidence and remaining hardware limits: [QA report](qa/book-formats/QA-2026-12-07.md). No active commands; Android ownership returned to root. Claude Code review waiting; no source export/commit/push.


## Live Android device checkpoint

E1 original app language System and night=no restored and confirmed; rotation free/portrait restored earlier.32page500turn+10zoom native session stress PASS36,987,752 max retained bitmap bytes (<48MiB), retained cache empty after close and FD growth bound PASS. Full required serial lint/tests/build PASS163tests33skip. Locale/night Home matrix, vi fixed toolbar and real CBZ picker/grid2x/pan inspected; evidence in QA report. E2 externally owned; no catalog system images for dedicated tablet. No active test processes. Claude Code review waiting; no source export.

## Android QA follow-up 2026-12-07

Viewport clipping/header/zoom leak fixed and observed on E1; explicit FB2 cover regression RED/GREEN; previous/next semantics localized. Serial lint/tests/build PASS163 tests33skips; latest native harness PASS incl Kindle TOC. Detailed evidence and remaining gaps: [QA report](qa/book-formats/QA-2026-12-07.md). Next: pending matrix in QA report; do not repeat passed checks without new edits. Claude Code review waiting by user instruction.

## Checkpoint 2026-12-07 — multi-format WIP

- User approved PDF/CBZ fixed-page curl/zoom and FB2/MOBI/AZW3 through existing text engine; both platforms authorized. libmobi v0.12 conditional integration approved. Changes remain uncommitted.
- New format detection/import, resource limits, fixed-page state/rendering and bounded native Kindle bridge are present. Fixtures include authored cases and upstream HUFF/hybrid with attribution.
- Android native instrumentation `build/qa/book-formats/device-huff-formats.log`: PASS for PDF/CBZ/FB2/MOBI/AZW3, DRM, XXE, cancellation and import. iOS Kindle focused suite `huff-native-tests.log`: 3 tests, 0 failures.
- iOS queued-prefetch-after-close regression reproduced, then fixed with serial document worker + generation invalidation; full suite rerun PASS: 170 tests, 5 skipped, 0 failures (`resumed-suite-retry.log`). First full rerun was interrupted by app reinstall, not a passing check.
- Remaining: UI phone/tablet, curl/zoom/rotation/lifecycle/accessibility/memory checks and independent Claude Code review. On 2026-12-07 user explicitly declined sending source to Anthropic: keep review waiting, never retry external review or substitute builder self-review.
- Native LGPL distribution/relink packaging not independently verified. No store release, signing changes, commit or push authorized.
- Exact next action: continue local UI QA through SimDeck: zoom, rotation, lifecycle, accessibility, tablet, memory, text-format audio/search/annotations. PDF enlarged-output regression reproduced and fixed by explicit CGContext scaling; `pdf-scale-suite.log` PASS (170 tests, 5 skips), touched Swift lint PASS; simulator screenshot confirms fit. Android final lint/build PASS (162 JVM tests, 33 skips). Independent review remains waiting. Shared acceptance: root `docs/product-loop/acceptance.md`.


## Checkpoint 2026-11-11 (evening) — Claude, Android + iOS parity session

- Owner rule: Android and iOS are built together; shared notes on master: `docs/PARITY.md` (gaps, decisions,
  per-batch log), `docs/CHANGELOG.md` (one shared changelog), `docs/PLAN.md` (roadmap). Per-platform state stays here.
- Coding is delegated to the opencode agent in each worktree via Orca (`orca orchestration send --to dispatch:<id>`);
  both run `opencode-go/deepseek-v4.1-flash` (the free model hit its daily quota). Claude reviews, tests, does device QA.
- NOTHING IS COMMITTED in `android` or `ios` this session (owner has not asked). Do not stage `AGENTS.md`/`CLAUDE.md`
  or the toolkit deletions (`.ai-toolkit/`, `.agents/`, `.claude/`) — they are the owner's.
- Done this session (both platforms unless noted): wordmark icon; UI copy unified ("đánh dấu" = bookmark,
  "tô sáng" = highlight); reader guide + review prompt (iOS); stats sheet (Android); highlight palette/notes/Markdown
  export; open EPUB from other apps; selection menu Copy/Share/Search/Translate; margin 30→20; contents/search sheet
  styling; reader light/dark follows the phone until chosen; rotation + 2 columns when width > 560; paused read-aloud
  resumes from the visible page; demo launches skip the review prompt.
- Android specifics: versionCode/versionName NOT bumped yet (still `2026110700` / `20261107.00`); proposal to owner:
  `2026111100` / `2026.11.11`. E2 = `emulator-5554` now has the RELEASE-signed build installed (install release over it,
  a debug install needs an uninstall). Tests: `./gradlew :app:testDebugUnitTest` → 152 tests, 33 skipped, 0 failed.
- Next: owner decides commit + Android version bump; then PLAN.md batch "backup/restore".


Cập nhật 2026-11-10. Chỉ mô tả trạng thái hiện tại; checkpoint trước 2026-11-07 xem trong Git
(`git show edd6de4:docs/SESSION_HANDOFF.md`).

## Trạng thái hiện tại

- Repo/worktree: `/Users/cuong/Workspace/Projects/openbook/android`, branch `android`,
  HEAD `edd6de4` (docs + xoá skill cũ). Chuỗi commit gần: `edd6de4` → `ba6a431` → `1bdce0a`.
- Working tree: chỉ `AGENTS.md` bị sửa (không phải việc của phiên này — để nguyên, không
  commit). Không có thay đổi code nào chưa commit. Chưa push gì.
- Bản build: `versionCode 2026110700`, `versionName 20261107.00`.
  - APK release: `app/build/outputs/apk/release/app-release.apk`, 1.788.427 bytes, sha256
    `802d64cf…846f17`, ký `CN=OpenBook` (cert SHA-1 `6B:59:9A:7A:…:C8:9C:F4`).
  - AAB: `app/build/outputs/bundle/release/app-release.aab`, 4.362.665 bytes, sha256
    `059c9869…10998c`, `bundletool validate` OK. **Đây là file để upload Play.**
- Kiểm chứng trên bản này: 137 test (104 pass, 33 skip do thiếu corpus, 0 fail), lint 113
  warning / 0 error, `assembleRelease` + `bundleRelease` xanh. E1 và E2 đều chạy bản cài từ
  AAB (`splits=[base, config.arm64_v8a, config.en]`), đã smoke: mở sách, lật trang, đọc to
  (highlight + đĩa + player), nghe nền khi Back, settings sheet + popover, không FATAL.
- Review Play: bộ đếm `launches` chạy 1→10 và đặt `asked=true` trên E2; thẻ review của Play
  hiện thật ở lần mở thứ 10 (`review-sheet.png` trong thư mục temp của phiên).

## Đang chờ

**Play Console từ chối AAB vì sai upload key.** Play chờ cert SHA-1
`B3:A7:F5:1F:0E:2F:FA:1B:15:0A:24:75:64:25:C3:DB:00:88:46:5F`; AAB hiện tại ký bằng
`6B:59:9A:7A:…:C8:9C:F4`. Hai keystore trong máy (`openbook-release`, `gplay_elearning` 2016
`CN=E LEARNING`) đều không khớp. Chủ dự án đã gửi **Request upload key reset** ngày
2026-11-07 kèm `keystore/upload_certificate.pem`; chờ Google duyệt (1–2 ngày làm việc).

- Duyệt xong: upload lại đúng file AAB trên, **không build lại**, không đổi keystore.
- Cặp fingerprint `B7:99:61:DA:…` / `6C:01:30:82:…` chủ dự án dán vào chưa xác định được là
  app-signing key của Google hay upload cert khác; không có key nào trên máy tạo ra nó.
- Rủi ro nếu app chưa bật Play App Signing: không có upload key để reset, app đã phát hành sẽ
  không update được nữa — cần xác nhận trạng thái App integrity trước khi làm gì thêm.

## Việc tiếp theo

1. Có email duyệt reset → upload `app/build/outputs/bundle/release/app-release.aab` lên track
   nội bộ, kiểm tra Play nhận đúng cert `6B:59…`.
2. Không có việc code nào bắt buộc. Việc còn treo: **T-119** (P1, `TextCleanup` bỏ qua budget
   ZIP), **T-120** (P1, xoá từ lặp hợp lệ), **T-121** (P2, sửa cả `<style>/<pre>/<code>`), và
   **T-111** (khôi phục corpus để 33 skip thành pass). Chi tiết ở [`TASKS.md`](TASKS.md).
3. Kế hoạch tính năng (slide/scroll mode, TXT/PDF/CBZ, MOBI) ở [`../TODO.md`](../TODO.md).

## Môi trường

- Build: `./gradlew :app:testDebugUnitTest :app:lintDebug :app:assembleDebug` (JDK 17 mặc định
  của máy; Gradle 9.8.0, AGP 9.4.1, Kotlin 2.4.20). Release: `:app:assembleRelease` và
  `:app:bundleRelease`.
- Thiết bị: **E1 = `emulator-5556`**, **E2 = `emulator-5554`** (cả hai Android 16 / API 36,
  1344×2992 @480). Tên AVD lấy bằng `adb -s <serial> emu avd name`; đừng đoán theo số serial.
  E1 đã đặt `animator_duration_scale=1` để đĩa quay khi chụp màn hình.
- Cài bản từ AAB (AAB không `adb install` được):

  ```bash
  bundletool build-apks --bundle=app/build/outputs/bundle/release/app-release.aab \
    --output=/tmp/openbook.apks \
    --ks="keystore/openbook-release (12345678!@#).jks" --ks-pass=pass:'12345678!@#' \
    --ks-key-alias=openbook --key-pass=pass:'12345678!@#'
  bundletool install-apks --apks=/tmp/openbook.apks --device-id=emulator-5556
  ```

  APK ký cùng keystore thì `adb install -r` giữ dữ liệu; đổi chữ ký (debug → release) phải
  `adb uninstall` trước.
- Bộ đếm review (chỉ đọc được với bản debug, `run-as`):
  `adb shell run-as com.elearning.openbook cat shared_prefs/reviewPrompt.xml`.
- Điều khiển máy: lấy toạ độ từ `uiautomator dump` (bounds), không dùng toạ độ nhớ sẵn; mỗi
  lần một thao tác `input`, đọc logcat ngay sau đó. Hai emulator dùng chung với phiên khác nên
  có thể bị `force-stop`/giật tap giữa test.
- Nếu cần xem lại thẻ review: xoá `shared_prefs/reviewPrompt.xml` trên bản debug rồi mở app
  10 lần (Play vẫn có thể tự giới hạn tần suất hiển thị).

## Cảnh báo còn đúng

- `LaunchedEffect` sống lâu hơn composition: mọi quyết định bên trong phải đọc state sống
  (`speech.state`, `chrome.visible`), không đọc giá trị chụp lúc compose — đã một lần làm
  toolbar tự ẩn khi đang đọc.
- `adb exec-out screencap` làm nghẽn pipeline hiển thị và không bắt được frame animation;
  dùng `adb shell 'timeout 15 screencap -p /sdcard/x.png'` rồi `adb pull`.
- Không có `INTERNET` permission; Store là thông báo offline có chủ đích.

## 2026-12-09 — fixed-page paper background
User explicitly chose aspect-fit with unused space matching page paper. Replaced gray letterbox with white paper for fit/curl/zoom; no crop or image stretching. Native pixel checks added. Android lint/unit/build and iOS focused layout tests running; strict Swift lint passed. Next: inspect page-paper logs, install exact builds, inspect PDF/CBZ screenshots on SimDeck E1/iPhone17Pro. Claude external review remains pending; no source export.

Verified completion: Android gates PASS163tests/33skip/0fail, native pixel checks+500turn PASS; iOS3focused layout tests PASS and strict lint0. Exact builds installed and real PDF/CBZ fit+zoom screenshots inspected on both SimDeck devices. Evidence/commands: root build/qa/real-books/QA-page-paper.md. Next: user visual acceptance; external Claude review remains waiting.
