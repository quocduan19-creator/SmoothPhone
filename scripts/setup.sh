#!/usr/bin/env bash
# Tạo cấu hình Android (Gradle, Manifest...) bằng chính Flutter SDK của bạn,
# rồi cài cầu nối Kotlin của SmoothPhone AI. Chạy một lần cho mỗi bản tải mới.
#
#   ./scripts/setup.sh          # chỉ Android (đủ để build APK)
#   ./scripts/setup.sh --ios    # thêm iOS (cần macOS + Xcode để build)
#   ./scripts/setup.sh --force  # tạo lại android/ (xóa thư mục android/ hiện có)
set -euo pipefail

WITH_IOS=0
FORCE=0
for arg in "$@"; do
  case "$arg" in
    --ios) WITH_IOS=1 ;;
    --force) FORCE=1 ;;
    *) echo "Tùy chọn không hợp lệ: $arg"; exit 2 ;;
  esac
done

cd "$(dirname "$0")/.."

command -v flutter >/dev/null 2>&1 || {
  echo "Không tìm thấy Flutter. Cài tại https://docs.flutter.dev/get-started/install rồi chạy lại."
  exit 1
}

if [ -d android ] && [ "$FORCE" -ne 1 ]; then
  echo "Thư mục android/ đã tồn tại. Dùng --force nếu muốn tạo lại (sẽ xóa android/)."
  exit 1
fi

PLATFORMS="android"
[ "$WITH_IOS" -eq 1 ] && PLATFORMS="android,ios"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "==> Tạo khung dự án bằng Flutter ($PLATFORMS)"
flutter create --no-pub --org com.smoothphone --project-name smoothphone_ai \
  --platforms="$PLATFORMS" "$TMP/smoothphone_ai" >/dev/null

# Chỉ lấy thư mục nền tảng; không đụng tới lib/, test/, pubspec.yaml của bạn.
rm -rf android
cp -R "$TMP/smoothphone_ai/android" android
if [ "$WITH_IOS" -eq 1 ]; then
  rm -rf ios
  cp -R "$TMP/smoothphone_ai/ios" ios
fi
[ -f .metadata ] || cp "$TMP/smoothphone_ai/.metadata" .metadata
[ -f .gitignore ] || cp "$TMP/smoothphone_ai/.gitignore" .gitignore

echo "==> Đặt applicationId/namespace = com.smoothphone.ai"
for f in android/app/build.gradle android/app/build.gradle.kts; do
  if [ -f "$f" ]; then
    sed -i.bak 's/com\.smoothphone\.smoothphone_ai/com.smoothphone.ai/g' "$f"
    rm -f "$f.bak"
  fi
done

echo "==> Cài cầu nối Kotlin"
rm -rf android/app/src/main/kotlin android/app/src/main/java
mkdir -p android/app/src/main/kotlin/com/smoothphone/ai
cp native/android/MainActivity.kt android/app/src/main/kotlin/com/smoothphone/ai/MainActivity.kt

echo "==> Đặt tên hiển thị trong AndroidManifest"
MANIFEST=android/app/src/main/AndroidManifest.xml
sed -i.bak 's/android:label="[^"]*"/android:label="SmoothPhone AI"/' "$MANIFEST"
rm -f "$MANIFEST.bak"

if [ "$WITH_IOS" -eq 1 ]; then
  echo "==> Cài cầu nối Swift (xem BUILD_APK.md về lưu ý template iOS mới)"
  cp native/ios/AppDelegate.swift ios/Runner/AppDelegate.swift
fi

echo "==> flutter pub get"
flutter pub get

# Kiểm tra nhanh cấu hình đã vá đúng chưa.
grep -rq "com.smoothphone.ai" android/app/build.gradle* || {
  echo "CẢNH BÁO: không thấy com.smoothphone.ai trong android/app/build.gradle*. Xem BUILD_APK.md mục 'Lỗi thường gặp'."
  exit 1
}

echo
echo "Xong. Tiếp theo:"
echo "  flutter analyze && flutter test"
echo "  flutter build apk --release"
