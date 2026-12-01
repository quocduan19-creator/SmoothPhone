# Build file APK cho SmoothPhone AI

Mã nguồn này **chưa được biên dịch** trong môi trường tạo ra nó (không có Flutter SDK / Android SDK).
Đã kiểm tra tĩnh: cú pháp, import, dependency. Lần build đầu trên máy bạn là lần biên dịch thật đầu tiên.

## 1. Cài công cụ (một lần)

| Công cụ | Ghi chú |
|---|---|
| Flutter SDK **3.27 trở lên** | https://docs.flutter.dev/get-started/install (kèm Dart 3.6+) |
| Android Studio | Cài để có Android SDK, Command-line Tools và JDK đi kèm |
| Android SDK Platform 34/35 + Build-Tools | Android Studio > Settings > Android SDK |

Sau đó chạy và sửa mọi mục có dấu ✗ liên quan đến Android:

```bash
flutter doctor -v
flutter doctor --android-licenses     # bấm y để chấp nhận tất cả giấy phép
```

## 2. Tạo cấu hình Android

Giải nén `smoothphone_ai.zip`, mở terminal trong thư mục `smoothphone_ai`:

```bash
# macOS / Linux
./scripts/setup.sh
```
```powershell
# Windows PowerShell
.\scripts\setup.ps1
# nếu bị chặn chạy script:
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1
```

Script sẽ: tạo thư mục `android/` bằng Flutter của bạn, đặt applicationId `com.smoothphone.ai`,
đổi tên hiển thị thành "SmoothPhone AI", cài cầu nối `MainActivity.kt` rồi chạy `flutter pub get`.
Mã Dart trong `lib/` không bị động tới. Chạy lại cần thêm `--force` (hoặc `-Force`), vì sẽ xóa `android/`.

## 3. Kiểm tra rồi build

```bash
flutter analyze
flutter test
flutter build apk --release
```

Muốn file nhỏ hơn cho từng kiến trúc CPU: `flutter build apk --release --split-per-abi`
(ra 3 file; điện thoại hiện đại dùng `app-arm64-v8a-release.apk`).

## 4. Lấy file APK

Sau khi build xong, terminal in dòng dạng `✓ Built build/app/outputs/flutter-apk/app-release.apk`.

- Đường dẫn: `smoothphone_ai/build/app/outputs/flutter-apk/app-release.apk`
- Windows: mở thư mục bằng `explorer build\app\outputs\flutter-apk`
- macOS: `open build/app/outputs/flutter-apk`

Cài lên điện thoại:

1. **Qua USB:** bật Tùy chọn nhà phát triển > Gỡ lỗi USB, cắm máy, chạy `flutter install` (hoặc `adb install -r build/app/outputs/flutter-apk/app-release.apk`).
2. **Chép tay:** gửi file `.apk` sang điện thoại (Drive, cáp, Zalo...), mở file và cho phép "Cài đặt ứng dụng không rõ nguồn" cho ứng dụng đang mở file.

## 5. Ký bằng khóa riêng (chỉ cần khi đưa lên Google Play)

Mặc định bản release được ký bằng khóa debug: cài thử được, **không nộp lên Google Play được**. Để tạo khóa riêng:

```bash
keytool -genkey -v -keystore ~/smoothphone-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Tạo `android/key.properties` (đã nằm trong `.gitignore`, đừng commit):

```
storePassword=<mật khẩu>
keyPassword=<mật khẩu>
keyAlias=upload
storeFile=/đường/dẫn/tới/smoothphone-upload.jks
```

Rồi sửa `android/app/build.gradle.kts` theo hướng dẫn chính thức, vì cú pháp thay đổi theo phiên bản Flutter:
https://docs.flutter.dev/deployment/android#sign-the-app
Giữ file `.jks` và mật khẩu ở nơi an toàn; mất khóa là không cập nhật được ứng dụng đã phát hành.

## Lỗi thường gặp

| Triệu chứng | Cách xử lý |
|---|---|
| `flutter: command not found` | Thêm thư mục `flutter/bin` vào PATH, mở lại terminal |
| `Because smoothphone_ai requires SDK version >=3.6.0` | Flutter cũ: chạy `flutter upgrade` |
| `Android sdkmanager not found` / `Unable to locate Android SDK` | `flutter config --android-sdk <đường dẫn SDK>` hoặc mở Android Studio để cài SDK |
| `Android license status unknown` | `flutter doctor --android-licenses` |
| Lỗi Gradle về phiên bản Java / `Unsupported class file major version` | Dùng JDK 17: `flutter config --jdk-dir "<thư mục jbr của Android Studio>"` |
| Lần build đầu rất lâu, treo ở "Running Gradle task" | Bình thường, Gradle đang tải thư viện (vài phút). Cần có mạng |
| setup báo "không thấy com.smoothphone.ai" | Mở `android/app/build.gradle(.kts)`, đổi tay `namespace` và `applicationId` thành `"com.smoothphone.ai"` |
| `Unresolved reference` ở `MainActivity.kt` | Package phải khớp: dòng đầu file là `package com.smoothphone.ai` và `namespace` trong Gradle cũng vậy |
| `flutter analyze` báo vài cảnh báo (`info`) | Là gợi ý style, không chặn build. Lỗi `error` mới cần sửa; gửi mình nguyên văn để mình sửa |

## Lưu ý về điều bạn sẽ thấy trên máy thật

- Ứng dụng không xin quyền đặc biệt nào, `AndroidManifest.xml` giữ nguyên mặc định của Flutter.
- Mức dùng CPU toàn máy thường **không có** trên Android 8 trở lên (hệ điều hành chặn `/proc/stat`); màn hình sẽ ghi rõ "không khả dụng".
- Nhiệt độ pin và trạng thái nhiệt chỉ có nếu hệ điều hành cung cấp (nhiệt độ pin: có; trạng thái nhiệt: Android 10+).
- Bản này nhắm tới Android. Muốn build iOS: `./scripts/setup.sh --ios` trên macOS có Xcode. Cầu nối Swift chưa được thử với template iOS mới nhất của Flutter nên có thể cần chỉnh.
