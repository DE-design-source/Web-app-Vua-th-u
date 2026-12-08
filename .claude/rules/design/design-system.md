# Design System

Áp dụng cho FE Flutter. Nguồn duy nhất: `.claude/hooks/config/tokens.json` → `node .claude/hooks/config/build-tokens.mjs` → `fe/lib/core/theme/app_tokens.dart` (không sửa tay).
`fe/lib/core/theme/app_theme.dart` dựng `ThemeData` sáng và tối từ token.

**Màu, font theo file thiết kế "Vua Thầu Map – Bản đồ công trình"** (21 màn, người dùng duyệt đổi 2026-12-08; trước đó theo CSS của map.vuathau.com.vn).

## Màu (sáng / tối): `AppColors.of(context).<tên>`

| Token | Sáng | Tối | Dùng cho |
| --- | --- | --- | --- |
| `bg` | #F7F9FC | #0B1220 | Nền trang |
| `surface` | #FFFFFF | #131C2B | Card, thanh điều hướng |
| `surfaceAlt` | #F1F5F9 | #1A2436 | Nền phụ, ô trống |
| `border` | #E3E8F0 | #243047 | Đường viền |
| `borderStrong` | #D5DDE8 | #2E3B55 | Viền nút phụ, chip |
| `field` | #94A3B8 | #4B5A75 | Viền ô nhập |
| `text` | #0B2340 | #E8EEF7 | Chữ chính, tiêu đề |
| `textMuted` | #64748B | #A3B1C6 | Chữ phụ, nhãn |
| `textSubtle` | #94A3B8 | #7A879C | Gợi ý trong ô nhập; tương phản thấp, không dùng cho nội dung |
| `link` | #0A4BB5 | #8DB4FF | Link |
| `primary` | #0A4BB5 | #3B82F6 | Nút chính, focus |
| `primaryStrong` | #06307A | #2563EB | Nút chính khi nhấn |
| `primaryTint` | #EAF1FC | #14213A | Nền ô icon |
| `onPrimary` | #FFFFFF | #FFFFFF | Chữ trên nút chính |
| `brand` | #102C5E | #102C5E | AppBar, dải số liệu |
| `brandSoft` | #1B3F94 | #1B3F94 | Đầu sáng của nền chuyển màu |
| `brandStrong` | #0B2340 | #0B2340 | Đầu tối của nền chuyển màu |
| `brandLine` | #FFFFFF0A | #FFFFFF0A | Kẻ ô trên nền xanh đậm |
| `onBrand` | #FFFFFF | #FFFFFF | Chữ trên nền xanh đậm |
| `onBrandMuted` | #C9D4E5 | #C9D4E5 | Chữ phụ trên nền xanh đậm |
| `accent` | #FFB81C | #FFB81C | Nút nổi, thẻ đang chọn |
| `accentTint` | #FFF4D6 | #2E2610 | Nền thẻ, tab đang chọn |
| `onAccent` | #0B2340 | #0B2340 | Chữ trên nền vàng |
| `warning` | #B7791F | #F0A64A | Cảnh báo, đang chờ |
| `warningTint` | #FFF4D6 | #2E2110 | Nền cảnh báo |
| `danger` | #DC2626 | #FF8A73 | Lỗi, xóa |
| `dangerTint` | #FEF2F2 | #331814 | Nền lỗi |
| `success` | #16A34A | #4CC96A | Thành công, tiền nhận |
| `successTint` | #E8F6EE | #12291A | Nền thành công |
| `info` | #0A4BB5 | #8DB4FF | Đã nhận tiền, thông tin |
| `infoTint` | #EAF1FC | #14213A | Nền thông tin |
| `pinMine` | #1A56DB | #1A56DB | Ghim công trình của tôi |
| `pinRecent` | #FFB81C | #FFB81C | Ghim đã có người chụp |
| `pinStale` | #22C55E | #22C55E | Ghim chụp lại được |
| `overlay` | #0B234073 | #00000099 | Lớp phủ |
| `media` | #000000 | #000000 | Nền xem ảnh, video toàn màn hình |

## Font: `AppFont`

- **Manrope** duy nhất (file biến thiên `Manrope-Variable.ttf`, có tiếng Việt). Đặt trong `fe/assets/fonts/` và khai báo ở `fe/pubspec.yaml` với `family: Manrope`; không tải font qua mạng khi app chạy.
- Cỡ: `xs` 12 · `sm` 13 · `md` 14 (mặc định) · `lg` 16 · `xl` 20 · `xxl` 26. Phải co giãn theo cỡ chữ của hệ điều hành.
- Độ đậm: `regular` 500 (mặc định) · `medium` 600 · `semibold` 700 (nút, nhãn) · `bold` 800 (tiêu đề).
- Giãn dòng: `lineTight` 1.25 · `lineNormal` 1.5.

## Spacing, bo góc, đổ bóng, kích thước

- `AppSpace.s1/s2/s3/s4/s5/s6/s8/s12` = 4/8/12/16/20/24/32/48. Không dùng giá trị khác cho margin, padding, khoảng cách.
- `AppRadius`: `sm` 8 · `md` 12 (nút, ô nhập) · `lg` 16 (card, dialog) · `xl` 20 (thẻ lớn, đầu trang) · `full`.
- `AppShadow`: `sm`, `lg` (dialog, menu).
- `AppSize`: `control` 52 (chiều cao nút, ô nhập) · `controlSm` 40 · `header` 56 · `thumb` 84 (ảnh nhỏ) · `icon` 20 · `iconLg` 40 · `grid` 32. Vùng chạm tối thiểu 48.
- `AppMotion.fast` 140 ms.

Component dùng chung: xem `components.md`.

## Mã lỗi của guard

`DS-COLOR` màu viết cứng · `DS-SCALE` spacing/bo góc ngoài token · `DS-FONT` font ngoài token · `DS-FEATURE` dùng widget trang trí gốc trong `app/`, `features/` · `DS-SYNC` app_tokens.dart lệch với tokens.json.
