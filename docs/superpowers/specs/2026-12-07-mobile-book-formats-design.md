# Thiết kế: đa định dạng sách cho Android và iOS

Ngày: 2026-12-07. Trạng thái: **bản thiết kế đề xuất, chờ duyệt trước khi viết code**.
Phạm vi người dùng đã chốt: cả Android/iOS hỗ trợ EPUB, PDF, MOBI, AZW3, CBZ, FB2;
giữ bộ đọc hiện tại. PDF chỉ cần lật trang, giữ nguyên chữ/nền gốc. Không commit tự động.

## 1. Mục tiêu và giới hạn

- Import từ bộ chọn file và “Mở bằng”/share của hệ điều hành, vào cùng thư viện hiện tại.
- EPUB, FB2 và MOBI/AZW3 reflowable dùng đường đọc chữ: curl, chỉnh font/theme/cột,
  tìm kiếm bỏ dấu, bookmark/highlight/note, TTS theo câu, xuất ghi chú như EPUB.
- PDF/CBZ dùng đường trang cố định: curl, xem trang, zoom/pan, tiến độ, bookmark trang,
  đánh dấu đọc xong. Không sửa nội dung, nền, màu hay tỉ lệ trang theo theme.
- UI bao quanh trang vẫn theo sáng/tối của app. PDF/CBZ fit toàn trang trên nền trung tính;
  không cắt trang, không đảo màu. Một trang nguồn mỗi lần xem, kể cả khi máy nằm ngang.
- Không OCR, reflow PDF, TTS/search/selection/ghi chú theo vùng cho PDF/CBZ trong đợt này.
  Ẩn các nút không hỗ trợ theo capability, không để người dùng bấm rồi mới báo lỗi.
- Không thêm CBR, TXT/MD/HTML độc lập, AZW/KFX/AZW4, cloud, network hoặc converter server.
- Không gỡ DRM. PDF cần mật khẩu, CBZ mã hoá, MOBI/AZW3 DRM bị từ chối rõ ràng bằng vi/en.
- Kindle fixed-layout/Print Replica chưa nằm trong đợt này: từ chối có thông báo, không cố
  hiển thị sai như sách chữ. Hybrid KF7/KF8 ưu tiên bản KF8 và không nhân đôi nội dung.

Các quyết định về zoom, giới hạn tài nguyên, định dạng ảnh và bookmarks dưới đây là đề xuất
kỹ thuật của agent; người dùng chưa duyệt riêng từng chi tiết.

## 2. Các hướng đã cân nhắc

1. **Đã chọn:** thêm adapters vào reader hiện tại. Văn bản chuẩn hoá thành RawBook/RawChapter;
   PDF/CBZ cung cấp ảnh theo trang. Giữ curl và dữ liệu người dùng, nhưng phải thêm điều phối
   capability và tách nguồn trang iOS khỏi giả định chỉ có PageContent chữ.
2. Thay toàn bộ engine bằng SDK đa định dạng: giảm một số parser tự viết nhưng tăng rủi ro
   lệch curl/TTS/selection hiện tại và phụ thuộc mới. Không chọn.
3. Chuyển mọi thứ thành EPUB: hợp với FB2/MOBI chữ, nhưng PDF/CBZ không nên bị tái dàn trang;
   chuyển ảnh hàng loạt làm tăng dung lượng và không cần thiết. Không chọn làm pipeline chung.

## 3. Điểm xuất phát đã đọc

Snapshot code: Android `1c8698d`, iOS `0ab7f29`. Đây là review tĩnh, chưa build/QA mới.

- Android `model/Models.kt`: BookItem, RawBook, RawChapter; `library/LibraryStore.kt` chỉ EPUB,
  tự thêm đuôi .epub trong sanitise. `ui/ReaderScreen.kt` tạo ReaderEngine trực tiếp;
  `reader/CurlView.kt` đã có PageSource trả bitmap. `reader/ReadingPositions.kt` giữ chapter/offset.
- iOS `Domain/Models.swift`, `Library/LibraryStore.swift` và `Library/LibraryView.swift` chỉ EPUB;
  import staging rồi replace. `Reader/ReaderViewModel.swift` gọi EpubArchiveReader trực tiếp;
  `Reader/PageCurlPager.swift` và ReaderPage gắn với PageContent chữ. Progress giữ chapter/offset.
- Hai app đang dùng tên file làm ID; rename metadata không đổi ID. Không thay cơ chế ID
  trong tính năng này. Không rename EPUB hiện có, không reset prefs/progress.
- ZIP readers có trần 64 MiB/entry, 256 MiB tổng; iOS có 10.000 entry. CBZ cần đọc entry lười,
  không dùng read-all toàn archive làm đường mặc định. Không mở rộng parser EPUB ngoài nhu cầu.

Đường Android tính từ `android/app/src/main/java/com/elearning/openbook/`, iOS từ `ios/EpubReader/`.

## 4. Mô hình và ranh giới

### Format và capabilities

`BookFormat = EPUB | PDF | MOBI | AZW3 | CBZ | FB2`.
`BookCapabilities` chứa reflow, speech, search, textSelection, textHighlights, pageBookmarks,
zoom. Reflowable bật nhóm text, tắt zoom; fixed-page bật zoom/pageBookmarks, tắt nhóm text.
Bookmark trang của sách chữ vẫn dùng anchor cũ; không thay schema cũ để dùng chung với trang ảnh.

`BookProbe` trả format, metadata và kind (reflowable/fixed); phát hiện bằng cấu trúc nội dung,
đuôi chỉ là gợi ý. ZIP phải xét container/OPF trước khi phân loại CBZ. CBZ cần ít nhất một ảnh
hợp lệ. MOBI/AZW3 cùng container: nội dung KF8 xác định AZW3, tên file không quyết định decoder.
Unknown, mismatched extension và corrupt có lỗi riêng; nếu signature xác nhận định dạng hỗ trợ
thì lưu tên theo định dạng đã xác nhận, không lén thêm .epub. Bộ chọn file vẫn theo danh sách hỗ trợ.

`BookLoader.loadReflowable` trả RawBook hiện có. Adapter EPUB chỉ uỷ quyền parser cũ;
FB2/Kindle chuẩn hoá HTML chapter + assets nội bộ + mục lục. Không đưa ảnh bitmap của PDF
vào RawChapter giả để qua paginator chữ.

`FixedPageDocument` có pageCount, pageSize(index), render(index, targetPixelSize), close.
Render nhận pixel size, không phải point/dp. Android bitmap; iOS CGImage. Gọi trên một worker
queue tuần tự cho mỗi document, đóng renderer/file handle khi rời sách, cancel hoặc import lỗi.
Nguồn trang chỉ giữ metadata/handle, không giữ toàn bộ ảnh đã giải nén hay trang đã render.

### Cấu trúc dự kiến

| Vai trò | Android | iOS |
|---|---|---|
| Format/probe/capability/errors | `formats/BookFormat.kt`, `BookProbe.kt`, `BookImportError.kt` | `Formats/BookFormat.swift`, `BookProbe.swift`, `BookImportError.swift` |
| Load chữ + adapters | `formats/BookLoader.kt`, `Fb2Reader.kt`, `KindleReader.kt` | `Formats/BookLoader.swift`, `Fb2Reader.swift`, `KindleReader.swift` |
| Trang cố định | `formats/FixedPageDocument.kt`, `PdfPageDocument.kt`, `CbzPageDocument.kt` | `Formats/FixedPageDocument.swift`, `PdfPageDocument.swift`, `CbzPageDocument.swift` |
| Cache/render session | `reader/FixedPageSession.kt` | `Reader/FixedPageSession.swift` |
| UI trang cố định | `ui/FixedPageReaderScreen.kt`, `reader/FixedPageView.kt` | `Reader/FixedPageReaderView.swift`, `FixedPageViewController.swift`, `FixedPageCurlPager.swift` |
| Vị trí/bookmark trang | `reader/FixedPageStore.kt` | `Reader/FixedPageStore.swift` |

Tên mới là đích dự kiến, không phải file đã có. Không di chuyển hàng loạt code reader cũ.

## 5. Import, lưu trữ và tương thích

1. Copy nguồn vào staging riêng với trần input 256 MiB, đọc signature/probe ở worker.
2. Validate cấu trúc, limits và khả năng giải mã; lấy title/author/cover nếu có. Không có metadata
   dùng tên file; PDF/CBZ dùng trang đầu làm cover, tạo thumbnail nhỏ thay vì lưu bitmap lớn.
3. Lưu file gốc trong thư mục Books hiện tại. Android giữ chính sách uniqueName; iOS giữ chính
   sách replace cùng tên và metadata cũ, chỉ replace sau khi validate thành công.
4. Format suy ra từ probe, bổ sung vào BookItem lúc reload; EPUB cũ không cần migration ID.
5. FB2 chuẩn hoá trong bộ nhớ có giới hạn; Kindle có thể cần thư mục tạm tái dựng HTML/assets.
   Xoá thư mục tạm khi hoàn tất/hỏng/cancel. Bản đầu không duy trì converted cache qua lần mở,
   vì chưa có số đo chứng minh cần. Không đụng original file bên ngoài sandbox.
6. Không dùng cleanup chính tả EPUB trên PDF/CBZ/MOBI/FB2 gốc. Text normalization chỉ áp dụng
   trong nội dung chuẩn hoá, ổn định giữa các lần mở; không sửa khoảng trắng tuỳ font/viewport.
7. Replace cùng ID làm invalidation cover/render cache và clamp vị trí hợp lệ. Reflowable giữ
   anchor nếu còn hợp lệ, dùng fallback cũ; fixed clamp trang vào [0, pageCount-1].
8. Delete thành công xoá state/cache của đúng ID, đồng thời giữ nguyên dữ liệu sách khác.

`FixedPageStore` lưu riêng theo ID: schemaVersion=1, pageIndex (0-based), pageCount, updatedAt,
bookmarks = tập pageIndex. Dùng namespace prefs/UserDefaults riêng; không đọc/ghi đè progress text.
Tiến độ fixed = (pageIndex + 1) / pageCount; sách chưa mở vẫn 0. Home/Library đọc qua facade
chọn store theo kind; đánh dấu hoàn thành vẫn là hành động hiện có. Thời gian đọc fixed dùng
cùng foreground/idle policy của app, không tạo reading log thứ hai.

## 6. Hiển thị, zoom và media

- Android: FixedPageSession cấp bitmap đã sẵn sàng cho CurlView.PageSource; callback bitmapFor
  không giải mã đồng bộ. Nếu trang đích chưa sẵn sàng, giữ trang hiện tại, hiển thị loading;
  chỉ bắt đầu curl khi ảnh đích sẵn sàng. Render thất bại có Retry/Back, không coi trang trắng là thành công.
- iOS: giữ PageCurlPager chữ; thêm wrapper fixed dùng UIPageViewController với cùng curl và
  quy tắc mặt sau. Chỉ trích phần helper curl thực sự cần chia sẻ sau khi có test regression;
  không ép PageContent mang thêm trường nullable ảnh. Hai wrapper dùng cùng metrics chrome.
- Zoom 1×–4×, pinch và double-tap đổi 1×/2×; pan khi >1×. Zoom reset khi đổi trang hoặc xoay máy.
  Ở >1× tắt swipe/tap lật để pan không lật nhầm; double-tap về 1× cho phép curl lại.
  Theo chỉnh UI trực tiếp ngày 2026-12-08: giữ pinch liên tục trên trang, không bắt người đọc mở chế độ zoom bằng nút riêng. iOS dùng scroll view trong curl page; Android giữ event stream pinch khi hiện lớp ảnh zoom. Không zoom bitmap nếp gấp.
- Render PDF lại ở độ phân giải phù hợp khi zoom; CBZ decode downsample từ ảnh gốc, không chỉ
  phóng bitmap preview. Fit không đổi aspect ratio, tôn trọng crop/rotation của PDF.
- Chỉnh UI trực tiếp 2026-12-08: fixed dùng cùng chrome/nút/tiêu đề/footer với reader chữ; chỉ giữ chức năng hỗ trợ (back, bookmark trang, chuyển trang). Ẩn font/theme/TTS/tìm chữ/text marks/TOC chưa hỗ trợ. Bỏ nút Zoom riêng, thay bằng hàng nổi không nền `[kính lúp − / slider / kính lúp +]`, đồng bộ pinch1×–4×;1× trở về curl. Các nút tự ẩn/hiện như reader chữ, không ẩn slider trong lúc kéo.
  Không thêm nút đổi theme trên trang gốc; theme shell vẫn do settings chung quản lý.
- Khi mở fixed-page trong lúc sách khác đang TTS, pause phiên speech hiện tại qua controller
  sẵn có, không tạo TTS cho fixed. Quay lại sách chữ không tự phát; người dùng bấm Play.

## 7. Quy tắc từng định dạng

### PDF

Android dùng PdfRenderer có từ API 21, chỉ dùng API tương thích minSdk hiện tại, không tăng SDK
floor. iOS dùng PDFKit/PDFDocument và PDFPage draw. Không thay bằng PDFView mặc định vì cần curl
hiện tại. Từ chối tài liệu locked/encrypted trong đợt này; không có hộp nhập mật khẩu.
PDF mixed page sizes, crop box, xoay 90/180/270, scan đều phải hiển thị đúng. Không xử lý link,
form, JavaScript hoặc attachment. Không rasterize toàn sách lúc import.

### CBZ

ZIP chứa trang JPEG/PNG/WebP tĩnh; tính năng decode phải được xác nhận trên cả hai nền tảng,
chưa đạt parity thì thu hẹp danh sách chung trước khi ship, không im lặng bỏ trang WebP.
Bỏ directories, dotfiles, `__MACOSX`, file phụ không phải ảnh. Ảnh hỏng được tham chiếu làm trang
phải báo lỗi, không lặng lẽ giảm pageCount. Không RAR/CBR, không archive lồng nhau.
Sort đường dẫn đầy đủ đã chuẩn hoá bằng natural order, không phụ thuộc locale: `2 < 10`;
casefold, nếu bằng nhau tie-break bằng raw UTF-8 bytes, chuỗi số bằng giá trị thì ngắn trước.
Không gộp filename trùng ở thư mục khác; duplicate exact normalized paths bị từ chối.

### FB2

XML parser native, vô hiệu DTD/external entities. Tôn trọng khai báo encoding, UTF-8/UTF-16 và
Windows-1251 có fixture; chuyển encoding bằng API native với lỗi rõ nếu không hỗ trợ.
Đọc title-info, author, language, cover; body/section thành chapter, title/p/emphasis/strong,
poem/stanza/v/blockquote thành HTML an toàn, ảnh binary Base64 map nội bộ. Escape text,
không nạp URL ngoài. Notes body chuyển thành chương ghi chú cuối sách và internal links khi
engine hỗ trợ; popup footnote vẫn là roadmap riêng. Flatten nested sections theo thứ tự tài liệu,
mục lục giữ tên chapter; không hứa mọi CSS/layout của nguồn.

### MOBI/AZW3

Cần giải mã PalmDOC/HUFF-CDIC/KF8, tái dựng links/assets và metadata/TOC. Không dùng thư viện
chỉ đọc header làm “hỗ trợ MOBI”. Chỉ reflowable không DRM; ưu tiên KF8 trong hybrid.
**Gate trước khi triển khai Kindle:** đánh giá dependency, giấy phép/phân phối, build Android/iOS,
fixture coverage và limits/cancellation. libmobi là ứng viên, chưa được duyệt hoặc pin version.
Không tải/cài/thêm dependency vào app trước khi người dùng duyệt ứng viên và cách tích hợp.
Nếu chưa đạt gate, PDF/CBZ/FB2 vẫn triển khai độc lập; không tuyên bố cả dự án hoàn tất.
Không viết decoder chỉ hỗ trợ PalmDOC rồi quảng cáo toàn bộ MOBI/AZW3.

## 8. Limits và vòng đời (giá trị khởi đầu đề xuất)

- Input mỗi file <=256 MiB; XML/text sau giải nén <=64 MiB; tổng giải nén <=256 MiB;
  <=10.000 ZIP entries và <=10.000 trang fixed. Kiểm metadata trước cấp phát, kiểm bytes thực
  khi stream; không chỉ tin size trong archive. Vượt limit báo TooLarge, không crash.
- Trang nguồn ảnh <=100 megapixels khi đọc header; decode sampled trước cấp phát full image.
  Bitmap render <=8 megapixels và <=4096 pixel mỗi cạnh, kể cả zoom; clamp resolution, không
  từ chối PDF chỉ vì kích thước point lớn. Limit toàn cache ảnh <=48 MiB, LRU theo byte cost;
  trang đang hiện/curl phải được tính vào budget và không giải phóng khi view còn dùng.
- Chỉ prefetch ±1 trang, worker tuần tự; zoom dùng cùng budget, bỏ prefetch trước khi render
  độ phân giải cao. Background/memory warning trim về ảnh đang hiện; exit đóng tất cả handles.
- Reject traversal/absolute paths, encrypted/unsupported ZIP methods, invalid offsets,
  duplicate normalized paths. Không extract resource ra ngoài temp root; chặn network URL.
- CBZ cần lazy index + bounded entry extraction. iOS ZipArchive hiện đọc archive vào Data:
  không mặc định coi đó là streaming, bổ sung reader file-backed riêng cho CBZ để tránh giữ
  cả archive + ảnh trong RAM. Android cũng không gọi ZipExtract.readAll cho CBZ.
- Native decoder phải kiểm limits trước output allocation; nếu ứng viên Kindle không đáp ứng,
  gate thất bại. Timeout hợp tác không được quảng cáo là có thể ngắt native call đang treo.

## 9. Tiêu chí nghiệm thu và bằng chứng

- Mỗi định dạng import được từ picker và ứng dụng ngoài; bìa/title/author/fallback đúng,
  mở lại đúng vị trí, delete/reimport không kế thừa bookmark cũ ngoài ý muốn.
- EPUB hiện tại qua regression: import/staging, Unicode offsets, restyle/rotation/curl,
  search bỏ dấu, highlight/note/export, TTS background/seek/lock screen.
- PDF/CBZ: trang đầu/cuối, sách 1 trang, seek/cancel curl, zoom/pan/xoay, lỗi decode, mở sách
  khác khi render pending; cache <=budget theo instrumentation, không OOM khi lật 500 trang.
- FB2/Kindle: văn bản, TOC, ảnh, tiếng Việt/emoji/NFD, hyphenated/encoded entities; search,
  TTS và highlight cùng offset khi mở lại/restyle. Có malformed/compressed/encrypted fixtures.
- Fixture nhỏ tổng hợp hoặc có giấy phép; manifest/checksum/nguồn trong repo, không chỉ build/qa.
  Fixtures bắt buộc bị thiếu phải fail gate mới, không skip. Corpus EPUB cũ thiếu ghi riêng.
- Android lint + JVM tests + build; iOS unit tests + simulator build; UI QA điện thoại/tablet,
  vi/en, sáng/tối qua SimDeck. Memory/gesture/audio thực ghi riêng phần chưa xác minh.

## 10. Nguồn kỹ thuật đã tra (2026-12-07)

- [Android PdfRenderer](https://developer.android.com/reference/android/graphics/pdf/PdfRenderer):
  vòng đời open/render/close, API floor và worker-thread loading.
- [Apple PDFPage](https://developer.apple.com/documentation/pdfkit/pdfpage): draw, bounds/thumbnail.
- [libmobi](https://github.com/bfabiszewski/libmobi): MOBI/KF8, giấy phép LGPL-3.0-or-later;
  thông tin này chưa chứng minh cách phân phối cụ thể của app đã đạt yêu cầu.
- [FB2 schema](https://github.com/gribuser/fb2/blob/master/FictionBook.xsd): XML/body/section/binary.

## 11. Trạng thái bàn giao

Chỉ viết tài liệu ở master. Không thêm dependency, không sửa app, không build/test app trong
phiên thiết kế. Việc tiếp theo: duyệt thiết kế và kế hoạch đi kèm; bắt đầu baseline/fixtures
trong từng worktree, sau đó chốt dependency Kindle ở gate riêng. Các thay đổi tài liệu có sẵn
AGENTS.md, CLAUDE.md, docs/PLAN.md được giữ nguyên, không stage/commit.

### Chỉnh fullscreen 2026-12-08
Theo phản hồi trực tiếp: PDF/CBZ phải dùng surface toàn màn hình như text reader. Header/footer/zoom là overlay, không padding hay safe-area inset lên viewport trang. Giữ fit theo tỷ lệ trang gốc; không crop/stretch nội dung để lấp màn hình.
