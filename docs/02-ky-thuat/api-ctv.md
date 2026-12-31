# API cộng tác viên (CTV) — backend Vua Thầu dùng chung

App Flutter (`fe/`) gọi backend thật của Vua Thầu: `webVuathau/VuaThau/backend` (Go `net/http`, module `vuathau/backend`), cùng backend với web map.vuathau.com.vn và app Android CTV đang chạy. Đặc tả đầy đủ của backend: `webVuathau/VuaThau/backend/docs/nghiemthu-api.md`. File này chỉ ghi phần app CTV dùng, kèm JSON lấy từ lần gọi thật trên máy dev (2026-12-02, database thử).

Không đổi hành vi endpoint có sẵn: web và app Android thật đang dùng chung.

## Quy ước

- Gốc: `/api/v1`. JSON khoá `snake_case`.
- Thành công: `{"success": true, "data": ...}`. Lỗi: `{"success": false, "error": "câu báo tiếng Việt"}` — `error` là CHUỖI, không có `code`, không có lỗi theo từng ô.
- Mã lỗi: 400 dữ liệu sai · 401 chưa đăng nhập / phiên hết hạn ("Chưa đăng nhập.") · 403 không có quyền, tài khoản khoá, hồ sơ không còn sửa được · 404 không thấy · 409 trùng · 429 đăng nhập quá nhiều lần.
- Đăng nhập: `Authorization: Bearer <access_token>`; token sống 30 ngày (`expires_in` 2592000 giây).
- Thời gian `*_at`: RFC 3339 giờ Việt Nam (`2026-12-02T14:49:05.449258+07:00`). `exif_time` của ảnh: chuỗi `YYYY-MM-DD HH:MM` giờ Việt Nam. `at` trong `/ctv/map`: `dd/MM/yyyy`.
- Tiền: số nguyên đồng.
- Thao tác ghi thường trả `data.message` (câu báo hiện cho người dùng). Có thao tác "không đạt" vẫn trả 200: tải ảnh không ảnh nào được nhận (`house_id: null`), gửi duyệt khi còn thiếu (`submitted: false`).
- `/ctv/home` trả tối đa 500 hồ sơ mỗi lần; `has_more: true` thì gọi lại với `?offset=<số hồ sơ đã có>` để tải thêm (nút "Tải thêm hồ sơ").

## Trạng thái hồ sơ

`nhap` Chưa gửi · `tra_lai` Cần sửa lại · `cho_duyet` Đang chờ duyệt · `tu_choi` Bị từ chối · `da_duyet` Đã duyệt (chờ tiền) · `da_chi` Đã nhận tiền. Nhãn cho CTV lấy từ `config.statuses[*].ctv_label`, tông màu `tone`: draft | warn | wait | bad | ok | done. CTV chỉ sửa được `nhap`, `tra_lai` (`editable` trong chi tiết).

Mục lọc (`tab`) của `/ctv/home`: `""` Tất cả · `can_lam` Cần xử lý (nhap + tra_lai) · `dang_duyet` · `da_duyet` · `da_nhan` · `tu_choi`.

## Endpoint app dùng

| Method | Đường dẫn | Đăng nhập | Ghi chú |
|---|---|---|---|
| GET | `/config` | - | Hằng số: trạng thái, giá, giai đoạn, ngân hàng, tỉnh |
| POST | `/auth/phone` | - | `{phone, as: "ctv"}`; vào bằng SĐT, không mật khẩu |
| POST | `/auth/register` | - | 201; `{name, phone, role: "ctv", province?, bank_name?, bank_no?, bank_owner?}` |
| GET | `/me` | CTV | `{user, bank, money, todo}` |
| PUT | `/me/bank` | CTV | Chỉ lưu được lần đầu; đã có thì 403 |
| DELETE | `/me` | CTV | Ẩn danh tài khoản, 200 `{message}` |
| GET | `/ctv/home?tab=&offset=` | CTV | `{rows, tabs, total, money, todo, has_more}` |
| POST | `/houses` | CTV | multipart `files` (nhiều) + `meta` (+ `request_id` tuỳ chọn); tạo hồ sơ |
| GET | `/houses/{id}` | CTV chủ hồ sơ | Chi tiết, xem dưới |
| PUT | `/houses/{id}` | CTV | Lưu thông tin; `submit: true` để gửi duyệt |
| GET | `/houses/{id}/state` | CTV | `{ai_state, status}` (hỏi lại khi AI đang đọc) |
| POST | `/houses/{id}/photos` | CTV | multipart `files` + `meta` |
| DELETE | `/houses/{id}/photos/{pid}` | CTV | 200 `{message}` |
| POST | `/houses/{id}/videos` | CTV | multipart `files`; video ≥ 20 KB |
| DELETE | `/houses/{id}/videos/{vid}` | CTV | 200 `{message}` |
| GET | `/photos/{pid}` | CTV | Ảnh JPEG thu nhỏ; `?original=1` ảnh gốc |
| GET | `/videos/{vid}?e=&s=` | - | Link có chữ ký (`src` trong chi tiết), mở thẳng được |
| GET | `/ctv/map` | CTV | `{mine, others, dup_days}` |
| GET | `/public/map?province=` | - | Bản đồ khi chưa đăng nhập (chế độ khách): `{points, provinces, stale_days}`; mỗi điểm `{id, lat, lng, address, contractor, stage, province, approx, at, last_at, cover_id, cover_url}` |
| GET | `/ctv/income` | CTV | `{money, bank, user_bank, pays, adjustments}` |
| GET | `/batches/{id}` | CTV chủ phiếu | Phiếu chi: `{batch, rows, adjustments, logs, total}` |
| GET | `/geocode?lat=&lng=` | CTV | `{address}`; không tra được thì `""` |
| POST | `/photos/check` | CTV | multipart `file`, `meta`: AI kiểm 1 ảnh ngay sau khi chụp, trả `problems` để nhắc (khách thì không gọi) |
| GET | `/feedback/ask` | CTV | `{ask, photos}`: hỏi đánh giá khi đủ 30 ảnh |
| POST | `/feedback` | CTV | `{stars, comment, later, version, platform}` |
| GET / POST | `/support/threads` | CTV, nhà thầu | Chat hỗ trợ: danh sách câu hỏi `?q=` / hỏi mới `{topic, house_id?, text}` (xem "Chat hỗ trợ" dưới) |
| GET | `/support/threads/{id}` | Người hỏi | `{thread, messages, hours}`, đánh dấu đã đọc |
| POST | `/support/threads/{id}/messages` | Người hỏi | JSON `{text}` hoặc multipart `text` + `photo` (JPG/PNG ≤ 8 MB) → 201 Message |
| POST | `/support/threads/{id}/rate`, `/reopen` | Người hỏi | `{rating 1..3, note}` (đóng + lưu đánh giá) / mở lại, xoá đánh giá |
| GET | `/support/unread` | CTV, nhà thầu | `{count, latest}`: chấm đỏ, câu báo "Có trả lời" |
| GET | `/support/houses` | CTV | Hồ sơ để chọn khi hỏi, chưa xong lên đầu, tối đa 50 |
| GET | `/support/messages/{id}/photo?small=1` | Người hỏi | Ảnh của tin, cần header Bearer |
| POST | `/public/app-usage` | Không cần (có token thì gắn tài khoản) | Báo mở app / thời gian dùng: `{install_id, event, seconds?, platform, app_version, os_version?, push_token?}` → `{ok:true}`; không bao giờ trả 401 (xem dưới) |

Không có endpoint nào app cần mà backend thiếu. Các đường `/support/...` (chat hỗ trợ) thêm vào backend ngày 25/12/2026.

## Nhà thầu (`role: nhathau`)

Đăng nhập: `POST /auth/phone` với `{phone, as: "nhathau"}` → `{registered, phone, nt_pending?, name?, user, access_token}`. Từ 31/12/2026 một SĐT có thể có tài khoản CTV và tài khoản nhà thầu riêng: ô nào vào đúng tài khoản ô đó, không còn 409 nhầm ô. `nt_pending` chỉ còn cho người điền form Lark mà chưa được tích "Xác minh tham gia".

Đăng ký trong app (từ 2026-12-08, không chờ xác minh): `POST /auth/register-nt` với `{name, phone, company, categories, province, ward, street}` → 201 `{message, user, access_token, expires_in}`. App lưu token và vào thẳng app nhà thầu. Bản backend cũ chỉ trả `{message}` (chờ xác minh): app hiện câu báo đó. SĐT đã có tài khoản thì trả 409. SĐT đang là CTV vẫn đăng ký nhà thầu được (tài khoản riêng). Backend ghi thêm 1 dòng vào bảng Lark "Form Đăng ký nhà thầu" (chạy nền, Lark lỗi thì đăng ký vẫn thành công). App Lark cần quyền `base:record:create` và quyền sửa Base. Tài khoản **Cá nhân** (từ 2026-12-10, màn 4a): cùng endpoint, gửi thêm `kind: "ca_nhan"` và `needs` ("Bạn đang cần gì?"), không cần `company`; bấm "Để sau" thì `name` rỗng, máy chủ tạm lấy SĐT làm tên. Tài khoản Cá nhân là vai trò `nhathau` (dùng app nhà thầu), hồ sơ loại "Cá nhân", tên công ty = họ tên. Code FE: `fe/lib/features/auth/` (đăng ký), `fe/lib/features/contractor/` (`contractor_api_repository.dart`).

| Method | Đường dẫn | Đăng nhập | Ghi chú |
|---|---|---|---|
| POST | `/auth/register-nt` | - | 201; tạo tài khoản nhà thầu và trả token (xem trên) |
| GET | `/nt/home` | Nhà thầu | `{user, profile, projects, sites, stats}`: Trang chủ, Dự án, Cài đặt, nhãn ảnh |
| PUT | `/nt/profile` | Nhà thầu | `{company, specialties, regions, years}` |
| GET | `/nt/projects?status=` | Nhà thầu | `{rows}`; `status` `dang_thi_cong` / `hoan_thanh` |
| GET | `/nt/sites` | Nhà thầu | `{rows}`: công trình Vua Thầu ghi nhận |
| POST | `/nt/sites/{id}/claim` | Nhà thầu | Nhận công trình thành dự án của mình |
| GET | `/nt/portfolio` | Nhà thầu | `{code, path}`: link hồ sơ năng lực `/nt/<mã>` |
| PUT | `/nt/branding` | Nhà thầu | `{brand, size, badge}`: chữ, cỡ logo, nhãn xác minh trên ảnh |
| POST / DELETE / GET | `/nt/logo` | Nhà thầu | multipart `file`; GET trả ảnh logo |
| GET | `/nt/explore?q=&filter=&lat=&lng=` | Nhà thầu | `{items}`: nhật ký mới của các nhà thầu |
| GET | `/public/nt/explore?q=&filter=&lat=&lng=` | Không cần | Như `/nt/explore` cho khách chưa đăng nhập; `mine` luôn `false` |
| POST | `/nt/projects` | Nhà thầu | Tạo dự án |
| GET / PUT / DELETE | `/nt/projects/{id}` | Nhà thầu | Chi tiết, sửa, xoá dự án |
| POST | `/nt/projects/{id}/photos` | Nhà thầu | multipart `files`: ảnh dự án |
| POST | `/nt/projects/{id}/logs` | Nhà thầu | multipart `note`, `meta` `{t: "YYYY-MM-DD HH:MM", lat, lng, addr}`, `files`; `log` (id nhật ký, gửi trước `files`): thêm file vào nhật ký đã có (app gửi ảnh trước rồi từng video) |
| DELETE | `/nt/projects/{id}/logs/{lid}` | Nhà thầu | Xoá nhật ký |
| GET | `/nt/projects/{id}/logs/{lid}/report` | Nhà thầu | `{code, path}`: link báo cáo `/bc/<mã>` gửi chủ nhà |
| GET | `/public/bc/{code}` | - | Nội dung báo cáo (xem trước trong app) |
| GET | `/nt/photos/{id}?size=small` | Nhà thầu | Ảnh dự án / nhật ký, cần header Bearer |
| GET | `/nt/videos/{id}` | - | Link có chữ ký (`src`), app mở bằng trình duyệt |
| GET | `/geo/divisions` | - | 34 tỉnh + phường / xã (form dự án) |
| GET | `/public/geo/search` | - | Tìm địa điểm để ghim bản đồ |
| GET | `/geocode?lat=&lng=` | Nhà thầu | `{address}` |
| DELETE | `/me` | Nhà thầu | Xoá tài khoản |
| GET / POST | `/feedback/ask`, `/feedback` | Nhà thầu | Như CTV |

Đường dẫn tương đối `/bc/<mã>`, `/nt/<mã>` là trang web: app ghép với gốc máy chủ của `API_BASE_URL`.

## JSON mẫu (gọi thật)

### `GET /config` (rút gọn)
```json
{"success":true,"data":{
  "statuses":{"nhap":{"label":"Đang soạn","ctv_label":"Chưa gửi","tone":"draft"},"tra_lai":{"label":"Trả lại, chờ CTV sửa","ctv_label":"Cần sửa lại","tone":"warn"},"cho_duyet":{"label":"Chờ duyệt","ctv_label":"Đang chờ duyệt","tone":"wait"},"tu_choi":{"label":"Từ chối","ctv_label":"Bị từ chối","tone":"bad"},"da_duyet":{"label":"Chờ thanh toán","ctv_label":"Đã duyệt","tone":"ok"},"da_chi":{"label":"Đã thanh toán","ctv_label":"Đã nhận tiền","tone":"done"}},
  "status_order":["nhap","tra_lai","cho_duyet","tu_choi","da_duyet","da_chi"],
  "min_photos":5,"max_photos":20,"pay_min":5,
  "pay":[0,0,0,0,0,35000,50000,50000,"... tới max_photos"],
  "stages":["Chuẩn bị mặt bằng","Ép cọc, đào móng","Thi công móng","Xây phần thô","Xây tường, đổ mái","Điện nước âm tường","Hoàn thiện","Bàn giao"],
  "banks":["Vietcombank","VietinBank","BIDV","..."],
  "reasons":{"tra_lai":["..."],"tu_choi":["..."]},
  "google_client_id":"",
  "provinces":[{"code":"VN01","name":"Hà Nội","merged":null},{"code":"VN08","name":"Tuyên Quang","merged":["Tuyên Quang","Hà Giang"]}]
}}
```
`pay[n]`: tiền 1 hồ sơ có n ảnh đạt. Thưởng video và số tối đa video không có trong `/config`: lấy `video_bonus` trong chi tiết hồ sơ (10.000đ); tối đa 5 video mỗi hồ sơ.

### `POST /auth/phone`
Chưa có tài khoản:
```json
{"success":true,"data":{"registered":false,"phone":"0900000001"}}
```
Số đã có tài khoản vai trò khác thì có thêm `name` (tên ở tài khoản đó): app điền sẵn tên ở trang đăng ký, ngân hàng nhập lại.
Đã có (trường của phiên nằm phẳng trong `data`):
```json
{"success":true,"data":{"user":{"id":3,"username":"0900000001","name":"CTV Thử","role":"ctv","bank":"","locked":0,"created_at":"2026-12-02T14:49:05.449258+07:00","updated_at":"..."},"access_token":"eyJ...","expires_in":2592000,"registered":true,"phone":"0900000001"}}
```
SĐT sai: 400 `{"success":false,"error":"Số điện thoại chưa đúng, nhập 10 số, ví dụ 0912345678."}`. Số chỉ có tài khoản vai trò khác: `registered:false` (kèm `name`), app sang đăng ký vai trò đã chọn. Số của nhân viên: 403. Tài khoản đã xoá / khoá: 403. Xoá tài khoản (`DELETE /me`) chỉ xoá tài khoản đang dùng, tài khoản vai trò kia của cùng số giữ nguyên. App cũ không gửi `as`: vào tài khoản CTV trước.

### `POST /auth/register` → 201
```json
{"success":true,"data":{"user":{"id":3,"username":"0900000001","name":"CTV Thử","role":"ctv","bank":"","locked":0,"created_at":"...","updated_at":"..."},"access_token":"eyJ...","expires_in":2592000,"message":"Chào mừng bạn! Chụp công trình bằng camera Vua Thầu rồi nộp hồ sơ đầu tiên."}}
```
`province` là mã tỉnh (`VN48`…), lấy từ `config.provinces`. Ngân hàng: bỏ trống cả 3 ô hoặc điền đủ.

### `GET /me`
```json
{"success":true,"data":{"user":{"id":3,"username":"0900000001","name":"CTV Thử","role":"ctv","bank":"Vietcombank · 0123456789 · NGUYEN VAN THU","locked":0,"created_at":"...","updated_at":"..."},"bank":{"name":"Vietcombank","no":"0123456789","owner":"NGUYEN VAN THU"},"money":{"paid":0,"owed":0,"approved":0,"reviewing":0},"todo":0}}
```
Chưa có ngân hàng: `bank` là `{"name":"","no":"","owner":""}`. Số tài khoản KHÔNG bị che. SĐT là `user.username`.

### `PUT /me/bank` `{bank_name, bank_no, bank_owner}`
```json
{"success":true,"data":{"message":"Đã cập nhật tài khoản nhận tiền.","user":{"...":"..."}}}
```
Sai: 400 "Chưa lưu: cần đủ ngân hàng, số tài khoản (6-20 chữ số) và tên chủ tài khoản." · Đã có: 403 "Tài khoản ngân hàng đã lưu. Muốn đổi, liên hệ admin Vua Thầu để đổi giúp."

### `GET /ctv/home?tab=&offset=`
```json
{"success":true,"data":{
 "rows":[{"id":1,"ctv_id":3,"ctv_name":"CTV Thử","ctv_phone":"0900000001","ctv_bank":"...","status":"cho_duyet","address":"12 Lê Lợi, Quận 1","lat":10.775,"lng":106.7,"contractor_name":"Nhà thầu A","contractor_phone":"0912345678","floors":3,"stage":"Thi công móng","note":"","dup":"","amount":50000,"ai_state":"","batch_id":null,"created_at":"...","source":"app","dup_of":null,"submitted_at":"2026-12-02T14:49:06.331655+07:00","province":"VN79","scope":"","scope_ai":"","province_name":"TP. Hồ Chí Minh","cover_id":1,"photos_total":6,"photos_valid":6,"vip":true}],
 "tabs":[{"key":"","label":"Tất cả","count":1},{"key":"can_lam","label":"Cần xử lý","count":0},{"key":"dang_duyet","label":"Đang duyệt","count":1},{"key":"da_duyet","label":"Đã duyệt","count":0},{"key":"da_nhan","label":"Đã nhận tiền","count":0},{"key":"tu_choi","label":"Từ chối","count":0}],
 "total":1,"money":{"paid":0,"owed":0,"approved":0,"reviewing":50000},"todo":0,"has_more":false}}
```
Mã hiển thị "HS-00001" do app tự ghép từ `id` (5 chữ số).

### `POST /houses` (multipart)
- `files`: nhiều file ảnh (JPG/PNG/WebP, mỗi file < 20 MB, tối đa 20 ảnh/hồ sơ).
- `request_id` (tuỳ chọn): mã ngẫu nhiên app tạo cho lô tạo hồ sơ. Gửi lại đúng mã đó (hết giờ chờ trong khi máy chủ đã tạo xong) trong 30 phút, cùng CTV: trả hồ sơ đã tạo (`house_id`, `added: 0`, "Hồ sơ đã được tạo từ lần gửi trước."), không thêm ảnh. Không có mã / mã khác: ảnh trùng vẫn bị từ chối như cũ.
- `meta`: chuỗi JSON mảng cùng thứ tự `files`, do camera trong app gửi; chỉ dùng khi ảnh không có EXIF: `[{"t":"2026-12-02 14:49","lat":10.776,"lng":106.7,"acc":8,"addr":"..."}]` (`t` giờ Việt Nam `YYYY-MM-DD HH:MM`, `addr` điền sẵn địa chỉ hồ sơ).

→ 201:
```json
{"success":true,"data":{"message":"Đã tải lên 5 ảnh. Đã kiểm tra từng ảnh.","messages":[],"house_id":1,"added":5}}
```
Không ảnh nào nhận → 200:
```json
{"success":true,"data":{"message":"Không ảnh nào được nhận, xem lý do bên dưới.","messages":["p0.jpg: ảnh này đã nộp ở hồ sơ #1"],"house_id":null,"added":0}}
```
`POST /houses/{id}/photos` trả cùng dạng (200). Hồ sơ không còn sửa được: 403 (hồ sơ vừa gửi: còn thêm được tới `edit_until`, xem "Sửa ảnh sau khi gửi").

### `GET /houses/{id}`
```json
{"success":true,"data":{
 "house":{"id":1,"status":"nhap","address":"","lat":null,"lng":null,"contractor_name":"","contractor_phone":"","floors":null,"stage":"","note":"","dup":"","amount":0,"ai_state":"","batch_id":null,"created_at":"...","source":"app","dup_of":null,"submitted_at":null,"province":"","province_name":"","cover_id":6,"photos_total":6,"photos_valid":6,"vip":false,"...":"(các trường như rows)"},
 "photos":[{"id":6,"house_id":1,"exif_time":"2026-12-02 14:43","ai_time":"","lat":10.775,"lng":106.7,"address":"","is_site":null,"dup_of":null,"problems":[],"masked":0,"cover_score":0}],
 "videos":[{"id":1,"house_id":3,"mime":"video/mp4","size":40984,"created_at":"...","src":"/api/v1/videos/1?e=1796241600&s=a83b..."}],
 "logs":[{"id":1,"house_id":1,"batch_id":null,"user_name":"CTV Thử","action":"Tạo hồ sơ","note":"","at":"..."}],
 "steps":[{"title":"Tải ảnh lên","who":"Cộng tác viên","state":"done","at":"2026-12-02T14:49:06+07:00","hint":""},{"title":"AI kiểm tra, gửi duyệt","who":"AI + Cộng tác viên","state":"current","at":"","hint":"Xem phản hồi bên dưới, bổ sung đủ rồi bấm Gửi duyệt."},{"title":"Admin duyệt","who":"Admin","state":"todo","at":"","hint":""},{"title":"Thanh toán","who":"Kế toán","state":"todo","at":"","hint":""}],
 "checklist":[{"key":"anh","label":"Ít nhất 1 ảnh hợp lệ","ok":true,"message":"..."},{"key":"address","label":"Địa chỉ công trình","ok":false,"message":"Thiếu địa chỉ công trình"},{"key":"contractor_name","...":"..."},{"key":"contractor_phone","...":"..."},{"key":"floors","...":"..."},{"key":"stage","...":"..."}],
 "todo":["Thiếu địa chỉ công trình","Thiếu tên nhà thầu","Thiếu SĐT nhà thầu","Thiếu số tầng","Thiếu giai đoạn thi công"],
 "bad_fields":[],"issues":[],"ai_fields":[],
 "valid":6,"pay":50000,"pay_scope":{"ngoai":35000,"trong_ngoai":50000},"video_bonus":10000,
 "editable":true,"queue_left":0,"edit_until":null,"can_edit_photos":true,
 "journal":[{"house_id":1,"stage":"","status":"nhap","at":"...","photos":[1,2,3,4,5,6],"self":true}]
}}
```
- `steps[].at` rỗng là chuỗi `""` (không phải `null`).
- `issues`: `[{"index":2,"problems":["..."]}]`, index tính từ 1; `bad_fields`: ô có giá trị sai dạng (khoá như checklist); `ai_fields`: ô còn giữ giá trị AI đọc từ ảnh.
- `pay`: tiền dự kiến theo số ảnh đạt; `video_bonus`: cộng thêm khi có video.
- `journal`: các bộ ảnh của cùng công trình (kể cả hồ sơ khác), dùng cho "Xem ảnh nhật ký công trình".
- Hồ sơ của CTV khác: 404 "Không tìm thấy hồ sơ."
- `edit_until` (RFC 3339 hoặc `null`, thêm 15/12/2026): hồ sơ vừa gửi duyệt (`cho_duyet`), CTV còn thêm / xoá ảnh, video tới lúc này (1 tiếng sau mỗi lần bấm Gửi duyệt thành công). `null`: chưa gửi, hết hạn, admin đã xử lý (duyệt, trả lại, từ chối; hoàn tác về chờ duyệt không mở lại), hồ sơ Messenger hoặc gửi trước khi có tính năng. `can_edit_photos`: CTV thêm / xoá ảnh, video được lúc này (đang soạn, bị trả lại, hay còn hạn). App: nút "Sửa ảnh" khi `edit_until` còn ở tương lai.

### Sửa ảnh sau khi gửi
Trong hạn `edit_until`, `POST`/`DELETE` `/houses/{id}/photos` và `/houses/{id}/videos` chạy như lúc soạn (kiểm trùng ảnh, chụp lại cùng khung, tối đa ảnh / video; AI đọc ảnh vừa thêm). Tiền tính lại ngay (trừ khi admin đã sửa tay), `message` có thêm "Tiền hồ sơ A → B."; lịch sử ghi "CTV sửa ảnh sau khi gửi". Thông tin công trình (`PUT /houses/{id}`) vẫn khoá. Xoá ảnh cuối cùng: 400 "Hồ sơ đã gửi phải còn ít nhất 1 ảnh...". Hết hạn: 403 "Hồ sơ đã gửi quá 1 tiếng, không sửa ảnh được nữa."; admin đã xử lý: 403 như cũ ("Hồ sơ đang được duyệt, ...").

### `PUT /houses/{id}` `{address, floors, kind, stage, contractor_name, contractor_phone, submit}`
`kind` (loại công trình): `nha_pho`, `biet_thu`, `nha_xuong`, `can_ho`, `toa_nha`, `khac`; rỗng là chưa chọn. App chặn gửi duyệt (`submit:true`) khi thiếu `kind` hoặc `floors`; lưu nháp không bắt buộc.
```json
{"success":true,"data":{"message":"Đã lưu nháp.","submitted":false}}
{"success":true,"data":{"message":"Chưa gửi được. Còn thiếu: Thiếu địa chỉ công trình.","submitted":false}}
{"success":true,"data":{"message":"Đã gửi hồ sơ cho admin duyệt.","submitted":true}}
```
Trùng công trình: 200 `submitted:false`, message "Chưa gửi được: công trình này đã có người chụp ngày …". Hồ sơ đã gửi: 403 "Hồ sơ đang được duyệt, không sửa được." Lưu ý: kể cả khi chưa gửi được, thông tin đã được lưu.

### Video
`POST /houses/{id}/videos` (multipart `files`):
```json
{"success":true,"data":{"message":"Đã tải lên 1 video.","messages":[],"house_id":3,"added":1}}
{"success":true,"data":{"message":"Không video nào được nhận.","messages":["v.mp4: video quá ngắn"],"house_id":1,"added":0}}
```
Xem: mở `<gốc máy chủ><src>` (không cần token, link có hạn). Xoá: `{"message":"Đã xoá video."}`.

### `GET /ctv/map`
```json
{"success":true,"data":{"mine":[{"id":1,"lat":10.775,"lng":106.7,"status":"cho_duyet","address":"12 Lê Lợi, Quận 1","at":"02/12/2026","recent":true,"vip":true}],"others":[{"lat":10.7,"lng":106.6,"recent":true}],"dup_days":30}}
```

### `GET /ctv/income`
```json
{"success":true,"data":{"money":{"paid":70000,"owed":0,"approved":0,"reviewing":0},"bank":{"name":"Vietcombank","no":"0123456789","owner":"NGUYEN VAN THU"},"user_bank":"Vietcombank · 0123456789 · NGUYEN VAN THU","pays":[{"id":1,"created_at":"2026-12-02T14:49:35.077841+07:00","ref":"FT-DEV-1","house_count":1,"total":70000}],"adjustments":[]}}
```
`adjustments`: thưởng (+) / trừ (−) chưa trả: `{"id","ctv_id","amount","note","batch_id","by_name","created_at"}`.

### `GET /batches/{id}`
```json
{"success":true,"data":{"batch":{"id":1,"status":"da_chi","total":70000,"ref":"FT-DEV-1","has_receipt":false,"receipt_version":"","ctv_id":3,"ctv_name":"CTV Thử","ctv_phone":"0900000001","ctv_bank":"...","by_name":"Kế toán thử","created_at":"...","house_count":1},
 "rows":[{"id":1,"status":"da_chi","address":"12 Lê Lợi, Quận 1","amount":50000,"...":"(như rows của /ctv/home)"}],
 "adjustments":[{"id":1,"ctv_id":3,"amount":20000,"note":"Thưởng ảnh đẹp","batch_id":1,"by_name":"Kế toán thử","created_at":"..."}],
 "logs":[],"total":70000}}
```
Ảnh biên lai (nếu `has_receipt`): `GET /batches/{id}/receipt` (cần token).

### Thẩm định (CTV có cờ thẩm định viên, góp ý 16/12/2026)
`user.appraiser` (`GET /me`, đăng nhập): `true` khi admin bật cờ cho CTV; thiếu coi là `false`. App chỉ hiện mục "Thẩm định" (trang Tài khoản) khi `role == "ctv"` và `appraiser == true`. CTV không có cờ gọi các API dưới: 403.
- Đăng nhập: bước chọn vai trò có ô "Thẩm định viên" (dưới "Cộng tác viên") → về màn nhập SĐT, `POST /auth/phone {phone, as:"thamdinh"}`; link web `/app/?as=thamdinh&phone=09…`. CTV có cờ: vào bình thường (`role:"ctv"`, `appraiser:true`), app mở thẳng mục Thẩm định và nhớ ô Thẩm định. CTV chưa bật cờ: 409, app hiện câu báo, không tự đổi vai trò. Số chưa có tài khoản CTV (kể cả số chỉ là nhà thầu): 404 "Số này chưa có tài khoản thẩm định. Liên hệ admin Vua Thầu." (máy chủ trả `registered:false` thì app báo đúng câu này, không sang đăng ký).
- `GET /sale/projects?q=&page=` → `{"rows":[{"id","address","lat","lng","province","province_name","floors","stage","contractor_name","contractor_phone"(đã che),"at","cover_id","photos","appraised"}],"found","page","pages"}`; 30 dòng/trang; `q` tìm địa chỉ, nhà thầu, mã.
- Quét quanh tôi (25/12/2026): `GET /sale/projects?lat=&lng=&r=500|1000|2000|5000[&phieu=da|chua]` → như trên, gần nhất trước, tối đa 100 dòng, mỗi dòng thêm `"dist"` (mét). App: nút bản đồ "Quét quanh tôi" ở đầu trang Thẩm định → `/appraisals/nearby` (`fe/lib/features/appraisal/pages/appraisal_nearby_page.dart`).
- `GET /sale/projects/{id}` → như 1 dòng + `"photo_list":[{"id","time":"YYYY-MM-DD HH:MM","lat","lng"}]`. Ảnh: `GET /photos/{pid}` (`?size=thumb` ô lưới, `?size=card` ảnh bìa).
- `GET /houses/{id}/appraisal` → `{"criteria":[{"key","label"}],"max_stars":4,"house_id","scores":{"key":1..4},"note","updated_at"|null}` (phiếu của mình; tiêu chí chưa chấm không có trong `scores`).
- `PUT /houses/{id}/appraisal` `{scores:{key:0..4}, note}` (0 = bỏ chấm; app gửi đủ mọi tiêu chí) → `{"message":"Đã lưu thẩm định.","appraisal":{...như GET}}`. Không chấm tiêu chí nào và không ghi chú: 400. Ghi chú tối đa 2000 ký tự.

### Báo dùng app `POST /public/app-usage` (18/12/2026)
Để biết người tải app có dùng thật không. Đặt dưới `/public/` (giới hạn tốc độ theo IP như các đường công khai khác). Không lưu IP, User-Agent.
```json
{"install_id":"3f2b8c1e-9a4d-4e7f-8b21-0c5d6e7f8a9b","event":"close","seconds":125,"platform":"android","app_version":"1.0.24"}
{"success":true,"data":{"ok":true}}
```
- `install_id` (bắt buộc): UUID v4 chữ thường 36 ký tự, app sinh 1 lần bằng `Random.secure` và lưu trên máy (`SharedPreferences`, khoá `install_id`). Giới hạn: một `install_id` không chắc ứng với đúng một lần cài. Android Auto Backup sao lưu `SharedPreferences`, nên cài lại hoặc chuyển sang máy mới mà hệ thống khôi phục sao lưu thì app có thể dùng lại mã máy cũ (số máy mới, số lần quay lại có thể lệch). Muốn chặn phải tắt sao lưu cho file này trong `AndroidManifest` (`fe/android/`), cần chủ dự án duyệt; hiện chưa làm.
- `event` (bắt buộc): `open` | `close`. `seconds` chỉ với `close`: số giây app ở màn hình trước đó; máy chủ kẹp 0..86400.
- `platform`: `android` | `ios` | `web` (nền tảng khác không gửi). `app_version` ≤ 20 ký tự. `os_version` ≤ 30, tuỳ chọn (bản app này chưa gửi). `push_token` ≤ 4096, mã FCM tuỳ chọn; trống = giữ mã cũ. App Android từ bản này gửi mã FCM (Firebase dự án `app-vuathau`); web và iOS chưa gửi. Máy chủ mỗi sáng gửi tin ngầm `{type:"ping"}` tới mã này, FCM báo mã hết hạn thì coi là máy đã gỡ app.
- `Authorization: Bearer <token>` tuỳ chọn: token hợp lệ, tài khoản không khoá → gắn `user_id` cho máy (lần sau đè lần trước). Token sai / hết hạn / không có: vẫn nhận, chỉ không gắn tài khoản. Đường này **không bao giờ trả 401** (app gặp 401 sẽ tự đăng xuất).
- `open`: tạo máy nếu chưa có (`first_seen`), cập nhật `last_seen`, `opens += 1`, platform / phiên bản / push_token / user_id; máy đang bị coi là đã bỏ (`gone_at`) mà mở lại thì xoá `gone_at`, `gone_reason`, `returns += 1`. Cộng `opens` vào dòng ngày hôm nay (giờ VN).
- `close`: như `open` nhưng không cộng `opens`; cộng `seconds` vào máy và dòng ngày hôm nay (giờ VN). Máy chưa có thì tạo.
- Lỗi: 400 khi `install_id` hoặc `event` sai (câu báo tiếng Việt); 429 khi quá nhanh.
- App: báo `open` khi khởi động (sau khi đọc xong token) và khi quay lại sau hơn 5 phút ở nền (quay lại nhanh, vd sau khi mở máy ảnh hệ thống, không tính); báo `close` khi app ẩn / xuống nền / bị đóng. Gửi lỗi thì nuốt im lặng, số giây cộng dồn sang lần `close` sau; mỗi lần `close` gửi tối đa 86400 giây, phần còn lại gửi ở lần `close` sau.

### Chat hỗ trợ (25/12/2026)
CTV và nhà thầu hỏi trong app; admin trả lời ở web (kế toán trả lời chủ đề `tien`). AI (sender `ai`) trả lời trước vài giây sau tin của người hỏi, tới khi có nhân viên trả lời trong câu hỏi đó. Không có websocket: app tự tải lại 5 giây một lần khi đang mở chat, 45 giây một lần (và khi mở lại app) cho chấm đỏ. Code FE: `fe/lib/features/support/`, nối ở `fe/lib/app/support_routes.dart`, `support_watch.dart`.
- Chủ đề `topic`. CTV: `tien` Tiền, chuyển khoản · `ho_so` Một hồ sơ (gửi kèm `house_id`, chỉ hồ sơ của CTV đó) · `cach_dung` Cách dùng app · `loi_app` App bị lỗi · `khac` Chuyện khác. Nhà thầu: `xac_minh` · `logo` · `kham_pha` · `cong_trinh` · `bao_cao` · `khac`.
- Thread: `{"id","user_id","user_name","user_phone"(chỉ CTV),"user_role":"ctv"|"nhathau","topic","title","house":null|{"id","code":"HS-01176","status":"cho_duyet","address","photos"},"status":"open"|"closed","rating":null|1|2|3,"rating_note","staff_name"(""khi chưa có nhân viên trả lời),"last_text","last_sender":"user"|"staff"|"ai"|"system","last_at","closed_at","created_at","unread"}`. `GET /support/threads` trả mảng (mới nhất trước; chưa có câu nào có thể là `null`, app coi là rỗng).
- Message: `{"id","thread_id","sender":"user"|"staff"|"ai"|"system","sender_name","body","photo":bool,"created_at"}`.
- Hours: `{"open_min":480,"close_min":1050,"days":126,"text":"8:00 - 17:30, thứ hai - thứ bảy","open_now":bool,"next_open":"8:00 sáng mai"|"8:00 thứ hai"|""}`. Ngoài giờ máy chủ tự thêm 1 tin `system` (tối đa 1 lần / 6 giờ).
- `POST /support/threads` → 201 `{thread, messages, hours}`. Người hỏi gửi tin lúc câu hỏi đã đóng thì máy chủ tự mở lại. `rate`, `reopen` trả `{message}`.
- `GET /support/unread` → `{"count":1,"latest":Thread|null}` (số câu hỏi có trả lời chưa xem + câu mới nhất).
- Thông báo đẩy khi nhân viên trả lời / đóng câu hỏi: FCM `notification` (tiêu đề "Kế toán đã trả lời" hoặc "Vua Thầu đã trả lời") + `data.type = "support:<id>"`. App Android bấm thông báo thì mở câu hỏi đó (`fe/lib/core/device/push_tap.dart`). App chưa xin quyền thông báo (Android 13 trở lên phải cho phép mới hiện), nên vẫn có câu báo trong app từ `/support/unread`.
- Admin, kế toán: `POST /support/threads/{id}/close`; admin: `PUT /settings/support-hours {open_min, close_min, days}` → Hours (app không dùng).

### Khác
- `GET /geocode?lat=10.77&lng=106.7` → `{"address":"..."}`; tra lỗi → `""`. Máy chủ dùng Google (có key) hoặc OpenStreetMap.
- `GET /feedback/ask` → `{"ask":false,"photos":6}`. `POST /feedback` → `{"message":"Cảm ơn bạn đã đánh giá! Vua Thầu sẽ đọc từng góp ý."}`.
- `DELETE /me` → `{"message":"Đã xoá tài khoản và thông tin cá nhân của bạn. Cảm ơn bạn đã cộng tác với Vua Thầu."}`; sau đó `/auth/phone` với số đó trả `registered:false`.

## Khác biệt so với hợp đồng cũ của app (be/ riêng, đã bỏ)

| Chủ đề | Backend thật |
|---|---|
| Lỗi | `error` là chuỗi; không `code`, không `fields` theo ô |
| Tên trường | `snake_case`; hồ sơ là `house`, ảnh bìa `cover_id`, mã HS app tự ghép |
| Trạng thái | `nhap, tra_lai, cho_duyet, tu_choi, da_duyet, da_chi`; tab `can_lam, dang_duyet, da_duyet, da_nhan, tu_choi` |
| Danh sách | Không phân trang; `/ctv/home` trả cả tabs, money, todo, rows |
| Gửi duyệt | `PUT /houses/{id}` với `submit: true`, thiếu điều kiện trả 200 `submitted:false` + message |
| Tải ảnh | `house_id: null` + 200 khi không ảnh nào nhận (không phải 422) |
| Ảnh | `exif_time` chuỗi giờ VN, không có `takenAt` UTC; lý do lỗi trong `problems` |
| Ngân hàng | `bank_name/bank_no/bank_owner`; số tài khoản không che |
| Xoá | Trả 200 `{message}`, không 204 |
| Cấu hình | Không có `maxVideos`, `videoBonus`, `dupRadiusM`; tiền theo mảng `pay` |
| Thêm | AI đọc ảnh (`ai_state`, `ai_fields`), `journal`, `vip`, `pay_scope`, `/geocode` |
