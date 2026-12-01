# Tạo file APK mà không cần cài gì lên máy tính

Dự án này viết bằng **Flutter**, không phải Expo/React Native, nên **Expo EAS Build không dùng được** cho nó
(EAS chỉ build ứng dụng React Native/Expo). Chuyển sang Expo nghĩa là viết lại toàn bộ ứng dụng và làm mất
phần đọc số liệu thật của máy (RAM, pin, nhiệt), nên mình không làm vậy.

Cách thay thế miễn phí và tương đương EAS: nhờ **GitHub** build APK trên máy chủ của họ (GitHub Actions).
Bạn chỉ cần trình duyệt web. Mất khoảng 20–30 phút cho lần đầu.

## Bước 1. Tạo tài khoản GitHub
1. Vào https://github.com/signup, đăng ký bằng email, xác nhận email.

## Bước 2. Tạo kho chứa mã (repository)
1. Đăng nhập, bấm dấu **+** góc trên bên phải, chọn **New repository**.
2. Repository name: `smoothphone-ai`.
3. Chọn **Public** (để link tải APK mở được trên điện thoại mà không cần đăng nhập). Chọn Private nếu bạn không muốn ai thấy mã; khi đó phải đăng nhập GitHub trên điện thoại để tải.
4. Bấm **Create repository**.

## Bước 3. Tải mã nguồn lên
1. Giải nén file `smoothphone_ai.zip` trên máy tính, mở thư mục `smoothphone_ai` ra.
2. Trên trang repository vừa tạo, bấm **uploading an existing file**.
3. Chọn **toàn bộ nội dung bên trong** thư mục `smoothphone_ai` (không phải cả thư mục, không phải file zip) và kéo thả vào trang. Phải có đủ các mục: `lib`, `native`, `scripts`, `test`, `pubspec.yaml`, `.github`...
4. Đợi tải xong rồi bấm **Commit changes**.

> Thư mục `.github` là thư mục ẩn, một số máy không hiện. Nếu sau khi tải lên **không thấy** `.github` trong repository:
> bấm **Add file > Create new file**, gõ tên `.github/workflows/build-apk.yml` (gõ dấu `/` sẽ tự tạo thư mục),
> mở file `.github/workflows/build-apk.yml` trong thư mục đã giải nén bằng Notepad, copy toàn bộ nội dung dán vào, bấm **Commit changes**.
> (Windows: bật Xem > Hiển thị > Mục ẩn. Mac: bấm Cmd+Shift+. để hiện file ẩn.)

## Bước 4. Chạy build
1. Bấm tab **Actions** của repository. Nếu thấy nút "I understand my workflows, go ahead and enable them" thì bấm.
2. Bên trái chọn **Build Android APK**, bấm **Run workflow**, rồi **Run workflow** màu xanh.
   (Nếu bạn vừa commit lên nhánh `main`, nó có thể đã tự chạy sẵn.)
3. Đợi khoảng 10–20 phút. Biểu tượng vàng xoay là đang chạy, dấu ✓ xanh là xong, dấu ✗ đỏ là lỗi.

## Bước 5. Lấy link tải APK
Khi có dấu ✓ xanh:
1. Về trang chính của repository, nhìn cột bên phải mục **Releases**, bấm vào bản mới nhất (tên "SmoothPhone AI - bản build 1").
2. Phần **Assets**, bấm **SmoothPhoneAI.apk**. Đây là link tải trực tiếp, bạn có thể mở thẳng trên điện thoại.
   (Bản dự phòng: trong trang của lần chạy ở tab Actions, mục **Artifacts** có `SmoothPhoneAI-apk`, tải về là file zip chứa APK, cần đăng nhập GitHub.)

## Bước 6. Cài lên điện thoại Samsung
1. Mở link tải APK bằng Chrome hoặc Samsung Internet trên điện thoại, bấm tải. Nếu máy cảnh báo "tệp này có thể gây hại", chọn **Vẫn tải**.
2. Mở file vừa tải (thông báo tải xong hoặc app **Tệp của tôi** > Tải xuống).
3. Máy hỏi quyền cài từ nguồn này: bấm **Cài đặt** rồi bật **Cho phép từ nguồn này**, quay lại bấm **Cài đặt**.
4. Nếu hiện cảnh báo **Google Play Protect**, bấm **Chi tiết** > **Vẫn cài đặt**. Cảnh báo này xuất hiện vì APK ký bằng khóa thử nghiệm, không phải vì có virus.
5. Bấm **Mở**. Xong.

## Nếu build bị lỗi (dấu ✗ đỏ)
1. Bấm vào lần chạy bị đỏ, bấm bước có dấu ✗ để xem log.
2. Chụp màn hình hoặc copy ~30 dòng cuối của log và gửi cho mình, mình sẽ sửa mã.
   Đây là lần biên dịch thật đầu tiên của dự án nên có thể còn lỗi nhỏ.

## Lưu ý
- Bản APK này ký bằng khóa thử nghiệm: cài lên điện thoại của bạn được, nhưng chưa nộp lên Google Play được.
- Máy Samsung thường chặn đọc mức dùng CPU toàn máy. Ứng dụng sẽ ghi rõ "không khả dụng" thay vì hiện số giả.
