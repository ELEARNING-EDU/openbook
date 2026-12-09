# PLAN — Roadmap tính năng theo độ ưu tiên

Cập nhật 2026-12-09 sau khi đối chiếu mã nguồn Android (`1c8698d`) và iOS (`0ab7f29`)
trong hai worktree `android/` và `ios/`. Đây là roadmap chung cho hai ứng dụng di động;
không thay thế `docs/TASKS.md`, `docs/PROJECT_STATE.md` và `TODO.md` của từng nền tảng.

**Phạm vi kiểm chứng:** đọc mã nguồn, manifest, cấu hình và tài liệu tại các HEAD trên;
không chạy build, test hay QA thiết bị trong đợt rà soát ban đầu. Đợt triển khai đa định dạng bên dưới có kiểm chứng riêng trên các thay đổi chưa commit. “Đã có” nghĩa là có triển khai
trong code, không có nghĩa đã xác nhận hoạt động trên thiết bị. “Chưa thấy” nghĩa là chưa tìm
thấy triển khai trong phạm vi mã ứng dụng đã rà. Tài liệu checkpoint cũ có thể khác HEAD thực tế.

## Đối chiếu roadmap với mã nguồn

Đường dẫn Android dưới đây tính từ `android/app/src/main/java/com/elearning/openbook/`;
đường dẫn iOS tính từ `ios/EpubReader/`.

| Hạng mục | Android | iOS | Phần còn phải làm |
|---|---|---|---|
| Mở EPUB từ app khác, chọn chữ/ghi chú/xuất Markdown, ngang + hai cột | Đã có | Đã có | Giữ kiểm thử hồi quy; không đưa lại vào backlog tính năng |
| Giữ vị trí khi đổi cỡ chữ/bố cục | Đã có chapter + offset; `reader/ReadingPositions.kt`, `ui/ReaderScreen.kt` khôi phục qua `pageForChapterOffset` | Đã có chapter + offset; `Reader/ReadingProgress.swift`, `Reader/ReaderView.swift` khôi phục/restyle qua `pageIndex(forChapterOffset:)` | Bỏ nhận định cũ “chưa có word-anchor nên đổi font/cột bị lệch”; chưa có bằng chứng runtime mới về lỗi này |
| Backup/restore ZIP do người dùng xuất/nhập | Chưa thấy; `allowBackup=true` chỉ là cấu hình backup hệ điều hành | Chưa thấy; `UserDefaults` và EPUB lưu cục bộ | Toàn bộ luồng backup/restore có version và kiểm tra dữ liệu |
| Widget và nhắc đọc theo giờ | Chưa thấy app-widget receiver hoặc scheduler nhắc đọc | Chưa thấy WidgetKit target hoặc lịch nhắc đọc | Cả hai; thông báo media Android không phải nhắc đọc |
| Scroll/slide | Reader đang dùng `reader/CurlView.kt`, chưa thấy lựa chọn mode | `Reader/PageCurlPager.swift` dùng page curl, chưa thấy lựa chọn mode | Cả hai mode; bảo toàn TTS, tìm kiếm, selection và vị trí |
| PDF/CBZ/FB2/MOBI/AZW3 | Đã có triển khai chưa commit trong `formats/`, `reader/FixedPageSession.kt`, `ui/FixedPageReaderScreen.kt` | Đã có triển khai chưa commit trong `Formats/`, `Reader/FixedPage*` | Đang kiểm chứng theo acceptance; chưa hoàn tất QA và review độc lập |
| TXT/MD/HTML/CBR | Chưa thấy import độc lập | Chưa thấy import độc lập | Giữ backlog, ngoài phạm vi đa định dạng đã duyệt |
| Collections/tag/series/kệ trạng thái | Có sort/grid/list, tiến độ và `finishedAt`; `library/BookSorting.kt`, `library/LibraryStore.kt` | Có sort/grid/list, tiến độ và `finishedAt`; `Library/LibraryMetadata.swift` | Nhóm/tag/series, Muốn đọc/Yêu thích và quản lý kệ; không làm lại đánh dấu đã đọc |
| Từ điển offline | Chưa thấy tra nghĩa; `epub/VietnameseWords.kt` là danh sách sửa chính tả | Chưa thấy kho từ điển offline/luồng tra nghĩa riêng | Chọn dữ liệu có giấy phép, tích hợp tra từ; dịch/chia sẻ qua app khác không thay thế từ điển |
| OpenDyslexic/ruler/bionic | Chưa thấy trong settings/render | Chưa thấy trong settings/render | Ba tính năng này; không đồng nghĩa app chưa có hỗ trợ accessibility cơ bản |
| Footnote/CSS/hyphenation | Có HTML styling cơ bản qua `epub/HtmlText.kt`; `reader/Typesetting.kt` bật hyphenation hệ thống | Có HTML importer, giữ bold/italic qua `Domain/AttributedBuilder.swift`; đặt `hyphenationFactor=0.9` | Popup footnote, xác định tập CSS publisher được hỗ trợ; QA ngắt từ tiếng Việt, không coi cờ hệ thống là đã hỗ trợ đầy đủ |
| Neural TTS tích hợp offline | `reader/SpeechReader.kt` dùng TextToSpeech hệ thống | `Reader/SpeechController.swift` dùng AVSpeechSynthesizer | Chưa có model/runtime neural đóng gói riêng; chất lượng/offline hiện phụ thuộc giọng đã cài |
| Karaoke từng từ | Highlight theo câu trong `reader/SpeechReader.kt` | Callback range vẫn đổi về sentence trong `Reader/SpeechController.swift` | Highlight từng từ cho cả hai |
| Media/tai nghe/Android Auto | `playback/PlaybackService.kt` có MediaSession play/pause/stop/next/previous; chưa thấy dịch vụ duyệt thư viện Android Auto | `Reader/SpeechController.swift` có MPRemoteCommandCenter play/pause/toggle/next/previous/stop | QA tai nghe/lock screen thực; Android Auto còn thiếu, không áp dụng mục này cho iOS |
| Thống kê | Có ngày/tuần/tháng/năm, goal, streak, kỷ lục, sách xong và chart tuần; `ui/ReadingStatsSheet.kt`, `ui/HomeScreen.kt`, `library/ReadingLogStore.kt` | Có tương tự; `Home/ReadingStatsSheet.swift`, `Home/WeeklyReadingChart.swift`, `Reader/ReadingStatsStore.swift` | Tốc độ đọc, heatmap dài hạn, phân tích thể loại; không làm lại dashboard cơ bản |
| Vocabulary/Anki | Chưa thấy | Chưa thấy | Sổ từ, Learning/Mastered, export Anki |
| Sync vị trí/highlight | Chưa thấy; export note Markdown không phải sync | Chưa thấy; export note Markdown không phải sync | File-based có quy tắc merge trước; cloud cần quyết định riêng |
| AI chương/hỏi đáp | Chưa thấy | Chưa thấy | Chỉ cân nhắc sau, chưa phải cam kết triển khai |

## Đợt đa định dạng đã chốt phạm vi (2026-12-07)

Người dùng chọn giữ engine hiện tại, bổ sung **PDF, MOBI, AZW3, CBZ, FB2** cho cả Android/iOS.
PDF/CBZ giữ trang gốc và dùng curl; FB2/MOBI/AZW3 reflowable đi qua reader chữ hiện có.
Thiết kế và kế hoạch đã được người dùng duyệt; **đang triển khai và kiểm chứng**, chưa tuyên bố hoàn tất.
HEAD nền vẫn Android `1c8698d`, iOS `0ab7f29`; code mới chưa commit.

- [Thiết kế](superpowers/specs/2026-12-07-mobile-book-formats-design.md).
- [Kế hoạch triển khai](superpowers/plans/2026-12-07-mobile-book-formats.md).
- Người dùng đã duyệt đánh giá/tích hợp libmobi v0.12 nếu đạt kiểm tra. Đã tích hợp adapter có giới hạn tài nguyên và hủy tác vụ; native Android/iOS qua mẫu MOBI/PalmDOC/KF8/HUFF-hybrid, từ chối DRM/fixed layout.
- Kiểm chứng cục bộ 2026-12-07: Android lint/build PASS, 163 JVM tests/33 skip; native PDF 32 trang × 500 lượt/10 zoom PASS, cache ảnh tối đa 36.987.752 byte. iOS 175 tests/5 skip, 0 lỗi (`qa-jpeg-orientation-suite.log`), strict lint các file sửa PASS. Skips do thiếu corpus không được tính là QA đạt.
- Chỉnh UI theo yêu cầu 2026-12-08: PDF/CBZ dùng chrome bộ đọc chữ, ẩn chức năng không hỗ trợ, zoom hai ngón + hàng nổi không nền [kính lúp − / slider / kính lúp +]. iOS 177 tests/5 skip/0 lỗi và QA trực tiếp đạt; Android native pinch/scale đạt, giao diện E1 đã kiểm chứng ngày2026-12-09.
- Đã sửa bìa FB2, mục lục Kindle thiếu nhãn, clipping Android và tỷ lệ ảnh iOS khi đổi cỡ chữ. JPEG EXIF6 trong CBZ đã sửa trên Android; native geometry/render/pixel clockwise regression PASS, iOS tương ứng PASS.
- Còn QA phần cứng âm thanh/trợ năng, Android tablet, ma trận provider/annotation đầy đủ và review độc lập Claude Code. Người dùng không cho gửi source tới Anthropic, giữ review chờ. Đóng gói phát hành theo LGPL chưa được xác minh độc lập.
- Trạng thái chi tiết: [product-loop](product-loop/STATE.md), [acceptance](product-loop/acceptance.md).
- TXT/Markdown/HTML độc lập và CBR giữ trong backlog, không thuộc đợt này.
- Các mô tả “MOBI chỉ báo chuyển EPUB” trong TODO nền tảng là kế hoạch cũ; không còn là đích
  của đợt này. Chỉ cập nhật trạng thái đã hỗ trợ khi decoder và QA của hai nền tảng đạt.

## Nguyên tắc ưu tiên

1. **Tác động người dùng trên chi phí** — tính năng rẻ mà nhiều người gặp phải lên trước.
2. **Giữ offline-first và ràng buộc "không quyền network"** đã duyệt. Mọi tính năng cần mạng phải là
   quyết định sản phẩm riêng, không lén thêm quyền.
3. **Đào sâu thế mạnh đọc + nghe tiếng Việt**, không dàn trải đuổi kịp Moon+/ReadEra về số lượng
   định dạng, theme, gesture.
4. **Không phá vỡ lõi**: curl, TTS theo câu, highlight câu, lưu vị trí, tìm kiếm bỏ dấu.

## Bảng tổng hợp theo ưu tiên

### P0 — làm ngay, chi phí thấp, tác động cao

| Tính năng | Vì sao | App tham chiếu |
|---|---|---|
| Widget màn hình chính ("đang đọc", quote, streak) | Nhắc đọc mỗi ngày, tăng retention | Yomu, Moon+ Pro, DogEar, Widget Reader |
| Nhắc đọc theo giờ + backup/restore file (SAF) | Streak thiếu "kéo" quay lại; backup tránh mất dữ liệu khi đổi máy | Apple Books, ReadEra |

### P1 — đã có trong TODO hoặc là chuẩn của reader nghiêm túc

| Tính năng | Vì sao | App tham chiếu |
|---|---|---|
| Scroll mode + slide mode | Đã ở `TODO.md` P1/P2; chuẩn cho web-novel/điện thoại | ReadEra, Moon+, Readest, Apple Books |
| TXT/Markdown/HTML → PDF/CBZ/CBR | ReadEra vừa thêm Markdown (11/2026); mở rộng tệp người dùng | ReadEra, Moon+, Readest, PocketBook |
| Collections/tags/series + shelves (Muốn đọc/Đang đọc/Đã đọc/Yêu thích) | Đã có tiến độ/đánh dấu xong; thiếu nhóm, tag, series và kệ tự quản | ReadEra, Moon+, Yomu, Readest |
| Từ điển offline tiếng Việt + tra từ bằng tap | Tính năng "phải có", không cần network | Moon+, Kindle, Apple Books, Readest |
| Accessibility: OpenDyslexic, reading ruler/focus, bionic reading | Xu hướng 2025–2026, ít app Việt có | Yomu, Moon+, Readest, ReadOma |
| Footnote popup + hoàn thiện CSS publisher/ngắt từ | "Sách đẹp như tác giả set" giữ người dùng | ReadEra, KOReader, Readest |

### P2 — khác biệt hóa, đầu tư lớn hơn

| Tính năng | Vì sao | App tham chiếu |
|---|---|---|
| Neural TTS offline tiếng Việt (Piper/Kokoro/Supertonic) | "Moat" mạnh nhất; TTS hệ thống tiếng Việt vẫn robotic, vẫn offline | Lectern, Voice Truyện, Readest |
| Word-level highlight (karaoke), Android Auto, QA điều khiển tai nghe | Đào sâu thế mạnh nghe sách; Readest bị chê là chỉ nhảy theo chương | Readest, Moon+ Pro |
| Mở rộng stats (tốc độ đọc, heatmap, thể loại) | Dashboard cơ bản + streak/chart tuần đã có ở cả hai | Readest, Apple Books |
| Vocabulary builder + export Anki | Hấp dẫn người học ngoại ngữ | Readest, Yomu, Kindle |
| Sync vị trí/highlight | Complaint #1 toàn ngành; làm file-based trước, cloud sau | Apple Books, Readest, BookFusion |

### P3 — cân nhắc, dễ thành hype

| Tính năng | Vì sao | App tham chiếu |
|---|---|---|
| AI tóm tắt chương / hỏi đáp grounded | Hot nhưng đắt và dễ lệch khỏi việc đọc; chỉ opt-in, ưu tiên on-device | Chaptera, ReadDeep, Reader Alive |

## Chi tiết từng đợt

### P0

- **Widget + nhắc đọc** — widget "đang đọc" + streak/quote; Android dùng scheduler phù hợp + appwidget provider; iOS dùng WidgetKit và thông báo cục bộ.
  Ưu tiên widget chỉ hiển thị và mở sách trước; xử lý quyền/thời điểm nhắc theo từng nền tảng.
- **Backup/restore** — Android xuất dữ liệu prefs + EPUB qua SAF; iOS xuất dữ liệu UserDefaults + EPUB qua
  Files/share sheet. Dùng schema ZIP có phiên bản, validate trước khi nhập, bảo toàn dữ liệu cũ
  khi lỗi; bao gồm tiến độ, bookmark, highlight/note, metadata, settings và reading log. Không cần cloud.

### P1

- **Scroll/Slide** — theo `TODO.md` P1/P2; chuyển các chỗ giả định "page" sang offset, giữ nguyên
  highlight/TTS/tìm kiếm. Rủi ro chính là đồng bộ TTS ↔ scroll.
- **Đa định dạng** — hoàn thành đợt PDF/CBZ/FB2/MOBI/AZW3 đã duyệt, theo acceptance và kiểm chứng ở trên; TXT/MD/HTML/CBR là đợt riêng.
- **Collections/shelves** — mở rộng `LibraryStore` + `LibraryScreen`: nhóm, tag, series, trạng thái đọc.
- **Từ điển offline** — đóng gói từ điển Việt (nhỏ, có giấy phép rõ) + bottom sheet tra từ khi chọn chữ.
- **Accessibility** — thêm font OpenDyslexic (nếu giấy phép cho phép), reading ruler, bionic reading
  dạng toggle trong Appearance.
- **Footnote/CSS** — popup footnote từ link nội bộ; kiểm kê và hoàn thiện tập CSS publisher tối thiểu
  trên HTML styling đã có (không viết lại bold/italic); kiểm chứng hyphenation tiếng Việt trên hai nền tảng.

### P2

- **Neural TTS offline** — đánh giá model Piper/Kokoro tiếng Việt, đóng gói on-device, giữ nguyên hàng
  đợi câu và highlight. Đây là quyết định lớn về dung lượng APK/AAB.
- **Karaoke + Android Auto** — highlight theo từ; thêm tích hợp duyệt/phát Android Auto. Media session/remote
  commands cơ bản đã có ở cả hai; còn QA tai nghe, lock-screen và gián đoạn âm thanh thực.
- **Stats dashboard** — giữ dashboard hiện tại, bổ sung tốc độ đọc, heatmap dài hạn và phân tích thể loại;
  xác định nguồn dữ liệu thể loại vì hiện chưa có quản lý thể loại/collections.
- **Vocabulary builder** — danh sách từ đã tra, trạng thái Learning/Mastered, xuất Anki.
- **Sync** — giai đoạn 1 export/import file; giai đoạn 2 cloud là quyết định sản phẩm riêng (sẽ phá vỡ
  ràng buộc "không network").

### P3

- **AI** — chỉ làm nếu có nguồn model on-device hoặc người dùng opt-in rõ ràng; không dùng AI để thay
  thế việc đọc.

## Không nên làm

- OPDS/Calibre, store/catalogue, mạng xã hội — đụng ràng buộc không network và không phải thế mạnh.
- AI tóm tắt thay thế việc đọc.
- Nhồi hàng chục theme/gesture kiểu Moon+; ưu tiên chất lượng trang đọc.

## Thứ tự thực hiện gợi ý

1. P0 "backup/restore".
2. P0 "widget + nhắc đọc".
3. P1 "scroll/slide" → "đa định dạng" → "collections" → "từ điển" → "accessibility" → "footnote/CSS".
4. P2 theo thứ tự: neural TTS → karaoke/Auto → stats → vocabulary → sync.

## Cách đo thành công

- Retention D1/D7 và số ngày có streak (đã có dữ liệu cục bộ).
- Số sách import qua "Mở bằng"/share target (kênh tăng trưởng mới).
- Số highlight/note được tạo và export.
- Đánh giá store và nội dung review nhắc tới tính năng mới.

## Nguồn tham khảo

- [Best EPUB Reader for Android 2026 – Lectern](https://lecternreader.app/blog/best-epub-reader-android)
- [iOS ebook readers 2026 – Product Impossible](https://productimpossible.com/review/ios-ebook-readers-2026/)
- [10 Best ePub Reader Apps 2026 – Freedom251](https://freedom251.com/10-best-epub-reader-apps-for-android-and-ios-2026/)
- [ReadEra trên Google Play](https://play.google.com/store/apps/details?id=org.readera)
- [Moon+ Reader trên Google Play](https://play.google.com/store/apps/details?id=com.flyersoft.moonreader)
- [Readest trên Google Play](https://play.google.com/store/apps/details?id=com.bilingify.readest)
- [Yomu trên App Store](https://apps.apple.com/us/app/yomu-ebook-reader/id562211012)
- [5 E-Reader Apps Ranked – Unstar](https://unstar.app/blog/kindle-apple-books-kobo-libby-scribd-ereader-apps-ranked-2026)
- [The Best AI Reading Apps in 2026 – ReadOma](https://readoma.com/blog/best-ai-reading-apps)
- [Waka trên Google Play](https://play.google.com/store/apps/details?id=anim.dqh.tvw)
- [Voice Truyện – TTS tiếng Việt cho EPUB/PDF](https://voicetruyen.com/)
- [Apple Books iOS 27 features – Good e-Reader](https://goodereader.com/blog/e-book-news/apple-books-gets-a-few-new-features-in-ios-27)
- [Widget Reader – home screen reading widget](https://reader.jameshaoyu.com/en)

### Chỉnh fullscreen 2026-12-08
PDF/CBZ đã bỏ vùng chừa header/footer trên cả hai nền tảng; nút nằm overlay trên viewport toàn màn hình. iOS native frame regression RED→GREEN,178tests/5skip/0lỗi và QA PDF/CBZ trực tiếp đạt; Android lint/build163tests/33skip/0lỗi, source contract chống page inset đạt, đã cài APK; QA E1 sau sửa đã đạt ngày2026-12-09.

### Zoom và QA E1 — 2026-12-09
Người dùng cho phép dùng E1: đã kiểm tra trực tiếp PDF/CBZ fullscreen, idle-hide/tap-reveal cả zoom row và nút, giữ slider6s/release, pinch/+/−/1x curl và bookmark/mở lại cả PDF và CBZ. Sửa hai nút chuyển trang Android còn hiện khi chrome ẩn; dùng chung ProgressLine2dp với reader chữ, cũng theo chrome. iOS không cần đổi code, PDF/CBZ hide/reveal và kéo slider12s đã quan sát. Lượt Android lint/unit/build cuối PASS42s;163tests/33skip/0lỗi, không lint mới; tổng thể vẫn chờ review Claude Code và QA phần cứng/giấy phép phát hành riêng.
