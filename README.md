# OpenBook

**English:** OpenBook is a multilingual ebook discovery and reading suite. Its website helps readers find books and read EPUBs online, while its native iOS and Android apps focus on personal libraries, offline reading, and text-to-speech.

**Tiếng Việt:** OpenBook là bộ ứng dụng khám phá và đọc sách EPUB bằng tiếng Việt và tiếng Anh. Website giúp tìm sách và đọc EPUB trực tuyến; ứng dụng iOS và Android tập trung vào thư viện cá nhân, đọc ngoại tuyến và nghe đọc.

![Biểu tượng OpenBook](stores/app-icon/icon-512.png)

## Screenshots / Ảnh chụp giao diện

### Web

<p align="center">
  <img src="docs/screenshots/web-home.png" alt="OpenBook web homepage" width="760">
</p>

### iOS and Android / iOS và Android

<table>
  <tr>
    <th>iOS</th>
    <th>Android</th>
  </tr>
  <tr>
    <td><img src="stores/app-store/raw/en-1-home.png" alt="OpenBook home screen on iOS" width="260"></td>
    <td><img src="stores/google-play/captures/en-home-raw.png" alt="OpenBook home screen on Android" width="260"></td>
  </tr>
</table>

## English

### Features

#### Web

* Discover featured, new, popular, and genre-based books.
* Search and filter the catalog; view book details and related titles.
* Read EPUBs online with a page-turn effect on desktop and tablet.
* Sign in with Google to rate and review books.
* Track clicks on book reading and download links.
* Admin tools for managing books, genres, authors, reviews, and statistics.
* Vietnamese and English UI, light/dark themes, and responsive layouts.

#### iOS

* Import EPUB files from Files or other apps; books and reading progress stay on-device for offline use.
* Grid/list library with sorting, metadata editing, multi-select, deletion, and finished-book tracking.
* Page-turn reader with table of contents, search, bookmarks, highlights, and notes.
* Six reading themes, light/dark mode, and controls for typography, line spacing, margins, and columns.
* Text-to-speech with sentence highlighting, automatic page turns, voice selection, speed control, sleep timer, background playback, and lock-screen controls.
* Reading goals and statistics, a first-run guide, and Markdown export for highlights and notes.

#### Android

* Import EPUB files from the device or other apps; the library and reading progress stay on-device for offline use.
* Grid/list library with sorting, metadata editing, multi-select, deletion, and finished-book tracking.
* Page-turn reader with table of contents, search, bookmarks, highlights, and notes.
* Six reading themes, light/dark mode, and controls for typography, line spacing, margins, and columns.
* Text-to-speech with sentence highlighting, automatic page turns, voice selection, speed control, sleep timer, background playback, and notification controls.
* Reading goals and detailed statistics, a reader guide, and Markdown export for highlights and notes.

Both mobile apps share the core reading features, support Vietnamese and English, and do not require an account. Playback controls, notifications, and review prompts use platform-specific integrations.

### Source code and development guides

Platform source code is maintained on separate branches in this repository:

| Platform | Source branch | Development guide |
|---|---|---|
| Web | [`web`](https://github.com/cuongdq88/openbook/tree/web) | [Web README](https://github.com/cuongdq88/openbook/blob/web/README.md) |
| iOS | [`ios`](https://github.com/cuongdq88/openbook/tree/ios) | [iOS guide](https://github.com/cuongdq88/openbook/blob/ios/docs/README.md) |
| Android | [`android`](https://github.com/cuongdq88/openbook/tree/android) | [Android guide](https://github.com/cuongdq88/openbook/blob/android/docs/README.md) |

The current branch contains shared documentation and showcase assets. See each platform guide for environment requirements, setup, and testing instructions.

### Technology

* **Web:** Next.js, React, MongoDB/Mongoose, Auth.js.
* **iOS:** SwiftUI and UIKit.
* **Android:** native Android app.

### License

This project is distributed under the [MIT License](LICENSE).

## Tiếng Việt

### Tính năng

#### Web

* Khám phá sách nổi bật, sách mới, sách phổ biến và danh sách theo thể loại.
* Tìm kiếm, lọc sách theo thể loại, xem thông tin và sách liên quan.
* Đọc EPUB trực tuyến với hiệu ứng lật trang trên máy tính và máy tính bảng.
* Đăng nhập Google để chấm điểm và bình luận sách.
* Theo dõi lượt nhấn vào liên kết đọc/tải sách.
* Công cụ quản trị sách, thể loại, tác giả, bình luận và thống kê.
* Giao diện tiếng Việt/tiếng Anh, chế độ sáng/tối và bố cục phù hợp màn hình nhỏ.

#### iOS

* Nhập EPUB từ Tệp hoặc ứng dụng khác; sách và tiến độ đọc được lưu trên thiết bị để dùng ngoại tuyến.
* Thư viện dạng lưới/danh sách; sắp xếp, sửa thông tin sách, chọn nhiều sách, xoá và đánh dấu đã đọc xong.
* Trình đọc lật trang với mục lục, tìm kiếm, dấu trang, tô sáng và ghi chú.
* Sáu giao diện đọc, chế độ sáng/tối và tuỳ chỉnh chữ, khoảng cách dòng, lề và số cột.
* Đọc thành tiếng với tô sáng câu, tự lật trang, chọn giọng đọc, tốc độ, hẹn giờ ngủ, phát nền và điều khiển màn hình khoá.
* Mục tiêu đọc, thống kê, hướng dẫn lần đầu và xuất ghi chú/tô sáng thành Markdown.

#### Android

* Nhập EPUB từ thiết bị hoặc ứng dụng khác; thư viện và tiến độ đọc được lưu trên thiết bị để dùng ngoại tuyến.
* Thư viện dạng lưới/danh sách; sắp xếp, sửa thông tin sách, chọn nhiều sách, xoá và đánh dấu đã đọc xong.
* Trình đọc lật trang với mục lục, tìm kiếm, dấu trang, tô sáng và ghi chú.
* Sáu giao diện đọc, chế độ sáng/tối và tuỳ chỉnh chữ, khoảng cách dòng, lề và số cột.
* Đọc thành tiếng với tô sáng câu, tự lật trang, chọn giọng đọc, tốc độ, hẹn giờ ngủ, phát nền và điều khiển thông báo.
* Mục tiêu đọc, thống kê chi tiết, hướng dẫn đọc và xuất ghi chú/tô sáng thành Markdown.

Hai ứng dụng di động dùng chung các chức năng đọc cốt lõi, hỗ trợ tiếng Việt/tiếng Anh và không yêu cầu tài khoản. Điều khiển phát, thông báo và hộp đánh giá được tích hợp riêng theo từng hệ điều hành.

### Mã nguồn và hướng dẫn phát triển

Mã nguồn các nền tảng hiện được duy trì trên những nhánh riêng:

| Nền tảng | Nhánh mã nguồn | Hướng dẫn phát triển |
|---|---|---|
| Web | [`web`](https://github.com/cuongdq88/openbook/tree/web) | [README web](https://github.com/cuongdq88/openbook/blob/web/README.md) |
| iOS | [`ios`](https://github.com/cuongdq88/openbook/tree/ios) | [Hướng dẫn iOS](https://github.com/cuongdq88/openbook/blob/ios/docs/README.md) |
| Android | [`android`](https://github.com/cuongdq88/openbook/tree/android) | [Hướng dẫn Android](https://github.com/cuongdq88/openbook/blob/android/docs/README.md) |

Nhánh hiện tại chứa tài liệu dùng chung và ảnh giới thiệu. Hướng dẫn từng nền tảng có yêu cầu môi trường, cách cài đặt và kiểm thử.

### Công nghệ

* **Web:** Next.js, React, MongoDB/Mongoose, Auth.js.
* **iOS:** SwiftUI và UIKit.
* **Android:** ứng dụng Android native.

### Giấy phép

Dự án được phát hành theo [giấy phép MIT](LICENSE).
