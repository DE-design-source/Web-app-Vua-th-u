# Quyền hạn của AI

## Thứ tự ưu tiên khi có mâu thuẫn

1. Yêu cầu trực tiếp của người dùng, trừ các mục "Cấm".
2. Các file trong `.claude/rules/`.
3. Code hiện có. Không tự viết source khi người dùng chưa yêu cầu.
4. Ảnh, ví dụ bên ngoài.

Nếu yêu cầu buộc phải phá quy tắc: dừng lại, nói rõ quy tắc nào và hỏi người dùng.

## Được làm

Code sản phẩm chỉ nằm trong `fe/lib/`, `fe/test/` và `webVuathau/VuaThau/backend/`:

- FE: thêm/sửa code trong `fe/lib/features`, `fe/lib/app`, `fe/lib/core` (trừ `fe/lib/core/theme`) và test tương ứng.
- FE: sửa hoặc thêm component trong `fe/lib/shared/ui` khi chưa có cái phù hợp, đúng danh mục trong `design/components.md`.
- BE: thêm endpoint hoặc trường mới trong `webVuathau/VuaThau/backend/` khi app cần mà backend chưa có; thêm migration mới. Không đổi hành vi endpoint có sẵn.

## Phải hỏi trước

- Thêm thư viện; đổi token; đổi cấu trúc thư mục, API đã công bố hoặc file trong `.claude/hooks/config/locked-paths.json`.
- Sửa `fe/android/`, `fe/ios/`, `fe/web/`: quyền thiết bị, mã ứng dụng, cấu hình build, khóa ký.
- Xóa dữ liệu, deploy, phát hành app, commit / push repo backend, hoặc gọi dịch vụ bên ngoài. Chạy backend thì chỉ với database dùng thử, không dùng `.env` thật.

## Cấm

- Sửa guard, hook, lint, test hoặc tài liệu để code vượt qua kiểm tra.
- Dùng `--no-verify`, hoặc tự đặt `ALLOW_GOVERNANCE_CHANGE`.
- FE: dùng `// ignore:`, `// ignore_for_file:`, `// dart format off`, `skip:`, `solo:`, `@Skip`.
- BE: dùng `//nolint`, `t.Skip`; đọc hoặc chép file `.env` của backend.
- Viết màu, font, spacing cứng; tự tạo button/table/dialog/form riêng trong feature.
- Sửa tay file sinh tự động (`app_tokens.dart`, `*.g.dart`, `GeneratedPluginRegistrant`).
- Sửa hoặc xóa migration đã commit.
- Commit `.env`, `key.properties`, `*.jks`, mật khẩu, token, khóa API.
