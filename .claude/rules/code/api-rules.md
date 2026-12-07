# API & Database Rules

## Hợp đồng API (FE Flutter ↔ backend Vua Thầu)

BE là backend Vua Thầu dùng chung với web map.vuathau.com.vn: `webVuathau/VuaThau/backend/` (Go `net/http` + `pgx` + PostgreSQL, module `vuathau/backend`, repo git riêng). Cấu trúc, cách đặt tên và cách viết code BE theo đúng repo đó: `webVuathau/VuaThau/backend/README.md` (mục "Thêm một tính năng mới") và `webVuathau/VuaThau/backend/docs/nghiemthu-api.md`.

- Gốc `/api/v1`, JSON `snake_case`. Thành công `{ "success": true, "data": ... }`; lỗi `{ "success": false, "error": "câu báo tiếng Việt" }` (không có mã lỗi riêng, không có `fields`).
- Mã HTTP: 400 dữ liệu sai, 401 chưa đăng nhập / hết phiên, 403 không có quyền hoặc tài khoản khoá, 404 không thấy, 409 trùng, 429 thử quá nhiều lần, 500 lỗi hệ thống.
- Thời gian `*_at` là RFC 3339 giờ Việt Nam; `exif_time` của ảnh là `YYYY-MM-DD HH:MM`. Tiền là số nguyên VND.
- Chi tiết từng endpoint app dùng: `docs/02-ky-thuat/api-ctv.md`. Không đổi hoặc xoá trường đã có; chỉ thêm mới.

## FE: Flutter

- Chỉ `fe/lib/core/network/` được gọi HTTP. Feature gọi qua repository; page, widget và controller không gọi trực tiếp.
- Địa chỉ máy chủ lấy từ `--dart-define=API_BASE_URL=...`, đọc bằng `String.fromEnvironment` ở một nơi trong `core/`. Không viết cứng.
- Không đặt khóa bí mật trong app hay `--dart-define`: người dùng có thể lấy ra từ file cài đặt. Khóa nằm ở BE.
- Luôn có thời gian chờ. Lỗi mạng, hết giờ và `error` của BE đổi thành một kiểu lỗi chung của `core/network`; lỗi theo ô lấy từ `checklist` / `bad_fields` của hồ sơ.
- 401: xóa phiên và đưa về đăng nhập. Không tự gửi lại thao tác ghi khi chưa rõ lần trước đã thành công hay chưa.
- JSON chuyển thành model trong `fromJson`, kiểm tra kiểu ngay tại đó; bỏ qua trường lạ. Không truyền `Map<String, dynamic>` ra khỏi repository.
- Chỉ `fe/lib/core/storage/` được đọc/ghi bộ nhớ máy. Token đăng nhập lưu bằng kho bảo mật của hệ điều hành (cần thư viện thì hỏi trước).
