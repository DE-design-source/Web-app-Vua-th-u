# Shared Components

Danh mục chuẩn của `fe/lib/shared`. Dùng đúng tên dưới đây, không tạo loại trùng chức năng.

| Nhu cầu | Component | File trong `fe/lib/shared` |
| --- | --- | --- |
| Nút | `AppButton` (primary, accent, brand, secondary, danger, ghost), `AppIconButton`, `AppFloatingButton`, `AppLinkButton` (chữ gạch chân) | `ui/app_button.dart` |
| Biểu mẫu | `AppTextField`, `AppSelectField`, `AppChoiceList` (chọn một, dạng ô có nút tròn), `AppFieldFrame` | `ui/app_fields.dart` |
| Danh sách, lọc, số liệu | `AppListTile`, `AppFilterChip` (có `count`, `dot`), `AppStatBar` | `ui/app_list.dart` |
| Tiền CTV | `AppMoneyCard`, `AppCellGrid`, `AppCell` | `ui/app_money_card.dart` |
| Tiến độ | `AppSegmentBar` | `ui/app_progress.dart` |
| Khu vực | `AppSectionHeader`, `AppExpandTile`, `AppCallout` | `ui/app_section.dart` |
| Nhãn, ảnh đại diện | `AppPill` (có `onPhoto`, `solid`), `AppAvatar` | `ui/app_pill.dart` |
| Hộp thoại | `showAppConfirmDialog`, `showAppDialog` (hộp giữa màn, nút X), `showAppBottomSheet` | `ui/app_dialog.dart` |
| Thẻ, ô icon | `AppCard`, `AppIconBox` (có `highlighted`, `warm`) | `ui/app_card.dart` |
| Thẻ ảnh bìa | `AppCoverCard` (ảnh 16:10 hoặc `aspectRatio`, nhãn ở góc, `bottomRight`, `framed`) | `ui/app_home_cover_card.dart` |
| Ảnh, video hồ sơ | `AppPhotoMosaic`, `AppNumberedPhotoTile`, `AppVideoTile`, `AppCornerAction` | `ui/app_detail_photo.dart`, `ui/app_detail_media.dart` |
| Các bước | `AppStageTrack` (mốc thi công), `AppStepList`, `AppStepItem`, `AppStepDot` (tiến trình duyệt) | `ui/app_detail_steps.dart` |
| Bản đồ | `AppMapSearchBar`, `AppMapRoundButton`, `AppMapAttribution` | `ui/app_map_controls.dart` |
| Chữ | `AppText`, `AppTone`, `toneColor` | `ui/app_text.dart` |
| Phản hồi | `AppBadge`, `AppAlert`, `AppLoading`, `AppEmptyState` (có `.error`, `boxed`, `actionIcon`), `showAppSnackBar` (có `tone`: `AppNoticeTone.info/success/error`), `showAppSuccess`, `showAppError` (mọi thao tác báo kết quả bằng các hàm này) | `ui/app_feedback.dart` |
| Câu báo nổi | `AppNoticeHost` (đặt ở `MaterialApp.builder`, câu báo hiện ở mép trên, nổi trên trang, hộp thoại, thanh tab, bàn phím), `AppNoticeBanner` | `ui/app_notice.dart` |
| Ảnh | `AppPhoto`, `AppPhotoTile`, `AppPhotoSource` | `ui/app_photo.dart` |
| In chữ xác thực vào ảnh chụp | `stampAppPhoto`, `newAppStampCode`, `AppStampBrand` (tên / logo nhà thầu in trên ảnh) | `ui/app_photo_stamp.dart`, `ui/app_photo_brand_stamp.dart` |
| Máy ảnh | `AppCameraGrid` (lưới chia ba trên khung ngắm), `AppCameraStamp` + `AppCameraBrandName` (dòng giờ, vị trí trên khung ngắm) và các phần `AppCamera*` | `ui/app_camera_grid.dart`, `ui/app_camera_*.dart` |
| Thương hiệu | `AppLogo`, `AppBrandBackground` | `ui/app_brand.dart` |
| Icon | `AppIcons` | `ui/app_icons.dart` |
| Khung trang | `AppPage` (có `band`: thẻ đầu đè lên dải xanh), `AppCoverPage` + `AppCoverButton` (đầu trang là ảnh bìa tràn viền), `AppShell` (2 hoặc 4 tab + nút tròn giữa), `AppLoginFrame`, `AppViewerFrame` + `showAppViewer` (xem ảnh toàn màn hình) | `layout/` |

- Feature chỉ dùng component trong danh mục và widget bố cục của Flutter (`Row`, `Column`, `Padding`, `Expanded`...); không tự tạo button, bảng, dialog, form.
- Thiếu component: thêm vào `fe/lib/shared/ui` và bổ sung vào bảng này sau khi người dùng duyệt.
- Chỉ `fe/lib/shared` được dùng trực tiếp `FilledButton`, `TextField`, `Card`, `AlertDialog`, `BoxDecoration`, `TextStyle`, `Scaffold`, `AppBar`...
