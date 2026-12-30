# Kiểm thử thật trên Tecno CM5 — 2026-12-30

Thiết bị: TECNO CM5, serial 138412552J008284, Android 16/API 36. PC Wi-Fi 192.168.2.21, điện thoại Wi-Fi 192.168.2.8. API dùng HTTP nội bộ `http://192.168.2.21:5080`; `/api/health` từ PC trả 200/status=ok. Không dùng adb reverse hoặc localhost cho kết nối API trên điện thoại.

## Cài và chạy

```powershell
flutter run -d 138412552J008284 --no-pub --dart-define=API_BASE_URL=http://192.168.2.21:5080
```

Build debug thành công (assembleDebug 44.2s), cài APK 6.2s, app khởi chạy bằng Impeller/Vulkan. Đã thao tác trực tiếp giao diện Android qua ADB và quan sát cả cây accessibility lẫn ảnh màn hình. Không thêm test hook hoặc thay code app để bỏ qua đăng nhập/API.

## Luồng và kết quả quan sát

| Luồng | Kết quả trên điện thoại |
|---|---|
| Công thức công khai | Danh sách hiện Trứng luộc, 10 phút, 1 khẩu phần. Nhập tìm kiếm `Tr`, chọn loại Món đơn giản vẫn thấy đúng món. Chi tiết có 2 quả Trứng gà và 3 bước từ backend; đi qua đủ Bước 1/3 → 3/3. |
| Khách dùng tính năng cá nhân | Kiểm tra nguyên liệu yêu cầu đăng nhập; sau đăng xuất, cả Tủ lạnh và Đi chợ đều yêu cầu đăng nhập. Khách vẫn xem được danh sách Công thức. |
| Đăng ký/đăng nhập | Tạo tài khoản thử riêng qua UI trên HTTP nội bộ. Đăng ký thành công chuyển sang đăng nhập; đăng nhập xong quay lại đúng màn Kiểm tra nguyên liệu, thấy cần 2/có 0/thiếu 2 quả. Mật khẩu chỉ giữ trong bộ nhớ khi nhập thử; không lưu vào repo. |
| Tủ lạnh thêm/sửa/xóa | Chọn Trứng gà từ danh mục API, thêm 2 quả/hạn 2026-12-31; UI tải lại đúng. Sửa thành 3 quả và bỏ hạn dùng; UI tải lại 3 quả/Chưa đặt. Xóa có xác nhận, tủ trở về trống. |
| Đi chợ từ phần thiếu | Chọn phần thiếu 2 quả, thêm thành công một mục. Mở Đi chợ thấy cần mua 2 quả. Ô thực mua ban đầu trống. Nhập 1 và xác nhận → danh sách trống; quay lại check tự thấy cần 2/có 1/thiếu 1. |
| Sửa số cần mua | Thêm phần thiếu còn lại 1 quả; sửa số cần mua thành 2. Xác nhận thực mua chỉ 1, server cộng đúng 1: check thành cần 2/có 2/thiếu 0. Không cộng theo số dự kiến 2. |
| Xóa mục đi chợ | Tạo lại mục thử từ check sau nấu, xóa có xác nhận; danh sách trở về trống. |
| Đã nấu khi chưa đủ | Với tồn 1 quả, mở Đã nấu và xác nhận. API từ chối; UI hiện “Tủ không đủ nguyên liệu; chưa trừ tồn.” và cần 2/có 1/thiếu 1, không hiện thành công. |
| Lần đang chờ qua cold start | Force-stop rồi mở lại app: vẫn đăng nhập; mở Đã nấu thấy lần xác nhận trước đang được giữ và nút Thử lại. Secure storage đã hoạt động qua khởi động process thật. |
| Mất Wi-Fi | Tạm tắt Wi-Fi trước khi gửi lại lần đang chờ. UI báo không kết nối được máy chủ, giữ pending, không báo thành công. Wi-Fi được khôi phục ngay trong finally và route LAN được xác minh lại. Không đổi trạng thái dữ liệu di động. |
| Đã nấu khi đủ | Sau khi mua thêm 1 quả, thử lại lần đang chờ. Máy chủ xác nhận thành công lúc 2026-12-30 15:45:07.308994 giờ máy; tủ tải lại 0 quả. |
| Receipt qua cold start | Force-stop/mở lại lần nữa, vào Đã nấu: hiện lại thành công cùng đúng thời điểm 15:45:07.308994; có nút xác nhận lần nấu mới, không tự tạo lần mới khi mở màn. |
| Đăng xuất qua cold start | Đăng xuất, force-stop/mở lại: không tự đăng nhập. Tủ lạnh/Đi chợ yêu cầu đăng nhập. Công thức vẫn hiện Trứng luộc. |

## Dọn dữ liệu và trạng thái cuối

Đã xóa dòng tủ quantity=0 và các mục đi chợ do tài khoản thử tạo qua giao diện/API của chính app. Hai danh sách đều trống trước khi đăng xuất. Tài khoản thử và dấu nấu thành công vẫn còn vì hợp đồng không có endpoint xóa tài khoản/dấu nấu; không dùng SQL hay sửa backend để dọn.

Đã đăng xuất tài khoản thử, xóa thông tin đăng nhập thử khỏi bộ nhớ công cụ, khôi phục Wi-Fi và để app mở sẵn ở tab Công thức trên Tecno. Phiên flutter run kết thúc khi cố ý force-stop cho cold-start test; bản app đã cài vẫn đang chạy sau khi mở lại bằng activity Android. Không gỡ app hoặc xóa dữ liệu ứng dụng.

## Kiểm tra và giới hạn

Chạy lại `flutter analyze` sau đợt kiểm thử:

```text
Analyzing bep_co_san...
No issues found! (ran in 5.9s)
```

Không tái hiện lỗi app trong các luồng trên; không cần sửa file Dart, package hoặc cấu hình Android ở lượt này. Chỉ thêm/cập nhật tài liệu báo cáo.

Mất Wi-Fi được thử trước khi gửi, chưa mô phỏng riêng tình huống server đã commit nhưng phản hồi bị rơi trên điện thoại. Replay cùng ID không trừ lần hai đã được kiểm thử qua adapter Flutter với backend thật ở checkpoint N1-7 trước đó; không nhận đó là kiểm thử đứt mạng sau commit trên Tecno. Chưa thử cưỡng bức lỗi keystore, SQL khóa 15 giây/503 hoặc hai điện thoại thao tác đồng thời. Không thay backend, không commit/push.
