# Windows PowerShell: tạo cấu hình Android bằng Flutter SDK rồi cài cầu nối Kotlin.
#   .\scripts\setup.ps1          # chỉ Android (đủ để build APK)
#   .\scripts\setup.ps1 -Force   # tạo lại android/ (xóa thư mục android/ hiện có)
# Nếu bị chặn chạy script: powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1
param([switch]$Force)
$ErrorActionPreference = 'Stop'

Set-Location (Split-Path -Parent $PSScriptRoot)

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Không tìm thấy Flutter. Cài tại https://docs.flutter.dev/get-started/install rồi chạy lại.'
}
if ((Test-Path 'android') -and -not $Force) {
  throw 'Thư mục android/ đã tồn tại. Dùng -Force nếu muốn tạo lại (sẽ xóa android/).'
}

$utf8 = New-Object System.Text.UTF8Encoding $false
function Edit-File($path, $pattern, $replacement) {
  $full = (Resolve-Path $path).Path
  $text = [System.IO.File]::ReadAllText($full)
  [System.IO.File]::WriteAllText($full, ($text -replace $pattern, $replacement), $utf8)
}

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('spai_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
  $proj = Join-Path $tmp 'smoothphone_ai'
  Write-Host '==> Tạo khung dự án bằng Flutter (android)'
  flutter create --no-pub --org com.smoothphone --project-name smoothphone_ai --platforms=android $proj | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'flutter create thất bại.' }

  if (Test-Path 'android') { Remove-Item 'android' -Recurse -Force }
  Copy-Item (Join-Path $proj 'android') -Destination 'android' -Recurse
  if (-not (Test-Path '.metadata'))  { Copy-Item (Join-Path $proj '.metadata')  '.metadata' }
  if (-not (Test-Path '.gitignore')) { Copy-Item (Join-Path $proj '.gitignore') '.gitignore' }
} finally {
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host '==> Đặt applicationId/namespace = com.smoothphone.ai'
foreach ($f in 'android/app/build.gradle', 'android/app/build.gradle.kts') {
  if (Test-Path $f) { Edit-File $f 'com\.smoothphone\.smoothphone_ai' 'com.smoothphone.ai' }
}

Write-Host '==> Cài cầu nối Kotlin'
foreach ($d in 'android/app/src/main/kotlin', 'android/app/src/main/java') {
  if (Test-Path $d) { Remove-Item $d -Recurse -Force }
}
$ktDir = 'android/app/src/main/kotlin/com/smoothphone/ai'
New-Item -ItemType Directory -Path $ktDir -Force | Out-Null
Copy-Item 'native/android/MainActivity.kt' "$ktDir/MainActivity.kt"

Write-Host '==> Đặt tên hiển thị trong AndroidManifest'
Edit-File 'android/app/src/main/AndroidManifest.xml' 'android:label="[^"]*"' 'android:label="SmoothPhone AI"'

Write-Host '==> flutter pub get'
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get thất bại.' }

$patched = Get-ChildItem 'android/app' -Filter 'build.gradle*' | Select-String -Pattern 'com.smoothphone.ai' -SimpleMatch
if (-not $patched) {
  throw "Không thấy com.smoothphone.ai trong android/app/build.gradle*. Xem BUILD_APK.md mục 'Lỗi thường gặp'."
}

Write-Host ''
Write-Host 'Xong. Tiếp theo:'
Write-Host '  flutter analyze; flutter test'
Write-Host '  flutter build apk --release'
