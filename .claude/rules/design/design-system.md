# Design System

Áp dụng cho FE Flutter. Nguồn duy nhất: `.claude/hooks/config/tokens.json` → `node .claude/hooks/config/build-tokens.mjs` → `fe/lib/core/theme/app_tokens.dart` (không sửa tay).
`fe/lib/core/theme/app_theme.dart` dựng `ThemeData` sáng và tối từ token.

**Màu, font theo app Vua Thầu Map** (https://map.vuathau.com.vn/, lấy từ CSS của trang ngày 2026-12-01, người dùng duyệt 2026-12-01). Chỉ lấy giao diện; dữ liệu riêng.

## Màu (sáng / tối): `AppColors.of(context).<tên>`

| Token | Sáng | Tối | Dùng cho |
| --- | --- | --- | --- |
| `bg` | #FFFFFF | #0F1115 | Nền trang |
| `surface` | #FFFFFF | #17191E | Card, thanh điều hướng |
| `surfaceAlt` | #F7F7F7 | #1E2127 | Nền phụ, ô trống |
| `border` | #EBEBEB | #2A2D33 | Đường viền |
| `borderStrong` | #DDDDDD | #353840 | Viền nút phụ, chip |
| `field` | #B0B0B0 | #4A4E57 | Viền ô nhập |
| `text` | #222222 | #ECECEC | Chữ chính, tiêu đề |
| `textMuted` | #6A6A6A | #A3A3A3 | Chữ phụ, nhãn |
| `textSubtle` | #8A8A8A | #7D7D7D | Gợi ý trong ô nhập; tương phản thấp, không dùng cho nội dung |
| `link` | #222222 | #ECECEC | Link |
| `primary` | #1D6FF2 | #1D6FF2 | Nút chính, focus |
| `primaryStrong` | #1554C9 | #1554C9 | Nút chính khi nhấn |
| `primaryTint` | #EAF1FE | #14213A | Nền ô icon |
| `onPrimary` | #FFFFFF | #FFFFFF | Chữ trên nút chính |
| `brand` | #002463 | #002463 | AppBar, dải số liệu |
| `brandSoft` | #003A8C | #003A8C | Đầu sáng của nền chuyển màu |
| `brandStrong` | #001A4D | #001A4D | Đầu tối của nền chuyển màu |
| `brandLine` | #FFFFFF0A | #FFFFFF0A | Kẻ ô trên nền xanh đậm |
| `onBrand` | #FFFFFF | #FFFFFF | Chữ trên nền xanh đậm |
| `onBrandMuted` | #C9D3E3 | #C9D3E3 | Chữ phụ trên nền xanh đậm |
| `accent` | #F5B70A | #F5B70A | Nút nổi, thẻ đang chọn |
| `accentTint` | #FFF8E1 | #2E2610 | Nền thẻ, tab đang chọn |
| `onAccent` | #002463 | #002463 | Chữ trên nền vàng |
| `warning` | #B4690E | #F0A64A | Cảnh báo, đang chờ |
| `warningTint` | #FFF4E5 | #2E2110 | Nền cảnh báo |
| `danger` | #C13515 | #FF8A73 | Lỗi, xóa |
| `dangerTint` | #FFF0EE | #331814 | Nền lỗi |
| `success` | #008A05 | #4CC96A | Thành công, tiền nhận |
| `successTint` | #E8F5E9 | #12291A | Nền thành công |
| `info` | #0B3D91 | #8DB4FF | Đã nhận tiền, thông tin |
| `infoTint` | #EAF1FE | #14213A | Nền thông tin |
| `pinMine` | #1A56DB | #1A56DB | Ghim công trình của tôi |
| `pinRecent` | #F5B301 | #F5B301 | Ghim đã có người chụp |
| `pinStale` | #22C55E | #22C55E | Ghim chụp lại được |
| `overlay` | #00000073 | #00000099 | Lớp phủ |
| `media` | #000000 | #000000 | Nền xem ảnh, video toàn màn hình |

## Font: `AppFont`

- **Be Vietnam Pro** duy nhất, 4 độ đậm 400/500/600/700. Đặt file trong `fe/assets/fonts/` và khai báo ở `fe/pubspec.yaml` với `family: Be Vietnam Pro`; không tải font qua mạng khi app chạy.
- Cỡ: `xs` 12 · `sm` 13 · `md` 14 (mặc định) · `lg` 16 · `xl` 20 · `xxl` 26. Phải co giãn theo cỡ chữ của hệ điều hành.
- Độ đậm: `regular` 400 (mặc định) · `medium` 500 · `semibold` 600 (nút, nhãn) · `bold` 700 (tiêu đề).
- Giãn dòng: `lineTight` 1.25 · `lineNormal` 1.5.

## Spacing, bo góc, đổ bóng, kích thước

- `AppSpace.s1/s2/s3/s4/s5/s6/s8/s12` = 4/8/12/16/20/24/32/48. Không dùng giá trị khác cho margin, padding, khoảng cách.
- `AppRadius`: `sm` 6 · `md` 8 (nút, ô nhập) · `lg` 12 (card, dialog) · `xl` 16 · `full`.
- `AppShadow`: `sm`, `lg` (dialog, menu).
- `AppSize`: `control` 48 (chiều cao nút, ô nhập) · `controlSm` 40 · `header` 56 · `thumb` 84 (ảnh nhỏ) · `icon` 20 · `iconLg` 40 · `grid` 32. Vùng chạm tối thiểu 48.
- `AppMotion.fast` 140 ms.

Component dùng chung: xem `components.md`.

## Mã lỗi của guard

`DS-COLOR` màu viết cứng · `DS-SCALE` spacing/bo góc ngoài token · `DS-FONT` font ngoài token · `DS-FEATURE` dùng widget trang trí gốc trong `app/`, `features/` · `DS-SYNC` app_tokens.dart lệch với tokens.json.
