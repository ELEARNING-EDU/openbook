# OpenBook — hướng dẫn riêng cho agents

## Quy tắc chung

Đọc và tuân theo `/Users/cuong/.agents/agent-rules.md` trước khi làm việc. Đây là file quy tắc
chung do chủ dự án quản lý; không sao chép nội dung vào repo hoặc sửa file đó trong task dự án.
Nếu môi trường khác không có file này, báo rõ file thiếu; không tự tìm trong home hay dự án khác.
Hướng dẫn này bổ sung ngữ cảnh OpenBook; đọc thêm AGENTS.md trong worktree/module được giao.

## Sản phẩm và cấu trúc workspace

OpenBook là bộ ứng dụng khám phá và đọc sách tiếng Việt/Anh:

| Thư mục / nhánh | Vai trò | Điểm vào |
|---|---|---|
| Gốc / `master` | Tài liệu chung, roadmap và ảnh giới thiệu; không phải source app | `README.md`, `docs/PLAN.md`, `stores/` |
| `android/` / `android` | App Kotlin/Jetpack Compose, Hilt, một module `:app` | `docs/README.md`, `docs/PROJECT_STATE.md`, `app/src/main/java/com/elearning/openbook/` |
| `ios/` / `ios` | App SwiftUI + UIKit/CoreText, page curl qua UIPageViewController | `docs/README.md`, `docs/PROJECT_STATE.md`, `EpubReader/`, `EpubReaderTests/` |
| `web/` / `web` | Website Next.js/React, MongoDB/Mongoose, Auth.js | README và cấu hình của worktree web |

Các thư mục nền tảng là **Git worktree độc lập**, không phải module được master theo dõi;
`.gitignore` gốc bỏ qua cả ba. Kiểm tra `git status`/HEAD tại đúng worktree trước khi sửa và
review diff riêng từng worktree. Không checkout nhánh để thay thế một worktree đang tồn tại.
Bảng này là bản đồ, không tự cấp quyền đọc/sửa nền tảng khác: chỉ truy cập worktree mà task
cho phép. Task đối chiếu Android/iOS có thể đọc cả hai; task một nền tảng giữ trong nền tảng đó.

## Đọc tài liệu đúng mục đích

- `README.md` gốc: giới thiệu và tính năng công khai, không phải bằng chứng triển khai đầy đủ.
- `docs/PLAN.md` gốc: roadmap chung Android/iOS; trạng thái từng nền tảng phải có bằng chứng code.
- Trong worktree app: `docs/README.md` hướng dẫn phát triển; `docs/PROJECT_STATE.md` kiến trúc;
  `docs/TASKS.md`, `TODO.md` việc đang mở; `docs/SESSION_HANDOFF.md` bàn giao nếu có.
- Checkpoint có thể cũ (đường dẫn, HEAD, số test, thiết bị); đối chiếu Git và file thật trước khi dùng.
- Không tự đánh dấu xong vì tên class/từ khoá xuất hiện. Phân biệt code đã có, test đã chạy và QA
  thiết bị còn thiếu. Khi cập nhật roadmap ghi ngày, HEAD, bằng chứng và phần chưa xác minh.

## Ràng buộc ứng dụng di động

- Offline-first, thư viện cá nhân trên thiết bị, không yêu cầu tài khoản; không tự thêm quyền
  Internet, cloud/sync, analytics mạng hoặc tải model. Web có nhu cầu mạng riêng.
- Lõi cần bảo toàn: EPUB import, page curl, lưu chapter + character offset, tìm kiếm bỏ dấu,
  selection/bookmark/highlight/note, TTS theo câu và tự chuyển trang.
- Android: Compose UI; `reader/` render/settings/TTS; `epub/` parse/HTML; `library/` lưu trữ/stats;
  `playback/` media service; SharedPreferences và file EPUB trong thư mục riêng của app.
- iOS: `App/`, `Library/`, `Home/`, `Reader/`, `Domain/`, `Data/`; UserDefaults + file EPUB;
  SpeechController dùng AVSpeechSynthesizer và remote commands. Không thêm thư viện tuỳ tiện.
- Hỗ trợ UI Việt/Anh, sáng/tối và hai cột; thay đổi chuỗi phải cập nhật cả hai ngôn ngữ.
- Import phải giữ file cũ khi lỗi, chặn ZIP quá lớn trước cấp phát và từ chối DRM. Offset phải
  thống nhất với engine (đặc biệt UTF-16/CoreText); tránh lưu page làm nguồn vị trí duy nhất.
- Tính năng song song phải theo hành vi tương đương, tích hợp đúng API từng hệ điều hành;
  Android Auto không phải yêu cầu iOS. Không mang API Android vào kế hoạch iOS.

## Kiểm chứng

Chạy lệnh trong đúng worktree, theo tài liệu và toolchain hiện có:

- Android: `./gradlew :app:lintDebug :app:testDebugUnitTest :app:assembleDebug` khi thay code phù hợp.
- iOS: `xcodebuild test -project EpubReader.xcodeproj -scheme EpubReader -configuration Debug
  -destination 'platform=iOS Simulator,id=<SIMDECK_DEVICE_UDID>' -derivedDataPath build/dd`.
  Chọn simulator có thật qua SimDeck; không sao chép lệnh boot thủ công từ README cũ.
- EPUB corpus trong `build/qa` có thể thiếu và làm test skip; báo số skip, không gọi đó là đủ QA.
- Gesture/curl, TTS nền, tai nghe/lock screen, VoiceOver/TalkBack cần kiểm chứng tương ứng;
  unit test không chứng minh các luồng thiết bị này hoạt động.
- Task chỉ sửa tài liệu: kiểm tra diff, đường dẫn, HEAD và tính nhất quán; không bắt buộc build app.
- Không commit/push/publish, thay cấu hình store hoặc thao tác signing nếu chưa được yêu cầu.

## Cập nhật và bàn giao

Giữ roadmap chung ở master, checkpoint/task chi tiết ở worktree sở hữu code. Chỉ sửa tài liệu
thuộc phạm vi được giao; không đồng bộ toàn bộ file giữa các nhánh. Báo rõ file đã sửa, kiểm tra
đã chạy, phần chưa kiểm chứng và bước tiếp theo. Hướng dẫn cho Claude nằm trong `CLAUDE.md`
và dẫn về file này để tránh hai bản quy tắc riêng lệch nhau.
