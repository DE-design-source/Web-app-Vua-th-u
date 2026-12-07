# CLAUDE.md

BuildMap gồm hai phần:

- **FE: Flutter** (gói `buildmap`, mã ứng dụng `vn.dezon.buildmap`), chạy Android, iOS, web. Flutter 3.50, Dart 3.14, giao diện dùng `package:material_ui`. Nằm trong `fe/`. Hiện có phần cộng tác viên (CTV).
- **BE: backend Vua Thầu dùng chung** (Go net/http + PostgreSQL) ở `webVuathau/VuaThau/backend/`, cùng với web Vua Thầu Map. App CTV gọi API của nó; hợp đồng app dùng: `docs/02-ky-thuat/api-ctv.md`.

Claude Code tự nạp mọi file trong `.claude/rules/`:

- `agent/` — quyền hạn, quy trình làm việc
- `code/` — cách viết code, cấu trúc thư mục, đặt tên, API
- `design/` — màu, font, giao diện, component dùng chung
- `docs/` — nơi đặt tài liệu, roadmap

Cách ghi đường dẫn: mọi đường dẫn tính từ gốc dự án (thư mục chứa `.claude/`, `fe/`, `webVuathau/`).

Gốc dự án chỉ gồm `fe/`, `webVuathau/`, `docs/` và `.claude/`. Code FE chỉ nằm trong `fe/` (`fe/lib/`, `fe/test/`); code BE chỉ nằm trong `webVuathau/VuaThau/backend/` và theo quy ước của repo đó. Backend đang chạy thật cho web và app Android Vua Thầu: không đổi hành vi endpoint có sẵn, không commit, push, deploy khi người dùng chưa yêu cầu. `fe/android/`, `fe/ios/`, `fe/web/` chỉ sửa khi cần cấu hình nền tảng.

Lệnh: `/architecture`, `/business-flow`, `/check`. Skill: `new-feature`, `validate`.

Ảnh người dùng gửi chỉ để tham khảo bố cục; màu, font, spacing, component luôn theo `.claude/rules/design/`.
