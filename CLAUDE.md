# OpenBook — Claude entry point

Đọc `/Users/cuong/.agents/agent-rules.md`, sau đó đọc `AGENTS.md` cạnh file này.
`AGENTS.md` là nguồn ngữ cảnh dự án dùng chung cho mọi agent; không duy trì bản sao riêng ở đây.
Nếu thiếu file quy tắc chung, báo đường dẫn thiếu, không quét home để tìm file thay thế.

Workspace gốc là nhánh `master` chứa tài liệu/ảnh. `android/`, `ios/`, `web/` là các Git worktree
riêng; chỉ vào worktree được task cho phép, đọc hướng dẫn tại đó, kiểm tra Git status riêng.
Roadmap mobile dùng chung ở `docs/PLAN.md`; trạng thái code và kiểm chứng nằm trong `docs/`
của từng nền tảng. Android/iOS offline-first; web có kiến trúc và nhu cầu mạng riêng.

Khi task chỉ sửa tài liệu, không thay code app hoặc chạy phát hành. Khi task thay code, dùng
quy trình kiểm chứng của nền tảng và SimDeck cho emulator/simulator theo quy tắc chung.
Báo rõ phần đã kiểm chứng và phần chưa chạy; không suy ra trạng thái hiện tại từ checkpoint cũ.
