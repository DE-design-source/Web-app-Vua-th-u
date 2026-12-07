# Quy trình làm việc

Áp dụng cho mọi thay đổi code FE và BE:

1. Đọc quy tắc liên quan, `README.md` của thư mục sắp sửa và feature/module tương tự đã có.
2. Tìm component, hàm, API đã có trước khi viết mới.
3. Làm đúng phạm vi yêu cầu; không refactor lan sang chỗ khác.
4. Đổi API thì sửa BE trước, rồi model và repository của FE trong cùng lượt.
5. Viết test cho hành vi mới.
6. Chạy `node .claude/hooks/validate.mjs`. Chỉ báo "xong" khi tất cả các bước đạt; nếu chưa đạt thì báo nguyên văn lỗi.

Làm chức năng mới thì dùng skill `new-feature`. Hook báo lỗi thì sửa code, không sửa hook.
