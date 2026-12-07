---
name: validate
description: Chạy toàn bộ kiểm tra của dự án và sửa lỗi vi phạm. Dùng trước khi báo hoàn thành hoặc khi người dùng muốn kiểm tra code.
---

1. Chạy `node .claude/hooks/validate.mjs`.
2. Bước nào lỗi thì sửa nguyên nhân trong code. Không sửa guard, lint, test hay tài liệu để cho qua.
3. Lỗi `LOCKED` trên file đã được người dùng yêu cầu sửa: dừng lại và nhờ người dùng tự duyệt.
4. Chạy lại tới khi đạt, rồi báo số bước đạt. Nếu không đạt được, báo nguyên văn lỗi.
