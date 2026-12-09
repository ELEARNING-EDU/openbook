# Mobile Book Formats Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Không tự spawn agents; chỉ dùng khi được phép. Không commit khi chưa được người dùng cho phép.

**Goal:** Thêm PDF, CBZ, FB2 và MOBI/AZW3 cho Android/iOS, giữ EPUB và trải nghiệm curl hiện tại.

**Architecture:** Hai đường nội dung: reflowable chuẩn hoá về RawBook, fixed-page render từng trang
vào curl. Library, metadata, stats và chrome vẫn dùng hệ thống hiện có; capabilities chọn công cụ.

**Tech Stack:** Kotlin/Compose/Hilt, SwiftUI/UIKit/CoreText; PdfRenderer/PDFKit; XML và ZIP native.
Kindle decoder chưa chọn, chưa có dependency nào được duyệt thêm.

**Spec:** [2026-12-07-mobile-book-formats-design.md](../specs/2026-12-07-mobile-book-formats-design.md)

Trạng thái: kế hoạch đề xuất; user yêu cầu viết cả thiết kế và kế hoạch, chưa yêu cầu thực thi.
Android baseline HEAD `1c8698d`, iOS `0ab7f29`; re-check khi bắt đầu, không reset về HEAD này.

## Global Constraints

- Scope: EPUB, PDF, MOBI, AZW3, CBZ, FB2; Android và iOS; không thêm CBR/KFX/AZW4/TXT/MD/HTML.
- Offline, không quyền network/converter server; không tăng platform floor hoặc thêm dependency chưa duyệt.
- PDF/CBZ giữ trang gốc, một trang nguồn mỗi lần xem; không text TTS/search/highlight/OCR.
- EPUB/FB2/Kindle reflowable giữ text features; MOBI/AZW3 DRM/fixed-layout bị từ chối rõ ràng.
- Input <=256 MiB; expanded text/entry <=64 MiB; expanded total <=256 MiB; ZIP entries/pages <=10.000.
- Ảnh nguồn <=100 MP; bitmap <=8 MP, mỗi cạnh <=4096 px; cache toàn session <=48 MiB, prefetch ±1.
- Zoom 1×–4×, double-tap 1×/2×, zoom >1× tắt curl; đổi trang/xoay reset zoom.
- CBZ JPEG/PNG/WebP tĩnh cần parity decode; không im lặng bỏ trang nếu ảnh hỏng/codec chưa hỗ trợ.
- Mở fixed-page pause speech hiện tại; về sách chữ không tự phát.
- Giữ ID và data EPUB; Android unique-name, iOS atomic replace cùng tên như hiện có.
- SimDeck cho lifecycle/input emulator/simulator; không tự boot qua Xcode/adb/emulator/simctl.
- Không commit/push/release tự động. Mỗi task dừng ở diff review và checkpoint; commit chỉ khi được yêu cầu.

## Review Focus

1. File đổi đuôi hoặc ZIP nhìn như CBZ nhưng thật là EPUB: probe chọn đúng decoder, không mất dữ liệu — Task 1/2.
2. Import đè tên đang đọc hoặc huỷ giữa chừng: file/state cũ còn nguyên, không ảnh stale — Task 2/7.
3. ZIP bomb, XML entities, ảnh cực lớn, native allocation: từ chối trước cấp phát và đóng handles — Task 3/4/5/6.
4. Page/zoom render cũ hoàn thành sau khi đổi sách/xoay: không vẽ nhầm hoặc recycle ảnh đang curl — Task 7.
5. Unicode, hybrid Kindle và nested FB2: không nhân đôi/mất chương hoặc lệch offset search/TTS — Task 5/6/8.

## Cách dùng kế hoạch và ranh giới file

Tất cả đường dẫn dưới đây từ workspace gốc, trừ alias:

- `A = android/app/src/main/java/com/elearning/openbook/`.
- `AT = android/app/src/test/java/com/elearning/openbook/`.
- `AI = android/app/src/androidTest/java/com/elearning/openbook/` (thêm target/dependency cần duyệt nếu thiếu).
- `I = ios/EpubReader/`; `IT = ios/EpubReaderTests/`.
- Tên file mới ở dưới là proposal. Không sửa worktree web.

Lệnh unit chuẩn dùng cho mỗi task (thay class theo tên task):

```sh
# cwd android
./gradlew :app:testDebugUnitTest --tests 'com.elearning.openbook.formats.BookProbeTest'
# cwd ios: UDID lấy từ SimDeck, không tạo/boot thủ công
xcodebuild test -project EpubReader.xcodeproj -scheme EpubReader -configuration Debug \
  -destination 'platform=iOS Simulator,id=<SIMDECK_DEVICE_UDID>' -derivedDataPath build/dd \
  -only-testing:EpubReaderTests/BookProbeTests
```

Mọi tên test mới phải được đăng ký vào test target thực tế (iOS project.pbxproj nếu cần).
Android parser thuần Kotlin có JVM test; PdfRenderer/Bitmap cần device harness, không giả báo
JVM test đã kiểm chứng renderer. Có thể thêm Android instrumentation infrastructure sau khi
kiểm tra dependencies hiện có, cần duyệt mọi dependency mới.

## Task 0 — Baseline, fixtures và điểm dừng Kindle

**Files:** tạo `android/app/src/test/resources/book-formats/manifest.json`, fixture nhỏ cùng thư mục;
`ios/EpubReaderTests/Fixtures/book-formats/manifest.json`, fixture tương ứng;
`docs/superpowers/specs/2026-12-07-kindle-decoder-evaluation.md` (master, báo cáo chưa có sẵn).
Cập nhật state/tasks/handoff trong `android/docs/`, `ios/docs/` theo kết quả thực.

**Interfaces:** fixture manifest có id, format, expectedKind, expectedPageCount/chapterCount khi biết,
sha256, source, license, expectedError. Hai nền tảng dùng fixture bytes/checksum giống nhau;
copy có chủ đích vào mỗi worktree, không tạo symlink qua repo khác. Không publish fixture có bản quyền.

- [ ] Ghi Git status/HEAD từng worktree; đọc instructions tại đó và `.claude/skills/verify/SKILL.md` nếu có.
- [ ] Chạy baseline Android `./gradlew :app:lintDebug :app:testDebugUnitTest :app:assembleDebug`;
  iOS full `xcodebuild test` với destination SimDeck. Ghi failures/skips đã tồn tại, không sửa lan scope.
- [ ] Tạo fixture synthetic: EPUB regression, PDF mixed size/rotation/scan/password/corrupt,
  CBZ natural order/nested/duplicate/bomb/ảnh hỏng, FB2 Vietnamese/emoji/NFD/Windows-1251/DTD.
  Dữ liệu compressed bomb chỉ nhỏ trên disk, không tạo payload hàng GB để test.
- [ ] Tạo manifest tests `AT/formats/FixtureManifestTest.kt`, `IT/FormatFixtureManifestTests.swift`:
  assert missing fixture => fail, checksum mismatch => fail; không dùng skip cho fixture mới.
- [ ] Lập đánh giá Kindle: ứng viên/version/hash/nguồn/license, cách build Android arm64-v8a và
  emulator ABI đang dùng; iOS arm64 device và simulator ABI đang dùng; đóng gói/attribution,
  API lỗi/limits/cancel, fixture PalmDOC/HUFF-CDIC/KF8/hybrid/DRM/fixed-layout. Không nhúng vào app.
- [ ] Trình phương án dependency cụ thể cho người dùng duyệt. Task 6 blocked đến khi được duyệt;
  Task 1–5/7 có thể tiếp tục. Không coi dependency chấp thuận chỉ vì chọn hướng 1.

**Done:** baseline factual; fixture gate tồn tại; quyết định Kindle có trạng thái rõ.

## Task 1 — Format probe và capabilities

**Create:** `A/formats/BookFormat.kt`, `BookProbe.kt`, `BookImportError.kt`;
`I/Formats/BookFormat.swift`, `BookProbe.swift`, `BookImportError.swift`.
**Tests:** `AT/formats/BookProbeTest.kt`, `IT/BookProbeTests.swift`.

**Interfaces:** Kotlin `BookProbe.inspect(file: File): BookDescriptor`; Swift
`BookProbe.inspect(url: URL) throws -> BookDescriptor`.
Descriptor: format enum, kind enum (`reflowable`, `fixed`), title, author, language nullable,
capabilities, pageCount nullable. Failures: unsupported, corrupt, protected, tooLarge,
unsupportedLayout, unsupportedCodec, io. Kotlin error exception/Swift Error mang cùng codes.
Capability property names: reflow, speech, search, textSelection, textHighlights, pageBookmarks, zoom.

- [ ] Viết tests: renamed EPUB .cbz => EPUB; PDF .epub => PDF; ZIP có container EPUB ưu tiên EPUB;
  random ZIP => unsupported; truncated MOBI => corrupt; unsupported layout => unsupportedLayout.
- [ ] Viết capability tests: PDF/CBZ `speech=false`, `zoom=true`; FB2 `reflow=true`, `zoom=false`.
- [ ] Chạy từng class test, xác nhận fail vì thiếu triển khai; thêm probe signature/structural
  validation và descriptor. Probe Kindle phần sâu uỷ quyền decoder Task 6, trước đó unsupported rõ.
- [ ] Chạy lại classes => pass. Có Task 6 chưa xong thì test Kindle dùng fake decoder probe,
  không chứng nhận hỗ trợ file Kindle thật. Review diff và cập nhật checkpoint.

## Task 2 — Import/reload đa định dạng, không đổi ID EPUB

**Modify:** `A/model/Models.kt`, `library/LibraryStore.kt`, `library/LibraryFiles.kt`,
`ui/PendingImport.kt`, `ui/AppViewModel.kt`; `I/Domain/Models.swift`, `Library/LibraryStore.swift`,
`Library/BookCoverStore.swift` và Android cover code hiện nằm trong LibraryStore.
**Tests:** `AT/library/MultiFormatImportTest.kt`, `IT/MultiFormatImportTests.swift`;
mở rộng LibraryTests hiện có thay vì lặp lại toàn bộ suite.

**Interfaces:** thêm `format: BookFormat` và computed capabilities vào BookItem (EPUB default cho
constructor cũ). Store dùng `BookProbe.inspect` trước khi publish. Input stream copy staging giữ
trần 256 MiB. Android `import(Uri): ImportedBook` và Swift `importBook(from:)` giữ entry point cũ.

- [ ] Viết tests: tất cả format confirmed được list lại sau restart; EPUB ID/prefs không đổi;
  tên khác chỉ vì đuôi nội dung không bị append `.epub`; same-name failed import giữ byte/metadata.
- [ ] Viết tests cancel/disk write failure cleanup staging; Android collision unique name;
  iOS replacement invalidates cover, giữ metadata; input vượt 256 MiB => tooLarge trước publish.
- [ ] Chạy fail; thêm staging + probe + canonical extension, reload tất cả đuôi hỗ trợ;
  validation theo adapter đã hoàn thành. Chưa expose Kindle production trước Task 6.
- [ ] Bọc lỗi riêng vào UI vi/en bằng `A/ui/EpubProblemText.kt` hoặc thêm
  `A/ui/BookImportProblemText.kt`; `I/App/L10n.swift` dùng keys ở hai resources Localizable.strings.
  Lỗi EPUB cũ vẫn giữ semantics, không thay hàng loạt enum nếu chưa cần.
- [ ] Chạy tests import/library => pass, diff/checkpoint. Không sửa file nguồn ngoài sandbox app.

## Task 3 — PDF provider native

**Create:** `A/formats/FixedPageDocument.kt`, `PdfPageDocument.kt`;
`I/Formats/FixedPageDocument.swift`, `PdfPageDocument.swift`.
**Test:** `AI/formats/PdfPageDocumentTest.kt` hoặc harness instrumentation đã duyệt;
`IT/PdfPageDocumentTests.swift`.

**Interfaces:** Kotlin `FixedPageDocument : Closeable { val pageCount: Int;
fun pageSize(index: Int): PageSize; fun render(index: Int, widthPx: Int, heightPx: Int): Bitmap }`.
Swift protocol `FixedPageDocument: AnyObject { var pageCount: Int { get };
func pageSize(index: Int) throws -> CGSize;
func render(index: Int, widthPx: Int, heightPx: Int) throws -> CGImage; func close() }`.
`PageSize` width/height là kích thước trang logic sau rotation; render chỉ được gọi trên worker
session tuần tự. Mọi index ngoài bounds => lỗi, không ảnh trang khác.

- [ ] Tests PDF 1 trang, mixed size, rotation/crop, password/corrupt/0 trang;
  assert pageCount/ratio, góc màu chuẩn (so với fixture), out-of-range fails, close idempotent,
  render sau close fails. Bitmap <=8 MP và mỗi cạnh <=4096.
- [ ] Chạy fail; implement PdfRenderer Android, PDFKit iOS; không API Android mới hơn minSdk
  nếu không guard; close page/file handles trên cả success/error, load off-main.
- [ ] Chạy trên device SimDeck + iOS tests => pass; ảnh render fixture lưu build/qa chỉ làm evidence,
  fixtures nguồn vẫn nằm trong repo. Ghi platform/runtime thực, checkpoint.

## Task 4 — CBZ provider lười và thứ tự trang

**Create:** `A/formats/CbzPageDocument.kt`, `ArchivePageIndex.kt`, `NaturalPageOrder.kt`;
`I/Formats/CbzPageDocument.swift`, `ArchivePageIndex.swift`, `NaturalPageOrder.swift`,
`BoundedZipReader.swift` (reader file-backed, không sửa toàn bộ ZipArchive EPUB).
**Tests:** `AT/formats/CbzIndexTest.kt`, `IT/CbzPageDocumentTests.swift`;
Android decode ảnh kiểm bằng instrumentation `AI/formats/CbzPageDocumentTest.kt`.

**Interfaces:** implement FixedPageDocument Task 3.
`ArchivePageIndex.open(file: File): ArchivePageIndex` / Swift `open(url: URL) throws -> ArchivePageIndex`;
index có ordered page entries và bounded extraction, không toàn bộ uncompressed blobs.
Natural order theo spec, giữ paths đầy đủ. JPEG/PNG/WebP static codec support probe trước publish.

- [ ] Tests expected order `01.png, 2.png, 10.png`; nested `a/1.png` và `b/1.png` đều còn;
  casefold/numeric tie-break ổn định cùng thứ tự hai nền tảng, không locale-dependent.
- [ ] Tests ignore `__MACOSX`/dotfiles, reject empty/encrypted/traversal/duplicate normalized paths,
  compressed bomb, >10.000 entries/pages, >64 MiB entry, >256 MiB expanded total.
- [ ] Tests image >100 MP rejected trước full decode; corrupt image => lỗi, không skip trang;
  WebP unsupported => unsupportedCodec thay vì sách mất trang; handle đóng khi extraction lỗi.
- [ ] Chạy fail; implement indexed bounded extraction, metadata pass rồi stream byte limit;
  sampled decode. Không gọi Android ZipExtract.readAll hoặc iOS ZipArchive giữ toàn Data cho CBZ.
- [ ] Chạy index/unit và image/device tests => pass, review allocations/checkpoint.

## Task 5 — FB2 vào engine chữ

**Create:** `A/formats/BookLoader.kt`, `Fb2Reader.kt`;
`I/Formats/BookLoader.swift`, `Fb2Reader.swift`.
**Modify:** `I/Reader/ReaderViewModel.swift`, `A/ui/ReaderScreen.kt` tại chỗ gọi EpubArchive;
không restructure cả ReaderScreen.
**Tests:** `AT/formats/Fb2ReaderTest.kt`, `IT/Fb2ReaderTests.swift`.

**Interfaces:** Kotlin `BookLoader.loadReflowable(file: File, format: BookFormat): RawBook`;
Swift `BookLoader.loadReflowable(url: URL, format: BookFormat) throws -> RawBook`.
`Fb2Reader.read(file: File): RawBook` / Swift `read(url: URL) throws -> RawBook`.
EPUB branch uỷ quyền reader cũ. Android RawBook toc chapterIndex; iOS giữ href/title để
ReaderViewModel build TOC như hiện tại. Không đổi offset theo code points khi engine dùng UTF-16.

- [ ] Tests metadata/language/cover, nested section flatten/document order, notes cuối sách,
  title/p/emphasis/strong/poem, Base64 inline images và XML escaped text.
- [ ] Tests UTF-8/UTF-16/Windows-1251, tiếng Việt NFD/emoji search offset, DTD/XXE bị từ chối,
  >64 MiB decoded text/binary và >256 MiB aggregate rejected; no-body => corrupt.
- [ ] Chạy fail; implement native XML parser, encoding decode, HTML escape/safe tags và resource
  mapping; bỏ external refs, không fetch URL. Không đổi reader styling.
- [ ] Chạy parser tests => pass; qua reader kiểm restyle/rotation/search/selection/TTS/note export
  trên fixture FB2, giữ cùng chapter/offset sau reopen. Checkpoint cả hai worktree.

## Task 6 — MOBI/AZW3 adapter sau dependency gate

**Create:** `A/formats/KindleReader.kt`, `I/Formats/KindleReader.swift`;
bridge native/build files **chỉ xác định sau báo cáo Task 0 được duyệt**.
**Tests:** `AT/formats/KindleReaderTest.kt`, `IT/KindleReaderTests.swift` + native fixture harness
phù hợp cách tích hợp được duyệt. Thêm license/notice vào đúng worktree sở hữu binary.

**Interfaces:** `KindleReader.read(file: File): RawBook` / Swift `read(url: URL) throws -> RawBook`;
`probe` trả descriptor/format MOBI hoặc AZW3 theo KF8. BookLoader branch dùng adapter này.
Bridge phải có owner handle, error code, output bounds và release hook; không truyền raw pointers
ra UI. Nếu thư viện không đảm bảo limits/cancel theo spec thì không được mark task done.

- [ ] Xác nhận user duyệt **tên/version/nguồn/license/cách đóng gói** cụ thể; nếu chưa, ghi blocked
  ở Task 6, tiếp tục fixed/FB2. Không tự cài libmobi hoặc thư viện khác vì có trong nguồn tham khảo.
- [ ] Tests PalmDOC và HUFF-CDIC, KF8, hybrid chọn KF8 chỉ một nội dung; Unicode/images/TOC,
  DRM => protected, fixed layout => unsupportedLayout, truncated/bad lengths => corrupt.
- [ ] Tests allocation-bound headers/decoded resources, decoder errors release toàn bộ handles;
  cancellation giữa resource/chapter kết thúc mà không publish import nửa chừng.
- [ ] Chạy fail; implement bridge và map nội dung sang RawBook, nội bộ hoá refs/assets;
  không shell converter/Python runtime trên mobile, không thực thi nội dung sách.
- [ ] Chạy build/native tests trên device/simulator ABIs đã chọn; end-to-end search/TTS/highlight
  như FB2. Ghi kích thước app trước/sau, native notices/build recipe/checkpoint.

## Task 7 — Fixed-page curl, zoom, progress và bookmarks

**Create:** `A/reader/FixedPageSession.kt`, `FixedPageStore.kt`, `FixedPageView.kt`,
`A/ui/FixedPageReaderScreen.kt`; `I/Reader/FixedPageSession.swift`, `FixedPageStore.swift`,
`FixedPageReaderView.swift`, `FixedPageViewController.swift`, `FixedPageCurlPager.swift`.
**Modify:** Android `reader/CurlView.kt` chỉ nếu cần gate turn-ready, `ui/EpubReaderApp.kt`,
`ui/HomeScreen.kt`, `ui/LibraryScreen.kt`, `library/HomeSections.kt`;
iOS `App/MainView.swift`, `Library/LibraryView.swift`, `Home/HomeFeed.swift`, `Home/HomeView.swift`.
**Tests:** `AT/reader/FixedPageSessionTest.kt`, `FixedPageStoreTest.kt`;
`IT/FixedPageSessionTests.swift`, `FixedPageStoreTests.swift`.

**Interfaces:** store `position(bookId)`, `save(bookId,pageIndex,pageCount)`,
`toggleBookmark(bookId,pageIndex)`, `remove(bookId)`; persist namespace fixed_page_state/schema=1.
Session `requestPage(index,widthPx,heightPx)`, `setViewport(...)`, `close()`;
published/current snapshot gồm bookId, generation, pageIndex, bitmap/image hoặc loading/error.
Cache key: bookId + contentRevision + pageIndex + pixel dimensions. Rev đổi khi replace file;
generation đổi khi request viewport/book/close, stale completion bị bỏ trước publish.

- [ ] Fake document tests delayed render A rồi switch B => A không publish; viewport đổi cũng vậy;
  target chưa ready không commit pageIndex/curl; lỗi Retry không nhảy trang.
- [ ] Tests byte-cost cache <=48 MiB bao gồm active/prefetch/zoom, LRU eviction không recycle ảnh
  đang view/curl dùng; prefetch chỉ ±1; memory warning bỏ prefetch, close releases đúng một lần.
- [ ] Store tests 0-based clamp, fraction `(page+1)/count`, chưa mở =>0, restart bookmark,
  delete đúng ID, EPUB prefs giữ nguyên, replace 100 trang bằng 2 trang clamp về index 1.
- [ ] Chạy fail; implement worker session/cache và store; Android adapt CurlView.PageSource;
  iOS fixed wrapper không đổi text PageContent schema. Zoom overlay làm chủ pan khi >1×,
  reset trên page/rotation; render lại theo scale với pixel cap.
- [ ] Dùng capabilities route fixed view, shell chrome metrics cũ, shared stats idle policy;
  facade progress/Home chọn store theo format; không spawn TTS; pause speech đang phát khi mở fixed.
- [ ] Chạy unit tests => pass. QA SimDeck: first/last/one page, seek, cancelled curl,
  double-tap/pinch/pan/rotate, background/foreground, zoom rồi back, incoming open khi loading.
  Ghi screenshots/video và memory khi lật 500 trang, không suy ra memory từ cache test đơn thuần.

## Task 8 — Entry points, parity và regression gate

**Modify:** `android/app/src/main/AndroidManifest.xml`, `A/MainActivity.kt`, `A/ui/MainScreen.kt`,
`A/ui/PendingImport.kt`, `android/app/src/main/res/values/strings.xml`,
`android/app/src/main/res/values-vi/strings.xml` (xác minh resource locale hiện tại trước sửa);
`ios/Info.plist`, `I/App/EpubReaderApp.swift`, `I/Library/LibraryView.swift`,
`I/Resources/en.lproj/Localizable.strings`, `I/Resources/vi.lproj/Localizable.strings`.
**Tests:** `AT/ui/MultiFormatOpenTest.kt`, `IT/MultiFormatOpenTests.swift`, LocalizationTests mở rộng;
UI/device harness khi cần, không thêm test dependency chưa duyệt.

**Interfaces:** mọi entry point gọi cùng transaction Task 2; MIME/UTType là filter, BookProbe
mới quyết định nội dung. Generic octet-stream phải kiểm file, không bắt mọi share text/URL.

- [ ] Test picker/open-external từng định dạng, process recreation/pending import chỉ xử lý một lần,
  unsafe URL/unsupported suffix/format mismatch báo lỗi đúng và không thêm sách rác.
- [ ] Bổ sung MIME và UTType cho format thực sự đã qua gate; localisation vi/en cho error/loading/
  page/zoom/bookmark. Không đăng ký MOBI/AZW3 như hỗ trợ nếu Task 6 còn blocked.
- [ ] Chạy Android `./gradlew :app:lintDebug :app:testDebugUnitTest :app:assembleDebug`.
  Chạy iOS full `xcodebuild test` và simulator build; ghi tổng pass/fail/skipped, không đổi baseline lint.
- [ ] Device QA matrix: 6 formats × Android/iOS; phone/tablet; portrait/landscape; vi/en;
  sáng/tối. EPUB/FB2/Kindle kiểm TTS và Unicode highlight/export, background/lock-screen;
  fixed kiểm curl/zoom/bookmarks. DRM/malformed file không làm mất thư viện cũ.
- [ ] Check TalkBack/VoiceOver: page counter, bookmark state, zoom controls, lỗi/retry;
  các tool text bị ẩn ở PDF/CBZ không nằm trong accessibility tree.
- [ ] Cập nhật README platform, state/tasks/handoff và `docs/PLAN.md` master theo **bằng chứng**,
  xoá lời khuyên cũ “MOBI chỉ báo chuyển EPUB” chỉ khi Task 6 đạt. Report dependency/licenses,
  limitations và QA còn thiếu. Không gộp CBR/TXT vào hoàn thành vì chúng ngoài scope.

## Thứ tự và điều kiện kết thúc

0 → 1 → 2; sau đó 3 → 4 → 7 cho fixed-page, 5 cho FB2, 6 cho Kindle sau gate; 8 tích hợp cuối.
Cùng hành vi và fixture cho hai nền tảng; có thể làm Android rồi iOS trong từng task để không
bỏ mất parity. Không tự chạy nhiều agents; hai worktree sở hữu code riêng, master sở hữu spec/plan.

Mỗi milestone có unit/device evidence riêng; không chờ Kindle để kiểm PDF/CBZ/FB2.
**Chỉ gọi toàn bộ tính năng hoàn tất khi cả năm định dạng mới đạt trên cả hai nền tảng**,
EPUB regression xanh và mọi phần chưa QA được ghi rõ. Nếu Kindle chưa qua gate, báo tính năng
chỉ hoàn thành một phần; không tự hạ phạm vi MOBI xuống đọc header/PalmDOC đơn giản.

## Kiểm tra tài liệu và bàn giao hiện tại

Kế hoạch mới là tài liệu, không phải log đã chạy tests. Tên tests và APIs mới ở trên là đích
triển khai. Phiên này chỉ kiểm diff/links; không build app, không cài dependency, không đổi app code.
Bước tiếp theo: người dùng duyệt spec/plan, sau đó thực thi Task 0 theo worktree instructions.
