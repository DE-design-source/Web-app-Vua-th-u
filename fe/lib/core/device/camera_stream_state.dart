/// Tình trạng luồng hình của máy ảnh trên web (xem `cameraStreamState`).
enum CameraStream {
  /// Không xem được (không phải web, khung ngắm chưa gắn vào trang).
  unknown,

  /// Đang có hình.
  live,

  /// Trình duyệt tạm tắt hình (máy nóng, cuộc gọi...); có thể tự có lại.
  muted,

  /// Luồng đã ngắt hẳn: khung ngắm đen cho tới khi mở lại máy ảnh.
  dead,
}
