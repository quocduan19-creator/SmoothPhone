# SmoothPhone AI – Smart Performance Optimizer

Ứng dụng Flutter (Android + iOS) đọc **số liệu thật** của thiết bị, phân tích nguyên nhân giật lag
và đưa ra hướng dẫn. Không cần API key, không thu thập dữ liệu cá nhân, không có quyền nhạy cảm.

## Chạy thử

```bash
./scripts/setup.sh        # Windows: .\scripts\setup.ps1. Tạo android/ bằng Flutter SDK + cài cầu nối Kotlin
flutter analyze
flutter test
flutter run               # máy thật hoặc emulator Android
flutter build apk --release
```

Hướng dẫn đầy đủ, cách lấy `app-release.apk` và xử lý lỗi: xem **BUILD_APK.md**.
Không muốn cài gì lên máy tính? Build APK trên cloud bằng GitHub Actions: xem **HUONG_DAN_BUILD_CLOUD.md**.
Yêu cầu: Flutter >= 3.27 (Dart >= 3.6). iOS: `./scripts/setup.sh --ios` trên macOS có Xcode.

## Cấu trúc

```
lib/
  core/        theme (đen + Emerald), định dạng số
  models/      DeviceSnapshot (mọi chỉ số đều nullable), Finding
  services/    device_service (platform channel), analyzer (luật phân tích), assistant_engine (trợ lý on-device)
  state/       DeviceController (đọc định kỳ 2 giây, lịch sử biểu đồ, cảnh báo)
  screens/     Dashboard, Smart Boost, Giám sát, Lưu trữ, Pin, Gaming, Trợ lý AI
  widgets/     GlassCard, RingGauge, MetricChart, FindingTile
native/android/MainActivity.kt  cầu nối Kotlin (setup.sh chép vào android/)
native/ios/AppDelegate.swift    cầu nối Swift (chỉ khi setup.sh --ios)
scripts/                        setup.sh, setup.ps1: tạo cấu hình Android
test/                           unit test cho Analyzer, DeviceSnapshot, AssistantEngine
```

## Ma trận khả năng thật (Android vs iOS)

| Chức năng | Android | iOS |
|---|---|---|
| Tên thiết bị | Hãng + model | Mã model (vd. iPhone15,2); iOS ẩn tên người dùng |
| RAM tổng | Có | Có |
| RAM đang dùng / trống (toàn hệ thống) | Có (ActivityManager) | **Không** – iOS không cho ứng dụng đọc |
| CPU toàn hệ thống | Thường **không** (Android 8+ chặn /proc/stat); hiển thị nếu máy cho đọc | **Không** |
| Số nhân CPU | Có | Có |
| Dung lượng lưu trữ | Có | Có |
| Phân loại ảnh/video/tệp | Chưa (cần quyền media; MVP không xin quyền) | Không |
| Mức pin, đang sạc | Có | Có |
| Nhiệt độ pin, tình trạng pin | Có | **Không** |
| Trạng thái nhiệt hệ thống | Có (Android 10+) | Có (ProcessInfo.thermalState) |
| Chế độ tiết kiệm pin | Có | Có |
| Mở trang cài đặt hệ thống | Pin / Lưu trữ / Ứng dụng | Chỉ cài đặt của chính app |
| Xóa cache | Chỉ cache của chính app | Chỉ cache của chính app |

Khi OS không cung cấp, giao diện hiển thị "Không khả dụng" kèm lý do, **không** dùng dữ liệu giả.

## Cam kết trung thực (đã áp dụng trong code)

- Smart Boost **không** giải phóng RAM, **không** đóng ứng dụng khác. Thao tác thật duy nhất:
  xóa cache của chính app. Bảng Trước/Sau là các lần đo lại thật; mục RAM được ghi chú là biến động tự nhiên.
- Storage Cleaner chỉ phân tích và hướng dẫn, không tự xóa tệp của người dùng.
- Gaming Assistant không đo và không hứa tăng FPS; chỉ hiển thị nhiệt độ/pin/RAM nếu OS cho phép.
- Trợ lý AI là bộ luật chạy trên máy, trả lời từ số liệu thật; thiếu dữ liệu thì nói thẳng.
- Không xin quyền đặc biệt (không cần thêm permission trong AndroidManifest/Info.plist).
- Lỗi đọc dữ liệu hiện thông báo và nút "Thử lại"; không trả số giả khi lỗi.

## Trạng thái kiểm tra – đọc kỹ

Mã nguồn được viết trong môi trường **không có Flutter SDK, Android SDK, Xcode** và không có mạng để cài,
nên **chưa được biên dịch hay chạy** trên máy thật/emulator/simulator. Cụ thể:

- Chưa chạy `flutter analyze`, `flutter test`, hay build thử Android/iOS. Có thể còn lỗi biên dịch nhỏ
  (phiên bản package, API Flutter) cần sửa ở lần chạy đầu.
- Kotlin và Swift chưa được biên dịch.
- Chưa kiểm tra hiển thị trên nhiều kích thước màn hình và Dark Mode (giao diện hiện cố định tối).
- `scripts/setup.sh` đã kiểm tra cú pháp bash; `setup.ps1` chưa chạy thử.
- Đã kiểm tra tĩnh: import, dependency, cân bằng ngoặc. Chưa thể xác nhận bằng trình biên dịch.

Hãy chạy `./scripts/setup.sh && flutter analyze && flutter test` rồi gửi lại lỗi (nếu có) để mình sửa.

## Hướng phát triển thương mại

Phân loại dung lượng qua MediaStore/PhotoKit (xin quyền đúng cách), lưu lịch sử bằng SQLite,
thông báo nền (WorkManager/BGTaskScheduler), đa ngôn ngữ (l10n), icon/splash, chính sách quyền riêng tư,
và hiệu chỉnh ngưỡng cảnh báo bằng dữ liệu thực tế.
