# Bàn giao Flutter N1-5 → N1-6 → N1-7

Ngày 2026-12-30. Chỉ thay đổi trong repo `bep_co_san`; không sửa backend, migration hoặc cấu hình database; không commit/push. Các task được tích hợp và kiểm tra theo thứ tự. Hợp đồng nhận từ người dùng được lưu tại `api-contracts-n1-5-to-n1-7.md`.

## Chức năng

**N1-5:** Tab Tủ lạnh đọc tồn thật, chọn nguyên liệu từ danh mục công khai, thêm, sửa số lượng/hạn dùng, xóa rồi tải lại sau khi server xác nhận. Kiểm tra nguyên liệu từ chi tiết món hiển thị lượng cần/có/thiếu và đơn vị server trả. Xử lý 409 khi công thức thiếu/sai dữ liệu nguyên liệu; không coi danh sách rỗng là đủ.

**N1-6:** Chọn các dòng thiếu để đặt số cần mua, không cộng dồn khi gửi lại. Tab Đi chợ xem/sửa/xóa. Đã mua yêu cầu nhập số thực mua, không tự lấy số dự kiến. Chỉ receipt 200 hợp lệ mới làm mới đi chợ/tủ lạnh/đối chiếu công thức. Mua ít vẫn xóa mục theo hợp đồng; kiểm tra lại vẫn hiện lượng thiếu còn lại, không tự tạo mục đi chợ mới.

**N1-7:** Nút Đã nấu trên màn hướng dẫn mở bước xác nhận. Chỉ gửi cooked sau khi người dùng đồng ý; khóa nút lúc chờ. UUID v4 được lưu an toàn trước khi gửi, tách theo API/tài khoản/công thức; thử lại, quay lại màn hình hoặc khởi động lại giữ cùng requestId. Lưu cả receipt thành công để mở lại không tự nấu thêm. Lần nấu mới phải xác nhận rõ ràng và dùng mã mới. 409 hiển thị check từ server; 503/mất phản hồi giữ mã cũ. Chỉ receipt 200 khớp mới báo thành công và phát tín hiệu tải lại tồn. Nếu chưa lưu được receipt sau 200, giữ kết quả đã xác nhận, cho thử lưu lại và chặn tạo lần nấu mới.

Các tính năng cá nhân dùng lại đăng nhập, token an toàn và API_BASE_URL. Khách vẫn xem công thức/hướng dẫn; khi kiểm tra tồn, vào Tủ lạnh/Đi chợ hoặc xác nhận đã nấu thì yêu cầu đăng nhập. Không gửi UserId, không in token, không lưu mật khẩu, không tính/trừ/cộng tồn trên client. Không dùng sampleRecipes làm dữ liệu dự phòng. Mọi dữ liệu giả chỉ nằm trong test.

## File frontend thay đổi trong N1-5/N1-6/N1-7

| Nhóm | File | Mục đích |
|---|---|---|
| Nối luồng hiện có | `lib/main.dart`, `lib/screens/recipes_screen.dart`, `lib/screens/recipe_detail_screen.dart`, `lib/screens/cooking_screen.dart` | Truyền dịch vụ cá nhân, nối hai tab, kiểm tra nguyên liệu, xác nhận đã nấu |
| Phiên/HTTP dùng chung | `lib/services/auth_controller.dart`, `lib/services/personal_api_client.dart`, `lib/services/personal_services.dart`, `lib/widgets/personal_feature_gate.dart` | Dùng token hiện có; xử lý 401 trước body; cập nhật các màn sau ACK; cô lập lần nấu theo phiên |
| N1-5 | `lib/models/fridge.dart`, `lib/services/fridge_repository.dart`, `lib/services/fridge_api.dart`, `lib/services/fridge_controller.dart`, `lib/screens/fridge_screen.dart`, `lib/screens/recipe_ingredients_screen.dart` | Mapping danh mục/tồn/check, CRUD, định lượng và ngày hạn dùng |
| N1-6 | `lib/models/shopping.dart`, `lib/services/shopping_api.dart`, `lib/services/shopping_controller.dart`, `lib/screens/shopping_screen.dart`, `lib/widgets/inventory_quantity_dialog.dart` | Mapping đi chợ/receipt, sửa/xóa/đã mua với số thực mua |
| N1-7 | `lib/models/cooking.dart`, `lib/services/cooking_api.dart`, `lib/services/cooking_attempt_store.dart`, `lib/services/cooking_controller.dart`, `lib/screens/cooking_confirmation_screen.dart` | Mapping cooked, giữ requestId/receipt, xác nhận/lỗi/thử lại |
| Dependency | `pubspec.yaml`, `pubspec.lock` | Thêm `uuid` cho requestId; dùng lại http/flutter_secure_storage đã có |

`recipe_ingredients_screen.dart` và `personal_services.dart` được mở rộng tiếp ở N1-6/N1-7. `auth_controller.dart` bổ sung withToken để widget không cần đọc token. Cấu hình INTERNET/HTTP debug được kiểm tra và giữ nguyên trong các task này; không mở HTTP release. Những thay đổi cũ của N1-3/N1-4 đã có trong workspace được giữ lại, không nhận là thay đổi mới của ba task này.

Test thêm/cập nhật:

- `test/services/fridge_api_test.dart`, `fridge_controller_test.dart`, `shopping_test.dart`, `cooking_test.dart`, `cooking_attempt_store_test.dart`.
- `test/screens/fridge_screen_test.dart`, `shopping_screen_test.dart`, `shopping_check_flow_test.dart`, `cooking_confirmation_test.dart`; cập nhật `auth_screen_test.dart` để dùng hai tab thật.
- `test/support/fake_fridge_repository.dart`, `live_account.dart`, `memory_cooking_store.dart`; dùng lại memory_token_store đã có.
- `test/live/n1_5_live_test.dart`, `n1_6_live_test.dart`, `n1_7_live_test.dart` (opt-in, gọi API thật).
- Tài liệu hợp đồng và ba kế hoạch tại `docs/superpowers/plans/2026-12-30-n1-{5,6,7}.md`, báo cáo này.

## Kết quả đã chạy

| Mốc | flutter analyze nguyên văn | Test |
|---|---|---|
| Sau N1-5 | `No issues found! (ran in 3.4s)` | 58 unit/widget pass; live N1-5 pass |
| Sau N1-6 | `No issues found! (ran in 3.4s)` | 62 unit/widget pass; live N1-6 pass |
| Sau N1-7 | `No issues found! (ran in 3.3s)` | `+71 ~3: All tests passed!`; live N1-7 chạy riêng pass |

Ba live test bị skip có chủ ý trong bộ test mock; từng live test đã được bật chạy riêng tại checkpoint tương ứng.

Biên dịch Android debug thành công (exit 0): `flutter build apk --debug --no-pub --dart-define=API_BASE_URL=http://192.168.2.21:5080`. Kết quả: `√ Built build\app\outputs\flutter-apk\app-debug.apk` (assembleDebug 149.2s). APK tại `build/app/outputs/flutter-apk/app-debug.apk`; chưa cài/chạy trên Tecno.

Backend thật đang trả lời tại `http://192.168.2.21:5080` (IP Wi-Fi PC kiểm tra bằng Get-NetIPAddress; chạy profile wifi hiện có bằng --no-build). Kết quả công khai đã gọi lại:

- `/api/health`: HTTP 200, `{"status":"ok","service":"BepCoSan"}`.
- `/api/recipes`: HTTP 200, một món có recipeId=trung_luoc, name=Trứng luộc, category=Món đơn giản, cookTimeMinutes=10, servings=1.
- `/api/recipes/trung_luoc`: HTTP 200, cần 2 quả Trứng gà, có 3 bước nấu theo thứ tự.
- `/api/ingredients`: HTTP 200, danh mục có trung_ga/Trứng gà/quả.

**Live N1-5:** Tài khoản thử mới có tủ rỗng. POST 2 quả thành công; POST trùng 409; PUT thay thành 3 quả và hạn 2030-01-10; đọc lại xác nhận đúng; check món cần 2, có 3, đủ; DELETE rồi tủ rỗng.

**Live N1-6:** Check thiếu 2 quả. POST đi chợ 2 lần vẫn chỉ cần 2. Xác nhận thực mua 1 → receipt 200, đi chợ rỗng, tủ có 1. Gửi bought lại →404, tồn không tăng thêm. Check mới cần 2/có 1/thiếu 1.

**Live N1-7:** Tủ rỗng → cooked 409 insufficient_ingredients. Bổ sung đúng lượng server trả, thử lại cùng pending requestId →200. Gửi lại →200/isReplay=true, cùng cookedAt; tủ vẫn quantity=0, không trừ hai lần. Gọi công thức vắng với mã đó cũng bị từ chối, không báo thành công.

Các dòng tủ/đi chợ thuộc tài khoản thử do kiểm thử tạo đã được dọn qua API. Tài khoản thử và dấu xác nhận nấu thành công còn lại vì hợp đồng không có endpoint xóa tài khoản/dấu nấu. Không dùng SQL hay sửa backend để dọn. Email/mật khẩu/token thử không ghi ra file hoặc log.

## Trạng thái thiết bị tại checkpoint ban đầu

`flutter devices` chỉ thấy Windows/Chrome/Edge, không thấy Tecno CM5. Chưa chạy app/hot restart, chưa kiểm tra mất Wi-Fi hoặc kill process thật, chưa kiểm tra secure storage qua khởi động lại thật trên Tecno. Unit/widget test bao phủ retry/reopen/khóa nút/lỗi lưu trữ và hiển thị thiếu ở kích thước 360×800; đây không phải thử nghiệm phần cứng.

## Bổ sung: đã kiểm thử thật trên Tecno

Sau khi người dùng kết nối lại điện thoại cùng ngày, đã cài/chạy thành công trên TECNO CM5, Android 16, bằng URL LAN nói trên. Danh sách/chi tiết công thức, đăng ký/đăng nhập, tủ lạnh CRUD/hạn dùng, đi chợ thêm/sửa/xóa/mua một phần, check thiếu/đủ, cooked thiếu/thành công, mất Wi-Fi, pending/receipt và phiên đăng nhập qua cold start, đăng xuất qua cold start đều đã được thao tác trên máy thật.

Mua 1 trong số cần 2 → check vẫn thiếu 1. Mua thêm 1 → check đủ 2. Xác nhận nấu thành công → tồn 0; cold start vẫn hiện receipt cùng thời điểm 15:45:07.308994. Đã dọn tủ/đi chợ thử, đăng xuất và để app mở sẵn tab Công thức. `flutter analyze` chạy lại: `No issues found! (ran in 5.9s)`.

Chi tiết kết quả và phần chưa mô phỏng: [Kiểm thử Tecno CM5](tecno-cm5-check-2026-12-30.md). Không cần sửa code app trong lượt kiểm thử thiết bị; chỉ cập nhật tài liệu.

## Chạy lại

PC và điện thoại dùng cùng Wi-Fi; backend phải chạy profile wifi. Trên điện thoại mở được `http://192.168.2.21:5080/api/health` trước khi chạy app. IP trên là IP đã kiểm tra tại máy này, không được hard-code trong Dart. Nếu Wi-Fi/IP đổi, lấy lại IPv4 của PC rồi thay URL trong lệnh.

```powershell
flutter devices
flutter run -d 138412552J008284 --dart-define=API_BASE_URL=http://192.168.2.21:5080
```

Dùng device ID thực tế mà flutter devices báo nếu khác ID Tecno đã biết. Đổi dart-define cần dừng app rồi flutter run lại với tham số mới. Chỉ sử dụng tài khoản thử trên HTTP nội bộ.

Kiểm thử mock và live (live tạo tài khoản thử riêng, có thể tạo dấu nấu thật trong tài khoản thử):

```powershell
flutter analyze
flutter test --no-pub --dart-define=API_BASE_URL=https://recipe-api.invalid
flutter test --no-pub --dart-define=API_BASE_URL=http://192.168.2.21:5080 --dart-define=RUN_LIVE_N15=true test/live/n1_5_live_test.dart
flutter test --no-pub --dart-define=API_BASE_URL=http://192.168.2.21:5080 --dart-define=RUN_LIVE_N16=true test/live/n1_6_live_test.dart
flutter test --no-pub --dart-define=API_BASE_URL=http://192.168.2.21:5080 --dart-define=RUN_LIVE_N17=true test/live/n1_7_live_test.dart
```
