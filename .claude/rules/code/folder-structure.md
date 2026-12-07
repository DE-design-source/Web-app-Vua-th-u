# Folder Structure - BuildMap

> **Level:** MANDATORY.
> **Rule:** File mới phải đặt đúng vị trí dưới đây. Không tự chế layout riêng.

Gốc dự án chỉ gồm `fe/` (Flutter), `webVuathau/` (web + backend Vua Thầu), `docs/` và `.claude/`. Code FE chỉ nằm trong `fe/`, code BE chỉ nằm trong `webVuathau/VuaThau/backend/`. Thư mục tạo khi có chức năng đầu tiên cần tới, không tạo sẵn thư mục rỗng.

## Layout FE (Flutter)

```
fe/                              # dự án Flutter, chạy mọi lệnh flutter từ đây
lib/
├── main.dart                    # chỉ khởi động: runApp
├── app/                         # app.dart (MaterialApp), router, điều hướng, nối phụ thuộc
├── features/<feature>/          # 1 thư mục / 1 nghiệp vụ
│   ├── <tên>_model.dart         #   kiểu dữ liệu, fromJson / toJson
│   ├── <tên>_repository.dart    #   gọi API qua core/network
│   ├── <tên>_controller.dart    #   ChangeNotifier: trạng thái màn hình
│   ├── pages/<tên>_page.dart    #   màn hình
│   └── widgets/                 #   widget riêng của feature
├── shared/
│   ├── ui/                      # component dùng chung (design/components.md)
│   └── layout/                  # AppPage, AppShell
└── core/
    ├── theme/                   # app_tokens.dart (sinh tự động), app_theme.dart
    ├── config/                  # đọc --dart-define
    ├── network/                 # gọi HTTP, kiểu lỗi chung
    ├── session/                 # phiên đăng nhập, người dùng, cấu hình chung của app
    ├── device/                  # vị trí
    ├── navigation/              # tên route
    ├── storage/                 # lưu trên máy
    └── utils/                   # hàm thuần: định dạng số, tiền, ngày
test/                            # cùng cây thư mục với lib/, đuôi _test.dart
integration_test/                # luồng chính trên thiết bị (khi có)
assets/fonts/, assets/images/    # khai báo trong pubspec.yaml
android/, ios/, web/             # cấu hình nền tảng, hỏi trước khi sửa
```

Chiều phụ thuộc: `app` → `features` → `shared` → `core` (được nhảy cóc). Feature không import feature khác.

## BE (backend dùng chung)

BE là backend Vua Thầu dùng chung với web map.vuathau.com.vn: `webVuathau/VuaThau/backend/` (Go `net/http` + `pgx` + PostgreSQL, module `vuathau/backend`, repo git riêng). Cấu trúc, cách đặt tên và cách viết code BE theo đúng repo đó: `webVuathau/VuaThau/backend/README.md` (mục "Thêm một tính năng mới") và `webVuathau/VuaThau/backend/docs/nghiemthu-api.md`.

`docs/` ở gốc dự án là tài liệu cho người đọc, xem [docs-placement.md](../docs/docs-placement.md).

## Mã lỗi của guard

| Mã | Nghĩa |
|---|---|
| `ARCH-ROOT` | FE: file đặt ngoài `main.dart`, `app/`, `features/`, `shared/`, `core/` |
| `ARCH-LAYER` | FE: import ngược chiều |
| `ARCH-FEATURE` | FE: feature import feature khác |
| `ARCH-IO` | FE: `dart:io`, `http`, `dio` ngoài `core/network`, `core/storage` |
| `UI-IMPORT` | FE: dùng `package:flutter/material.dart` |
| `CODE-SIZE` | FE: file quá 250 dòng |
| `DEPS` | Thư viện chưa được duyệt |

## Đặt file mới ở đâu

| Việc | Vị trí |
|---|---|
| Màn hình mới | `fe/lib/features/<feature>/pages/` → thêm route trong `fe/lib/app/` |
| Widget dùng trong 1 feature | `fe/lib/features/<feature>/widgets/` |
| Widget dùng từ 2 feature trở lên | `fe/lib/shared/ui/` (bổ sung vào `design/components.md`) |
| Feature này cần mở màn hình của feature khác | gọi route do `fe/lib/app/` khai báo |
| Feature này cần dữ liệu của feature khác | khai báo interface ở `fe/lib/core/`, nối trong `fe/lib/app/` |
| Hàm thuần dùng chung FE | `fe/lib/core/utils/` |
| Màu, font, spacing | `.claude/hooks/config/tokens.json`, rồi chạy `build-tokens.mjs` |
| Font, ảnh | `fe/assets/`, khai báo trong `fe/pubspec.yaml` (hỏi trước) |
| API mới cho app | `webVuathau/VuaThau/backend/`: model → repository → service → handler → route trong `internal/router/router.go` (theo README của backend) |
| Thêm bảng, cột | file mới `webVuathau/VuaThau/backend/migrations/0XX_ten.sql` (số tiếp theo, idempotent) |
| Hợp đồng API app dùng | `docs/02-ky-thuat/api-ctv.md` |
| Test | FE: `fe/test/` cùng đường dẫn với file được test; BE: `*_test.go` cạnh code |
| Tài liệu | `docs/<nhóm>/` |

## Anti-patterns

- FE gọi mạng hoặc đọc file trong page, widget, controller; đặt nghiệp vụ trong `build`.
- FE gom thư mục theo loại ở gốc `fe/lib/`: `screens/`, `widgets/`, `models/`, `services/`.
- Đổi hoặc xoá trường JSON của endpoint backend có sẵn (web và app Android thật đang dùng).
- Sửa tay `app_tokens.dart` hoặc file sinh tự động; sửa migration đã commit.
- Đặt code Go ngoài `webVuathau/VuaThau/backend/` hoặc code Dart ngoài `fe/`.
