# Phát hành APK Android (BuildMap)

App Android phát hành qua trang tải `https://map.vuathau.com.vn/tai-app` của backend Vua Thầu, không qua Play Store.

## Khóa ký

- Từ bản 1.0.9 (10/12/2026), bản release ký bằng khóa mới `buildmap-release.jks` (alias `buildmap`, CN=BuildMap, SHA-256 chứng chỉ `b7aa7bdb...7a8f05df`), tạo trên máy build hiện tại vì khóa của bản 1.0.8 bị mất. Người đã cài 1.0.8 phải gỡ app rồi cài 1.0.9.
- Bản 1.0.8 (08/12/2026) ký bằng khóa cũ `d0da2b57...f0024c`, đã mất, không dùng được nữa.
- Đường dẫn khóa và mật khẩu nằm trong `fe/android/key.properties` (không commit). Không có file này thì Gradle ký bằng khóa debug: chỉ dùng chạy thử, **không phát hành**.
- Bản 1.0.0 đến 1.0.6 ký bằng khóa debug của một máy khác, bản 1.0.7 ký bằng khóa debug của máy build hiện tại. Người đã cài các bản đó phải gỡ app rồi cài 1.0.8.
- Mất khóa thì không phát hành bản cập nhật đè được nữa: giữ bản sao `buildmap-release.jks` và `key.properties` ở nơi an toàn (ngoài máy build), không gửi qua chat.

## Các bước

1. Kiểm tra `node .claude/hooks/validate.mjs` đạt.
2. Build, tăng số phiên bản so với bản mới nhất trên máy chủ:
   `flutter build apk --release --build-name 1.0.X --build-number N --dart-define=API_BASE_URL=https://map.vuathau.com.vn`
   (chạy trong `fe/`; `fe/pubspec.yaml` là file khóa, đổi số trong đó cần người duyệt).
3. Kiểm tra chữ ký: `apksigner verify --print-certs` phải ra SHA-256 `b7aa7bdb...`.
4. Chép lên máy chủ vào thư mục `app/` của volume `vtnt_data`, tên `buildmap-<phiên bản>-<versionCode>.apk`. Trang tải tự hiện bản có versionCode lớn nhất.
