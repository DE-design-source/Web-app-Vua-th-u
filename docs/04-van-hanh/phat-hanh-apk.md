# Phát hành APK Android (BuildMap)

App Android phát hành qua trang tải `https://map.vuathau.com.vn/tai-app` của backend Vua Thầu, không qua Play Store.

## Khóa ký

- Từ bản 1.0.9 (10/12/2026), bản release ký bằng khóa mới `buildmap-release.jks` (alias `buildmap`, CN=BuildMap, SHA-256 chứng chỉ `b7aa7bdb...7a8f05df`), tạo trên máy build hiện tại vì khóa của bản 1.0.8 bị mất. Người đã cài 1.0.8 phải gỡ app rồi cài 1.0.9.
- Bản 1.0.8 (08/12/2026) ký bằng khóa cũ `d0da2b57...f0024c`, đã mất, không dùng được nữa.
- Đường dẫn khóa và mật khẩu nằm trong `fe/android/key.properties` (không commit). Không có file này thì Gradle ký bằng khóa debug: chỉ dùng chạy thử, **không phát hành**.
- Bản 1.0.0 đến 1.0.6 ký bằng khóa debug của một máy khác, bản 1.0.7 ký bằng khóa debug của máy build hiện tại. Người đã cài các bản đó phải gỡ app rồi cài 1.0.8.
- Mất khóa thì không phát hành bản cập nhật đè được nữa: giữ bản sao `buildmap-release.jks` và `key.properties` ở nơi an toàn (ngoài máy build), không gửi qua chat.

## Firebase (18/12/2026)

App Android nhận tin ngầm FCM để máy chủ biết máy nào đã gỡ app (xem `POST /public/app-usage` trong `docs/02-ky-thuat/api-ctv.md`).

- Build cần `fe/android/app/google-services.json` (dự án Firebase `app-vuathau`, app `vn.dezon.buildmap`). File này không phải bí mật, thiếu thì build Android lỗi.
- Khóa service account (quyền gửi FCM) là bí mật: **không** nằm trong repo, không gửi qua chat. Bản giữ ở `D:/app/secrets/` trên máy build; trên máy chủ ở volume `vtnt_data` là `/data/fcm.json`, biến `FCM_CREDENTIALS=/data/fcm.json` trong `/opt/vuathau-nt/.env` (đã đặt).
- Máy chủ chỉ đọc khóa lúc khởi động; đọc không được thì log `Firebase: ... (tắt ping máy)` và chỉ tắt việc ping máy.
- Khóa bị lộ thì thay ngay:
  1. Firebase console → Project settings → Service accounts → Generate new private key; lưu vào `D:/app/secrets/`.
  2. Chép lên máy chủ: `scp <file mới>.json <máy chủ>:/tmp/fcm.json`, rồi trên máy chủ `docker cp /tmp/fcm.json vtnt-api:/data/fcm.json`, `rm /tmp/fcm.json`, `docker restart vtnt-api`.
  3. Xem log `vtnt-api` không có dòng `Firebase: ...`, rồi xóa khóa cũ trong Firebase console (cùng trang Service accounts → Manage service account permissions → Keys) và xóa file cũ ở `D:/app/secrets/`.

## Các bước

1. Kiểm tra `node .claude/hooks/validate.mjs` đạt.
2. Build, tăng số phiên bản so với bản mới nhất trên máy chủ:
   `flutter build apk --release --build-name 1.0.X --build-number N --dart-define=API_BASE_URL=https://map.vuathau.com.vn`
   (chạy trong `fe/`; `fe/pubspec.yaml` là file khóa, đổi số trong đó cần người duyệt).
3. Kiểm tra chữ ký: `apksigner verify --print-certs` phải ra SHA-256 `b7aa7bdb...`.
4. Chép lên máy chủ vào thư mục `app/` của volume `vtnt_data`, tên `buildmap-<phiên bản>-<versionCode>.apk`. Trang tải tự hiện bản có versionCode lớn nhất.
