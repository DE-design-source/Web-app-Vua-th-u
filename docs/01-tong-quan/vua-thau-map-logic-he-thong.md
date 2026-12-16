# Vua Thầu Map: logic hệ thống, vai trò và quy trình sửa lỗi

> Bản nháp chờ duyệt, cập nhật 16/12/2026 (thẩm định viên dùng web, màn chụp, nhà thầu xuống Lark). Sau khi anh/chị duyệt, đây là **chuẩn** để sửa lỗi và làm giao diện. Code, slide góp ý hay ý tưởng mới mà trái với file này thì hỏi trước, không tự làm. Mục 9 ghi những chỗ code hiện tại đang lệch hoặc chưa rõ, cần anh/chị quyết.

## 1. Hệ thống gồm những gì

| Phần | Ở đâu | Ai dùng |
| --- | --- | --- |
| Backend (Go + PostgreSQL) | repo `VuaThau/backend`, chạy ở `map.vuathau.com.vn/api/v1` | dùng chung cho web và app |
| Web quản lý (React) | repo `VuaThau/frontend`, `map.vuathau.com.vn` | admin, người kiểm duyệt, kế toán, sale; khách xem bản đồ công khai |
| App BuildMap (Flutter) | repo `Web-app-Vua-th-u/fe`, APK ở `/tai-app`, bản web cho iPhone ở `/app/` | CTV, nhà thầu, thẩm định viên, khách |
| Hồ sơ Messenger | đọc chỉ-đọc từ hệ thống chatbot (dezon-inbox) mỗi 5 phút | CTV gửi ảnh qua Messenger |
| Bản đồ | Vietmap vector, cùng một kiểu bản đồ cho mọi vai trò | |

Một dữ liệu chỉ có một nguồn: backend. Web và app chỉ hiển thị, không tự tính lại tiền, trạng thái hay số đếm theo cách riêng.

## 2. Vai trò

### 2.1 Bảng quyền (Phân quyền v0.5, 16/12/2026)

Ẩn nút trên giao diện luôn phải đi kèm chặn ở API (403).

| Việc | Admin | Người kiểm duyệt | Kế toán | Sale | Thẩm định viên |
| --- | --- | --- | --- | --- | --- |
| Duyệt / trả lại / từ chối / hoàn tác hồ sơ, sửa thông tin, xoá / thêm ảnh | ✓ | ✓ | | | |
| Sửa giá hồ sơ, thưởng / trừ CTV | ✓ | ✓ | | | |
| Xem danh sách và chi tiết hồ sơ | ✓ | ✓ | ✓ (không thấy nhà thầu, dữ liệu AI, ảnh gốc) | | ✓ (không thấy tiền, ngân hàng, SĐT) |
| Bản đồ đầy đủ (lớp CTV, khách hàng) | ✓ | ✓ | | | |
| Danh sách CTV | ✓ | ✓ | ✓ | ✓ (không thấy tiền) | ✓ như sale (web) |
| Tạo / sửa CTV, khoá tài khoản | ✓ | ✓ (chỉ khoá CTV) | | | |
| Nhân viên, nhật ký thao tác, đánh giá app | ✓ | | | | |
| Cấu hình giá, luật AI | ✓ | ✓ | | | |
| Lập phiếu chi, huỷ phiếu, biên lai | | ✓ | ✓ | | |
| Xem phiếu chi | ✓ | ✓ | ✓ | | |
| Báo cáo, tải Excel | ✓ | | ✓ | | |
| Đối chiếu Messenger | ✓ | ✓ | ✓ | | |
| Trang Nhà thầu, xác minh, gộp / tách | ✓ | ✓ | | (trang nhà thầu riêng của sale) | xem |
| Nhà thầu dùng app | ✓ | | | ✓ | |
| Bản đồ và dự án của sale | ✓ | | | ✓ | ✓ |
| Xem điểm thẩm định | ✓ | | | ✓ | |

- **Sale chỉ thấy công trình đã duyệt** (đã duyệt, đã thanh toán). Hồ sơ chờ duyệt hay trả lại: không có trong danh sách, mở thẳng thì 404.
- **Thẩm định viên** là tài khoản CTV được bật quyền thẩm định (không phải tài khoản riêng), đăng nhập app bằng SĐT. Chỉ thấy và sửa phiếu của chính mình. Trên web (16/12/2026): bấm ô Thẩm định, nhập SĐT là vào web quản lý giao diện kiểu admin, menu 4 mục Công trình, Bản đồ, Cộng tác viên, Nhà thầu (web gửi `X-Web-Role: thamdinh`, máy chủ dùng quyền thẩm định viên; app không gửi nên vẫn là CTV). Không bị chặn chụp trùng công trình 30 ngày (hồ sơ vẫn ghi lý do trùng cho người duyệt).
- **CTV và nhà thầu** dùng chung một SĐT, chuyển vai trò được. CTV còn hồ sơ đang xử lý hoặc tiền chưa trả thì chưa cho chuyển sang nhà thầu.

### 2.2 Từng vai trò làm gì

#### Web (map.vuathau.com.vn)

Đăng nhập web có 4 ô: **Quản lý** (tên đăng nhập hoặc SĐT + mật khẩu, cho admin, người kiểm duyệt, kế toán, sale; ô mật khẩu có nút con mắt để hiện / ẩn), **Cộng tác viên / Nhà thầu** (chỉ nhập SĐT rồi chuyển sang app) và **Thẩm định** (chỉ nhập SĐT, vào thẳng web quản lý). Đăng nhập xong quay lại đúng trang đang mở dở; nếu không có thì về trang đầu của vai trò.

| Vai trò | Trang đầu | Menu |
| --- | --- | --- |
| Admin | Duyệt công trình | **Vận hành:** Duyệt công trình, Công trình, Bản đồ, Xem quy hoạch, Cộng tác viên, Nhà thầu · **Tài chính:** Phiếu chi, Đối chiếu Messenger, Báo cáo · **Hệ thống:** Nhà thầu dùng app, Đánh giá app, Nhân viên, Nhật ký thao tác, Cấu hình |
| Người kiểm duyệt | Duyệt công trình | **Vận hành:** Duyệt công trình, Thanh toán, Công trình, Bản đồ, Xem quy hoạch, Cộng tác viên, Nhà thầu · **Tài chính:** Phiếu chi, Đối chiếu Messenger · **Hệ thống:** Cấu hình |
| Kế toán | Thanh toán | **Vận hành:** Thanh toán, Công trình, Cộng tác viên · **Tài chính:** Phiếu chi, Đối chiếu Messenger, Báo cáo |
| Sale | Bản đồ (sale) | Bản đồ, Xem quy hoạch, Dự án, Nhà thầu, Cộng tác viên, Nhà thầu dùng app |
| Thẩm định viên | Công trình | **Vận hành:** Công trình, Bản đồ, Cộng tác viên, Nhà thầu (giao diện kiểu admin) |
| Khách | Bản đồ công khai | Bản đồ, Xem quy hoạch, nút Đăng nhập |

**Admin**
- Duyệt: hàng chờ duyệt lần lượt hoặc chọn nhiều để duyệt; trong hồ sơ: Duyệt, Trả lại (chọn nhanh lý do), Từ chối, Hoàn tác, Tách hồ sơ, thêm / xoá ảnh, video, sửa thông tin, chọn loại chụp (trong + ngoài / chỉ ngoài), sửa giá kèm lý do.
- CTV: tạo tài khoản, sửa hồ sơ, đổi tài khoản nhận tiền, khoá / mở khoá, bật / tắt quyền thẩm định, thưởng / trừ.
- Nhà thầu: đồng bộ form, xác minh, gộp / tách. Nhà thầu dùng app: thêm, gán SĐT phụ.
- Nhân viên: thêm nhân viên, thêm thẩm định viên, đặt mật khẩu, khoá. Nhật ký thao tác, Đánh giá app, Cấu hình (giá, luật AI duyệt ảnh, sắp ảnh, chức năng CTV).
- Phiếu chi: **chỉ xem**, không lập phiếu, không vào trang Thanh toán. Báo cáo: xem, tải Excel.

**Người kiểm duyệt**: làm được mọi việc duyệt và sửa của admin; lập phiếu chi, huỷ phiếu, tải biên lai như kế toán; sửa thưởng / trừ ở trang trả tiền; chỉ khoá được tài khoản CTV. Không có Nhân viên, Nhật ký, Đánh giá app, Báo cáo, không tải Excel chuyển khoản.

**Kế toán**
- Thanh toán: danh sách CTV đủ điều kiện và chưa đủ; chọn nhiều CTV rồi "Đã chuyển khoản"; từng CTV: Thanh toán, Trả ngoại lệ (bắt buộc lý do); tải Excel / CSV chuyển khoản.
- Phiếu chi: lập, sửa mã giao dịch, tải / thay ảnh biên lai, huỷ phiếu ghi nhầm (kèm lý do).
- Công trình, CTV: chỉ xem; không thấy tên / SĐT nhà thầu và dữ liệu AI. Báo cáo, Đối chiếu Messenger.

**Sale**
- Chỉ thấy công trình đã duyệt. Bản đồ, Dự án (mở / chép link Google Maps), Nhà thầu, Cộng tác viên (không thấy tiền, hồ sơ, lịch sử nhận tiền), Nhà thầu dùng app (thêm nhà thầu), xem điểm thẩm định.

**Thẩm định viên (web)**
- Công trình, Bản đồ, Cộng tác viên, Nhà thầu: chỉ xem, quyền xem CTV như sale (không thấy tiền). Có nút gạt "Ẩn thông tin CTV, nhà thầu".
- Trang Nhà thầu (mọi vai trò): có cột Số điện thoại ngay sau cột Nhà thầu.

**Mọi vai trò nhân viên**: nút gạt **"Ẩn thông tin CTV, nhà thầu"** trên thanh trên. Bật thì mọi trang thay tên CTV thành "CTV #id", nhà thầu thành "Nhà thầu NT-XXXX", che SĐT, ngân hàng, email (cả SĐT trong ghi chú), che chữ trên ảnh; thông tin khách hàng giữ nguyên. Lưu theo trình duyệt.

**Trang công khai** (không cần đăng nhập): `/ban-do` bản đồ công trình (không có CTV, SĐT, tiền, trạng thái duyệt), `/ban-do/:id` chi tiết công trình (ảnh che SĐT), `/quy-hoach`, `/bc/:code` báo cáo thi công gửi chủ nhà, `/nt/:code` hồ sơ năng lực nhà thầu, `/tai-app` tải APK. Khách mở trang chủ bằng điện thoại được chuyển sang app `/app/`.

#### App BuildMap

**Chung**
- Đăng nhập **chỉ bằng SĐT**, không mật khẩu, không OTP. Màn đăng nhập có 3 ô: Cộng tác viên / Nhà thầu / Thẩm định viên; không chọn thì coi là CTV; ô và SĐT lần trước được chọn sẵn.
- Chọn nhầm ô CTV / Nhà thầu: máy chủ báo, app tự thử lại đúng vai trò. Ô Thẩm định không tự đổi.
- SĐT chưa có tài khoản: sang bước chọn loại tài khoản (Cá nhân / Doanh nghiệp / Cộng tác viên / Thẩm định viên). Thẩm định viên không tự đăng ký được, phải nhờ admin.
- Phiên sống 30 ngày. Hết phiên: về chế độ khách, báo "Phiên đăng nhập đã hết hạn, đăng nhập lại nhé."; màn chụp, trang hồ sơ, trang ngân hàng được giữ, ảnh chưa gửi còn nguyên; gửi tiếp phải đăng nhập lại **đúng tài khoản đã chụp**.
- Mất mạng vẫn mở app và chụp được; ảnh nằm trong hàng chờ trên máy, có mạng thì tải tiếp.

**Khách** (chưa đăng nhập)
- 4 tab: Trang chủ, Dự án, Khám phá, Bản đồ; nút giữa Chụp ảnh. Trang chủ và Dự án chỉ mời đăng nhập; Khám phá và Bản đồ xem tự do.
- Được chụp trước (không có AI kiểm ảnh). Bấm Xong thì phải đăng nhập: vào bằng CTV thì ảnh tải lên thành hồ sơ; vào bằng nhà thầu thì màn chụp đóng, báo ảnh chưa gửi.

**Cộng tác viên**
- Đăng ký: Họ và tên, Khu vực. **Không hỏi ngân hàng** lúc đăng ký; thêm sau ở Tài khoản hoặc Thu nhập, chỉ lưu một lần, muốn đổi phải nhờ admin.
- 2 tab: Hồ sơ, Bản đồ; nút giữa Chụp hình. Tab Hồ sơ có thẻ tiền (đã nhận, chờ thanh toán, đang chờ duyệt, lần thanh toán tới x/5 hồ sơ) và số hồ sơ cần xử lý.
- Chụp: **bắt buộc có GPS** (nút chụp khoá khi chưa có vị trí); ảnh in giờ, địa chỉ, toạ độ, logo; thanh trên đếm "3/5 ảnh". Đủ 5 ảnh không phải điều kiện để gửi, mà là điều kiện để được tiền. AI kiểm từng ảnh chỉ để nhắc, không chặn.
- Màn chụp: khung ngắm kéo dài xuống tới hàng [ảnh vừa chụp · Xong]; hàng chế độ chụp nằm dưới. Đã cho quyền camera thì không hỏi lại, danh sách camera nhớ trong phiên nên mở màn chụp nhanh. Camera bị đen / đứng hình (máy nóng, trình duyệt tắt luồng) thì app tự mở lại camera, không phải thoát ra vào lại.
- Gửi: mỗi lô 4 ảnh, lô đầu tạo hồ sơ (chống tạo trùng khi bấm lại), video gửi sau. Ảnh chưa tải được ghi xuống máy ngay, mở lại app thì nhắc tải tiếp.
- Hồ sơ: Lưu nháp / Gửi duyệt; sau khi gửi còn 1 tiếng để thêm / xoá ảnh.
- Thu nhập: thẻ tiền, số hồ sơ còn thiếu tới lần chuyển khoản, tài khoản nhận tiền, lịch sử phiếu chi.
- Tài khoản: Thanh toán, Máy ảnh (lưu ảnh vào máy), Xoá tài khoản, Hỗ trợ, Đăng xuất.

**Nhà thầu** (Doanh nghiệp, và Cá nhân cũng chạy bằng tài khoản nhà thầu)
- Đăng ký Doanh nghiệp: tên công ty, lĩnh vực, khu vực, người liên hệ, SĐT, logo (tuỳ chọn); vào app ngay. Cá nhân: họ tên, nhu cầu, khu vực; bỏ trống tên thì tạm lấy SĐT.
- 4 tab: Trang chủ, Dự án, Khám phá, Bản đồ; nút giữa Chụp ảnh.
- Dự án ("Hồ sơ năng lực"): tạo dự án (tên, tỉnh, phường, địa chỉ, loại, tình trạng, năm, tiến độ, ảnh), chia sẻ hồ sơ năng lực (`/nt/:code`). Dự án lên bản đồ sau lần chụp nhật ký đầu tiên. Nhận được "công trình Vua Thầu ghi nhận" thành dự án của mình.
- Nhật ký thi công: tối đa 30 ảnh, 5 video (≤ 200MB), không có số ảnh tối thiểu, bắt buộc GPS, ảnh in logo / tên công ty. Chụp trước, chọn dự án sau được. Gửi báo cáo cho khách (`/bc/:code`), xoá nhật ký.

**Thẩm định viên** (CTV được admin bật quyền)
- Đăng nhập bằng ô Thẩm định viên. Vào thì mở thẳng mục Thẩm định; vẫn dùng phần CTV như thường.
- Danh sách công trình (tìm theo địa chỉ, nhà thầu, mã hồ sơ), mở công trình chấm 1–4 sao từng tiêu chí, ghi chú (≤ 2000 ký tự), Lưu thẩm định. Phải chấm ít nhất 1 tiêu chí hoặc có ghi chú.
- Tự đi chụp: chụp như CTV → Gửi duyệt → ngay bên dưới hồ sơ có phần thẩm định với nút Lưu thẩm định riêng. Hồ sơ vừa gửi nằm chung danh sách thẩm định với các công trình khác.
- Công trình đã có trên bản đồ của CTV khác: chụp và thẩm định xong thì phần thẩm định được lưu vào công trình đó.
- **Không bị khoá 30 ngày**: chụp được bất kỳ lúc nào, kể cả công trình đã có người chụp (hồ sơ vẫn ghi lý do trùng cho người duyệt).

## 3. Vòng đời hồ sơ

| Trạng thái | Web gọi là | App CTV gọi là | Ai đưa vào |
| --- | --- | --- | --- |
| `nhap` | Đang soạn | Chưa gửi | CTV chụp / app tạo khi gửi ảnh đầu tiên |
| `cho_duyet` | Chờ duyệt | Đang chờ duyệt | CTV bấm Gửi duyệt, hoặc hồ sơ Messenger |
| `tra_lai` | Trả lại, chờ CTV sửa | Cần sửa lại | Admin / người kiểm duyệt, kèm lý do |
| `tu_choi` | Từ chối | Bị từ chối | Admin / người kiểm duyệt, kèm lý do; hoặc máy tự từ chối vì trùng |
| `da_duyet` | Chờ thanh toán | Đã duyệt | Admin / người kiểm duyệt |
| `da_chi` | Đã thanh toán | Đã nhận tiền | Kế toán lập phiếu chi |

- CTV chỉ sửa được hồ sơ **Chưa gửi** và **Cần sửa lại**. Sau khi gửi, CTV còn **1 tiếng** để thêm / xoá ảnh, video (thông tin công trình đã khoá); admin xử lý trước thì hết hạn ngay.
- **Hoàn tác** đưa hồ sơ về Chờ duyệt (kể cả hồ sơ tự từ chối vì trùng nếu máy nhầm).
- Hồ sơ **Từ chối không được tiền**: mọi nơi hiện tiền phải hiện 0đ (danh sách, chi tiết, CTV, báo cáo, bản đồ admin không hiện hồ sơ bị từ chối).
- Sửa thông tin công trình chỉ khi chưa thanh toán. Lưu form chỉ ghi ô vừa đổi.
- Thao tác duyệt gửi kèm "dấu bộ ảnh" đang xem; ảnh vừa đổi thì máy chủ báo 409, phải tải lại rồi mới duyệt.

## 4. Ảnh và tiền

### 4.1 Ảnh hợp lệ
Một ảnh **không được tính tiền** khi có ít nhất một lỗi:
- Trùng ảnh đã nộp ở hồ sơ khác.
- Không đọc được giờ chụp; chụp quá 30 ngày (tính tới lúc gửi); giờ chụp ở tương lai.
- Giờ in trên ảnh lệch giờ chụp thật.
- Không có vị trí.

Ảnh chụp lại gần như cùng khung với ảnh đã có trong hồ sơ: không nhận. Mỗi hồ sơ tối đa 20 ảnh, mỗi ảnh tối đa 20MB.

### 4.2 Tiền một hồ sơ (cấu hình, mặc định)
| Số ảnh hợp lệ | Tiền |
| --- | --- |
| Dưới 5 | 0đ |
| Đúng 5 | 35.000đ |
| Từ 6 | 50.000đ |
| Chỉ chụp bên ngoài | tối đa 35.000đ |
| Có video (và đã được tiền) | cộng 10.000đ |

- **Giá chụp lại lúc gửi duyệt**: đổi giá ở Cấu hình không làm đổi hồ sơ đã gửi.
- Người kiểm duyệt / admin sửa giá được (hồ sơ đã duyệt), bắt buộc ghi lý do.
- Thưởng / trừ là khoản riêng của CTV, cộng vào lần thanh toán sau.

### 4.3 Thanh toán CTV
- CTV có từ **5 hồ sơ đã duyệt** thì vào danh sách "đủ điều kiện". Kế toán trả gộp mọi hồ sơ đang chờ cộng thưởng / trừ.
- Chưa đủ 5 vẫn trả được nếu chọn "ngoại lệ" và ghi lý do.
- Lập phiếu gửi kèm tổng tiền đang thấy; số liệu vừa đổi thì máy chủ từ chối (409), tránh trả nhầm.
- Phiếu chi chụp lại số tài khoản lúc tạo; đổi ngân hàng sau không làm đổi phiếu cũ. Phiếu đã huỷ không tải biên lai được.
- Số tài khoản trong danh sách hiện che (••••9152); trang thanh toán hiện đủ.

### 4.4 Chặn chụp trùng công trình
Mỗi công trình chỉ nhận 1 hồ sơ trong 30 ngày, bán kính 50m (cấu hình). Khi gửi duyệt, máy tìm hồ sơ gần đó: ảnh giống hệt hoặc AI so ảnh chắc từ 0,6 thì là trùng. App báo "Chưa gửi được: công trình này đã có người chụp ngày …"; hồ sơ Messenger trùng thì tự chuyển Từ chối. **Thẩm định viên không bị chặn** (xem 2.2).

## 5. Nhà thầu

- **Nguồn**: đăng ký qua form (Lark), tự đăng ký trên app, và tên / SĐT trên biển hiệu do CTV chụp.
- **Trạng thái**: Đã xác minh / Chưa xác minh (tách khỏi Nguồn).
- **Tự khớp**: nhóm ảnh CTV có tên biển hiệu trùng tên đúng 1 nhà thầu đăng ký (bỏ dấu, bỏ chữ Công ty / TNHH...), SĐT không trùng ai, thì gộp vào nhà thầu đó.
- **Gộp tay / Tách**: admin, người kiểm duyệt. Chỉ gộp dòng có từ ảnh CTV vào nhà thầu khác. Tách thì không tự khớp lại nữa.
- Bản đồ dùng cùng khoá nhà thầu: lọc một nhà thầu thì ra cả công trình đã gộp.

### 5.1 Đồng bộ xuống Lark và báo cáo
- **Xuống Lark Base** (bảng nhà thầu của Decox): mỗi ngày 1 lần lúc 2:00, và 2 phút sau mỗi lần khởi động máy chủ. Lỗi thì thử lại sau 30 phút, tối đa 3 lần.
  - Khớp dòng có sẵn theo SĐT (chuẩn về số 0…, 9–11 số), không có SĐT thì theo tên. Không tạo dòng trùng; dòng trống được điền trước.
  - Chỉ ghi các cột: Tên nhà thầu, Người đại diện, Loại hình, Số điện thoại, Vai trò. Cột chọn chỉ nhận lựa chọn đã có trong Base. Ô SĐT chỉ ghi 1 số.
  - **Tên viết thường**, chỉ viết hoa chữ đầu câu và tên riêng; chữ viết tắt giữ nguyên (TNHH, XD…). Ví dụ "CÔNG TY TNHH XÂY DỰNG HÙNG PHÁT" → "Công ty TNHH xây dựng Hùng Phát".
- **Báo cáo vào nhóm Lark**: thứ 2 và thứ 5 lúc 8:30, đếm nhà thầu mới từ lần báo trước, tổng số, chia theo nguồn (ảnh CTV, form, app), 8 nhà thầu mới nhất, nút "Xem danh sách nhà thầu". Tên trong thẻ theo cùng luật viết thường. Địa chỉ webhook chỉ để trong cấu hình máy chủ.

## 6. Thẩm định
- 9 tiêu chí, mỗi tiêu chí 0–4 sao, kèm ghi chú. Mỗi thẩm định viên 1 phiếu / hồ sơ.
- Thẩm định viên thấy công trình chờ duyệt, trả lại, đã duyệt, đã thanh toán (rộng hơn sale, sale chỉ thấy đã duyệt); không thấy tiền, ngân hàng, SĐT nhà thầu.
- Admin và sale xem tổng hợp điểm của các phiếu.

## 7. Bản đồ
- Một kiểu bản đồ Vietmap cho mọi vai trò, chỉ trong Việt Nam.
- Màu ghim: của tôi xanh dương, đã có người chụp vàng, chụp lại được (quá hạn) xanh lá. Chú thích phải đúng màu thật.
- Bản đồ công khai: không hiện thông tin CTV / nhà thầu khi bật "Ẩn thông tin CTV, nhà thầu".

## 8. Luật làm giao diện và sửa lỗi (skill `ra-loi-vuathau`)

Rút từ những lỗi anh/chị phải góp ý nhiều lần. Áp dụng cho mọi thay đổi web và app.

### 8.1 Luật cứng
1. **Không tự viết chữ lên giao diện.** Chỉ được hiện: chữ có trong thiết kế / slide / lời anh chị; nhãn ô, nút, cột, tab; số liệu thật; câu báo lỗi, thành công, rỗng, xác nhận xoá. Tiêu đề trang đúng bằng tên trên menu. Không khẩu hiệu, không đoạn giải thích dưới tiêu đề, không câu dẫn ("Bạn là ai? Chọn 1 ô để tiếp tục"), không ghi chú trong ngoặc, không mô tả dưới thẻ khi tên đã đủ hiểu. Thấy cần giải thích thì hỏi; được duyệt thì dùng dấu (?) rê chuột, không đặt đoạn văn lên trang.
2. **Sửa một chỗ là sửa mọi chỗ.** Cùng một dữ liệu hiện ở danh sách, chi tiết, phiếu chi, báo cáo, Excel, app: tìm hết và sửa hết.
3. **Làm đúng y mẫu.** Có ảnh / thiết kế / slide thì chụp bản mới đặt cạnh mẫu để so: thứ tự, chữ, cỡ, màu, khoảng cách. Gạch chéo trong slide nghĩa là xoá.
4. **Chỉ làm đúng phạm vi.** Không tự thêm tính năng, nút, cột, khối. Ý tưởng thêm thì đề xuất, không làm.
5. **Một khái niệm một tên** trên web và app (bảng trạng thái mục 3). Cùng loại chữ cùng cỡ.
6. **Phần tử của trình duyệt theo nền**: thanh cuộn, select, ô ngày trên nền tối phải tối theo; không hở dải màu quanh ảnh, camera, bản đồ.
7. **Mọi danh sách đủ trạng thái**: đang tải, lỗi kèm Thử lại, rỗng, không tìm thấy, có dữ liệu. Mọi thao tác có câu báo kết quả.
8. **Không hiện mã nội bộ** (cho_duyet, mess_…, null, NaN). Tiền dạng 35.000đ, ngày dd/mm/yyyy.
9. **Góp ý mâu thuẫn thì hỏi.** Chỉ comment "done" khi đã lên bản chạy và đã chụp kiểm đúng chỗ đó.
10. **Kéo code mới về trước khi sửa và deploy**, không đè code người khác.
11. **Slide báo cáo xếp đợt mới nhất lên đầu.**

### 8.2 Quy trình
- **Rà lỗi**: đồng bộ code → đọc luồng màn hình → API → dữ liệu → các màn khác hiện cùng dữ liệu → chụp mọi màn ở 375 và 1280 (app 360 và 390, sáng và tối) → kiểm lại từng lỗi trước khi báo → báo kèm kịch bản cụ thể.
- **Làm theo slide góp ý**: đọc hết ảnh, chữ, khoanh đỏ, gạch chéo, comment → lập bảng slide / yêu cầu nguyên văn / màn hình / đã làm chưa → làm đúng phạm vi → chụp so với ảnh slide → deploy khi được bảo → chụp lại trên bản chạy → comment "done".
- **Trước khi báo xong**: chạy kiểm tra (Go: vet + test; web: eslint + build; app: format + analyze + test + guard), soi lại diff theo luật cứng, liệt kê mọi chữ mới thêm lên giao diện.
- **Phải hỏi trước**: đổi cách tính tiền, quyền, trạng thái, số ảnh tối thiểu; thêm chữ giải thích, đổi tên gọi; sửa / xoá dữ liệu thật; commit, push, deploy, phát hành APK.

### 8.3 Mẫu báo cáo
1. Một câu kết: rà / sửa bao nhiêu, đã lên bản chạy chưa.
2. Đã sửa: màn nào · trước sai gì · giờ ra sao (lỗi tiền, mất dữ liệu lên đầu).
3. Chữ mới thêm lên giao diện: nguyên văn, màn nào, lấy từ đâu.
4. Cần anh/chị quyết.
5. Chưa kiểm được và lý do.

## 9. Cần anh/chị quyết

Đây là những chỗ code hiện tại lệch nhau hoặc chưa có luật rõ. Anh/chị ghi lựa chọn vào từng dòng; mình sẽ sửa file này cho khớp rồi mới làm theo.

| # | Câu hỏi | Hiện tại | Đề xuất |
| --- | --- | --- | --- |
| 1 | Các câu giải thích dưới tiêu đề trang web (Nhân viên, Cấu hình, Báo cáo, Nhật ký, Duyệt công trình, CTV, Nhà thầu, Nhà thầu dùng app, Thanh toán, Đánh giá app) và câu "Bạn là ai? Chọn 1 ô để tiếp tục", mô tả dưới các ô đăng nhập | đang hiện | bỏ hết, chỉ giữ con số ("16 nhà thầu") |
| 2 | Tổng sao thẩm định khi có phiếu chấm thiếu tiêu chí | máy chủ lấy trung bình tổng từng phiếu, web lấy trung bình từng tiêu chí: ra hai số khác nhau | tổng = cộng trung bình từng tiêu chí, bỏ tiêu chí chưa chấm |
| 3 | Tự gộp ảnh CTV vào nhà thầu trùng tên | gộp cả vào nhà thầu chưa xác minh | chỉ tự gộp vào nhà thầu đã xác minh; chưa xác minh thì chỉ gợi ý để admin bấm Gộp |
| 4 | Thẩm định viên chọn ô Cộng tác viên lúc đăng nhập | lần sau ô CTV sáng sẵn nhưng vẫn bị đưa vào Thẩm định | theo đúng ô đang sáng |
| 5 | App đăng nhập chỉ bằng SĐT, không OTP | ai biết SĐT là vào được, thấy tiền và ngân hàng của CTV | xác nhận giữ như vậy, hoặc lên kế hoạch thêm OTP |
| 6 | Một lô ảnh bị máy chủ từ chối (ví dụ 1 ảnh quá 20MB) | bỏ cả lô 4 ảnh | giữ ảnh, gửi lại từng ảnh, chỉ bỏ đúng ảnh lỗi |
| 7 | "Chụp từ" ở trang Nhà thầu | đang là ngày chụp gần nhất | ngày chụp đầu tiên |
| 8 | Khoá thẩm định viên ở trang Nhân viên | khoá luôn tài khoản CTV | đổi thành "Tắt quyền thẩm định" |
| 9 | Thao tác thẩm định, gộp / tách nhà thầu | không ghi nhật ký | ghi vào Nhật ký thao tác |
| 10 | Admin lập phiếu chi | không được (chỉ kế toán, người kiểm duyệt) | giữ theo Phân quyền v0.5 |
| 11 | Kế toán sửa thưởng / trừ | không được (chỉ người kiểm duyệt, admin) | giữ theo Phân quyền v0.5 |
| 12 | Thẩm định viên vào web chỉ bằng SĐT | ai biết SĐT là xem được danh sách CTV, nhà thầu | thêm mật khẩu hoặc OTP cho ô Thẩm định trên web |
| 13 | Luật viết thường tên nhà thầu | mới áp cho Lark Base và thẻ báo cáo; web, app vẫn viết hoa chữ đầu mỗi từ | áp cùng một luật cho web và app |
| 14 | Cột "Khu vực thi công" trong Lark Base | đang để trống | điền từ khu vực các công trình của nhà thầu |
| 15 | Trang Công trình của thẩm định viên trên web | thẻ tiền hiện 0đ | ẩn thẻ tiền với thẩm định viên |
| 16 | Câu "Không cần mật khẩu…" dưới ô Cộng tác viên, Nhà thầu | đang hiện (đã bỏ ở ô Thẩm định) | bỏ luôn cho đồng bộ |
