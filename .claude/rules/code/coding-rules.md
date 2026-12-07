# Coding Rules

## Chung

- Tên biến, hàm, file: tiếng Anh. Giao diện, thông báo lỗi, tài liệu: tiếng Việt.
- Mỗi file một nhiệm vụ. File Dart tối đa 250 dòng.
- Không để code chết, `print`, `fmt.Println`, TODO không có người phụ trách.
- Thư viện phải có trong `.claude/hooks/config/allowed-deps.json`.

## FE: Dart

- `dart format` và `flutter analyze` sạch; không tắt luật bằng `// ignore`.
- Không dùng `dynamic` ngoài chỗ đọc JSON. Không dùng `!` khi có thể kiểm tra null hoặc so khớp mẫu.
- Ưu tiên `final`, `const`; trạng thái nhiều nhánh dùng `sealed class` và `switch` đủ nhánh.
- Không bỏ qua `Future`: `await`, hoặc `unawaited` khi cố ý. Không `catch` rồi im lặng.
- Tiền là `int` VND, không dùng `double`. Thời gian giữ UTC, chỉ đổi sang giờ địa phương khi hiển thị.

## FE: Flutter

- Import `package:material_ui/material_ui.dart`; không dùng `package:flutter/material.dart` (đã lỗi thời từ Flutter 3.47).
- Trạng thái của một widget dùng `setState`; trạng thái của màn hình dùng `ChangeNotifier` + `ListenableBuilder`. Không thêm thư viện quản lý trạng thái khi chưa được duyệt.
- Phụ thuộc truyền qua hàm dựng; không dùng biến toàn cục.
- Sau `await`, kiểm tra `mounted` trước khi dùng `context` hoặc `setState`.
- `dispose` mọi controller, `FocusNode`, `StreamSubscription`, `Timer`.
- `build` không gọi I/O, không tạo controller. Danh sách dài dùng `ListView.builder`.
- Tách widget thành class riêng, không dùng hàm trả về widget.
- Code phụ thuộc nền tảng phải chạy được trên cả Android, iOS và web hoặc có nhánh thay thế.

## BE

- Theo cách viết của `webVuathau/VuaThau/backend/` (README mục "Thêm một tính năng mới"): lỗi nghiệp vụ `fail(ErrInvalidInput, "câu báo")`, phản hồi qua `pkg/response`, quyền qua `role(handler, vai trò...)` trong router.
- `gofmt`, `go vet` sạch; tiền `int64` VND; SQL dùng tham số `$1`; không ghi mật khẩu, token, dữ liệu cá nhân vào log.
- Không đổi hành vi endpoint có sẵn; thêm trường mới thì app cũ vẫn chạy.

## Test

- FE: model, repository, controller có unit test; màn hình có widget test theo chữ và nhãn người dùng nhìn thấy. Không gọi mạng thật; thay repository bằng bản giả.
- BE: test theo cách của backend (`*_test.go`, test tích hợp trong `webVuathau/VuaThau/backend/tests/` chạy Postgres nhúng hoặc `TEST_DATABASE_URL` trỏ tới database dùng thử), không dùng `t.Skip`.
- Sửa lỗi thì phải thêm test tái hiện lỗi đó.
