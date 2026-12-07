# Chạy backend Vua Thầu trên máy dev

App Flutter dùng chung backend `webVuathau/VuaThau/backend`. Trên máy dev chỉ chạy với database thử, không nối dịch vụ thật.

Quy tắc:

- Không tạo, không đọc file `.env` nào. Mọi biến môi trường khai rõ trong lệnh chạy (biến môi trường thắng `.env`).
- Khoá AI / Google / Lark / Drive / Inbox để TRỐNG.
- Chặn gọi ra ngoài bằng proxy giả `127.0.0.1:9` (máy chủ có tác vụ nền gọi dezon.vn, OpenStreetMap…).
- Không commit, không push, không deploy từ máy dev.

## 1. Database thử (Docker)

```bash
docker run -d --name buildmap-vt-dev \
  -e POSTGRES_USER=vuathau -e POSTGRES_PASSWORD=vuathau_dev_only -e POSTGRES_DB=vuathau_dev \
  -p 127.0.0.1:55432:5432 -v buildmap-vt-dev-data:/var/lib/postgresql/data \
  postgres:17-alpine
```

Đã tạo rồi thì chỉ cần `docker start buildmap-vt-dev`.

## 2. Biến môi trường

bash (Git Bash):

```bash
export APP_ENV=development PORT=8080
export DATABASE_URL='postgres://vuathau:vuathau_dev_only@127.0.0.1:55432/vuathau_dev?sslmode=disable'
export JWT_SECRET='buildmap_dev_only_jwt_secret_0123456789abcdef'
export DATA_DIR=./data
export CORS_ALLOWED_ORIGINS='http://localhost:5173,http://127.0.0.1:18081'
export REDIS_ADDR=127.0.0.1:1
export HTTP_PROXY=http://127.0.0.1:9 HTTPS_PROXY=http://127.0.0.1:9 NO_PROXY=127.0.0.1,localhost
export AUTH_RATE_LIMIT_BURST=50 AUTH_RATE_LIMIT_PER_MIN=60
```

PowerShell:

```powershell
$env:APP_ENV = 'development'; $env:PORT = '8080'
$env:DATABASE_URL = 'postgres://vuathau:vuathau_dev_only@127.0.0.1:55432/vuathau_dev?sslmode=disable'
$env:JWT_SECRET = 'buildmap_dev_only_jwt_secret_0123456789abcdef'
$env:DATA_DIR = './data'
$env:CORS_ALLOWED_ORIGINS = 'http://localhost:5173,http://127.0.0.1:18081'
$env:REDIS_ADDR = '127.0.0.1:1'
$env:HTTP_PROXY = 'http://127.0.0.1:9'; $env:HTTPS_PROXY = 'http://127.0.0.1:9'; $env:NO_PROXY = '127.0.0.1,localhost'
$env:AUTH_RATE_LIMIT_BURST = '50'; $env:AUTH_RATE_LIMIT_PER_MIN = '60'
```

- `DATA_DIR=./data` nằm trong `backend/data/`, đã có trong `.gitignore`.
- Không có Redis: `/health` báo `degraded`, phần còn lại chạy bình thường.
- Máy chủ nghe `:8080` trên mọi địa chỉ (không chọn được địa chỉ qua cấu hình). Đừng mở cổng này ra mạng ngoài.

## 3. Migration, tài khoản thử, chạy

Chạy trong `webVuathau/VuaThau/backend`, cùng cửa sổ đã đặt biến môi trường:

```bash
go run -buildvcs=false ./cmd/ntctl migrate
go run -buildvcs=false ./cmd/ntctl adduser admin  "Admin thử"  admin  admin_dev_123
go run -buildvcs=false ./cmd/ntctl adduser ketoan "Kế toán thử" ketoan ketoan_dev_123
go run -buildvcs=false ./cmd/api
```

`-buildvcs=false` cần vì thư mục git của repo khác chủ sở hữu (Go báo `error obtaining VCS status`).

CTV thử tạo qua API (hoặc bấm Đăng ký trong app):

```bash
curl -s -X POST http://127.0.0.1:8080/api/v1/auth/register \
  -H 'Content-Type: application/json' \
  -d '{"name":"CTV Thử","phone":"0900000001","role":"ctv"}'
```

| Tài khoản | Đăng nhập | Mật khẩu |
|---|---|---|
| Admin | `admin` | `admin_dev_123` |
| Kế toán | `ketoan` | `ketoan_dev_123` |
| CTV | SĐT `0900000001` (`/auth/phone`, không mật khẩu) | - |

## 4. Nối app Flutter

```bash
cd fe
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080   # máy ảo Android
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8080  # web, Windows
```

Điện thoại thật cùng Wi-Fi: dùng IP LAN của máy dev (`http://192.168.x.x:8080`).

## 5. Test backend

```bash
go vet -buildvcs=false ./...
TEST_DATABASE_URL='postgres://vuathau:vuathau_dev_only@127.0.0.1:55432/postgres?sslmode=disable' go test -buildvcs=false ./...
```

Test tự tạo database riêng (`vt_template` và mỗi test một database) trong container thử. Kết quả 2026-12-02: `go vet` sạch; `go test` 1 lỗi có sẵn, không liên quan app CTV: `TestNhaThauFormVaBaoCao` (`tests/nhathau_test.go:350`, "Nhật ký trước đây" rỗng — test dùng giờ chụp cứng `2026-11-01`, có thể đã ra ngoài khoảng ngày khi chạy).

## Dừng

Dừng máy chủ bằng Ctrl+C. Database: `docker stop buildmap-vt-dev` (dữ liệu còn trong volume `buildmap-vt-dev-data`).
