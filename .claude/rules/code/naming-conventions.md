# Naming Conventions - BuildMap

## Ngôn ngữ

- Tên trong code và database: tiếng Anh. Chữ hiển thị và chú thích: tiếng Việt có dấu.
- Một khái niệm nghiệp vụ chỉ có một tên tiếng Anh trong FE (hồ sơ = `dossier`, ứng với `houses` của máy chủ).

## FE: Dart

| Thứ | Quy ước | Ví dụ |
|---|---|---|
| File, thư mục | `snake_case` | `project_page.dart`, `core/network/` |
| Feature | danh từ tiếng Anh số ít | `features/project/` |
| Class, enum, typedef, extension | `PascalCase` | `ProjectModel` |
| Biến, hàm, tham số, hằng | `camelCase` | `loadProjects`, `maxPageSize` |
| Thành viên riêng | tiền tố `_` | `_isSaving` |
| Boolean | `is` / `has` / `can` | `isLoading`, `hasError` |
| Hàm xử lý sự kiện | `_on<Việc>`; tham số callback `on<Việc>` | `_onSave`, `onChanged` |
| Import trong app | `package:buildmap/...` | `package:buildmap/shared/ui/app_button.dart` |

| Vai trò | File | Class |
|---|---|---|
| Màn hình | `pages/<tên>_page.dart` | `<Tên>Page` |
| Model | `<tên>_model.dart` | `<Tên>Model` |
| Repository | `<tên>_repository.dart` | `<Tên>Repository` |
| Bản giả trong test | `fake_<tên>_repository.dart` | `Fake<Tên>Repository` |
| Controller | `<tên>_controller.dart` | `<Tên>Controller` |
| Component dùng chung | `app_<tên>.dart` | `App<Tên>` |
| Test | `<file>_test.dart` | - |

Route trong app: kebab-case tiếng Anh, danh từ số nhiều (`/projects/:id`). `--dart-define`: `UPPER_SNAKE_CASE` (`API_BASE_URL`). Asset: `snake_case`. Mã ứng dụng `vn.dezon.buildmap` không đổi.

## BE

Theo quy ước đang dùng trong `webVuathau/VuaThau/backend/`: JSON `snake_case`, trạng thái hồ sơ tiếng Việt không dấu (`nhap`, `tra_lai`, `cho_duyet`, `tu_choi`, `da_duyet`, `da_chi`), migration `migrations/0XX_ten.sql`. FE đổi sang `camelCase` trong `fromJson`, không truyền tên trường của máy chủ ra ngoài model.

## Đường dẫn và tài liệu

- REST: theo backend dùng chung, gốc `/api/v1` (ví dụ `/api/v1/houses/{id}`, `/api/v1/ctv/home`).
- File trong `docs/`: kebab-case không dấu (xem [docs-placement.md](../docs/docs-placement.md)).
