# UI Rules

1. Mọi màn hình dùng `AppPage(title: ...)`; thứ tự: `AppStatBar` (nếu có số liệu) → thanh tìm/lọc → nội dung.
2. Mỗi màn hình chỉ một nút `primary`, đặt trong tầm ngón cái. Nút phá hủy dùng `danger` và phải qua `AppConfirmDialog`.
3. Mọi danh sách phải có đủ: đang tải, lỗi kèm nút thử lại, rỗng, không tìm thấy, có dữ liệu. Danh sách từ máy chủ có kéo để tải lại.
4. Biểu mẫu: lỗi hiện ngay dưới ô nhập; nút Lưu khóa khi đang gửi; bàn phím đúng loại dữ liệu và không che ô nhập; thoát khi chưa lưu phải hỏi lại.
5. Số và tiền căn phải, định dạng bằng hàm trong `fe/lib/core/utils`. Giá dùng màu `price`.
6. Nút chỉ có icon phải có `tooltip`/nhãn nói rõ đối tượng, ví dụ "Sửa dự án A". Vùng chạm tối thiểu 48.
7. Không tràn ở bề rộng 360 và khi tăng cỡ chữ hệ thống lên 1.3; nội dung nằm trong `SafeArea`; xoay ngang không vỡ.
8. Phải đúng ở cả giao diện sáng và tối.
9. Quyền thiết bị (vị trí, máy ảnh...) chỉ xin khi dùng tới, có giải thích và có đường đi khi bị từ chối.
10. Người dùng gửi ảnh mẫu màu khác: giữ bố cục trong ảnh, thay màu và font bằng token. Muốn đổi màu thật thì phải đổi token sau khi người dùng duyệt.
