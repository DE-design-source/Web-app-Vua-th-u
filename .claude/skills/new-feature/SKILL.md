---
name: new-feature
description: Xây một chức năng/module mới đúng kiến trúc và Design System của BuildMap (FE Flutter, BE là backend Vua Thầu dùng chung). Dùng khi người dùng yêu cầu thêm màn hình, module, CRUD hoặc API mới.
---

1. **Hiểu yêu cầu:** dữ liệu, thao tác, màn hình; cần FE, BE hay cả hai. Đọc `docs/03-san-pham/flows/` nếu đã có. Chỉ hỏi khi thiếu thông tin làm thay đổi thiết kế.
2. **Đọc:** `README.md` của thư mục liên quan và feature/module tương tự đã có.
3. **BE (chỉ khi backend chưa có):** theo README của `webVuathau/VuaThau/backend/`: migration → model → repository → service → handler → route trong `internal/router/router.go` → test; cập nhật `docs/02-ky-thuat/api-ctv.md`.
4. **FE dữ liệu:** `<tên>_model.dart` → `<tên>_repository.dart` (gọi qua `fe/lib/core/network`), kèm test. Tên trường khớp JSON của BE.
5. **FE trạng thái:** `<tên>_controller.dart` (`ChangeNotifier`) với đủ trạng thái đang tải, lỗi, rỗng, có dữ liệu, kèm test.
6. **FE giao diện:** `pages/<tên>_page.dart` và `widgets/` chỉ dùng component trong `fe/lib/shared/ui`, kèm widget test; thêm route và mục điều hướng trong `fe/lib/app/`.
7. **Kiểm tra:** chạy `node .claude/hooks/validate.mjs`, sửa tới khi đạt hết.
8. **Báo cáo:** file đã thêm/sửa, cách dùng, kết quả validate.
