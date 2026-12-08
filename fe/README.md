# BuildMap FE (Flutter)

App cộng tác viên Vua Thầu Map: chụp công trình, gửi duyệt, xem bản đồ, thu nhập. Gọi API của `../be`, hợp đồng ở `../docs/02-ky-thuat/api-ctv.md`.

## Chạy

Chạy BE trước (xem `../be/README.md`), rồi trong thư mục `fe/`:

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080     # máy ảo Android
flutter run --dart-define=API_BASE_URL=http://<IP-máy-tính>:8080 # điện thoại thật cùng mạng
flutter run -d chrome --web-port 5173 --dart-define=API_BASE_URL=http://localhost:8080
```

Bản web: thêm nguồn (`http://localhost:5173`) vào `CORS_ORIGINS` của BE.

| `--dart-define` | Việc |
| --- | --- |
| `API_BASE_URL` | Địa chỉ BE, mặc định `http://localhost:8080`. Bản phát hành phải là HTTPS |
| `MAP_TILE_URL` | Máy chủ ô bản đồ, mặc định Vietmap qua máy chủ API (`/tiles/vn/...`, khóa nằm ở máy chủ; Vietmap lỗi thì máy chủ trả ô OpenStreetMap) |

## Kiểm tra

`node .claude/hooks/validate.mjs` tại gốc dự án.
