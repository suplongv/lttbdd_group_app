# Sổ Chi Tiêu & Tích Lũy Cộng Dồn Thông Minh (`vn.sochitieu.app`)

Ứng dụng quản lý thu chi cá nhân đa nền tảng (Flutter + Firebase Authentication + Cloud Firestore), hoạt động theo mô hình nhập **Thu nhập đầu tháng** và tự động khấu trừ chi tiêu cuối tháng để **cộng dồn tiền tích lũy qua các tháng**.

## Cấu hình Firebase & Giám sát
- **Project ID**: `quytietkiem-1206f`
- **Database**: Cloud Firestore `(default)` tại vùng `asia-southeast1` (đã bật Offline Persistence)
- **Định danh chính thức**: `vn.sochitieu.app` (Android, iOS, macOS)
- **Giám sát**: `firebase_crashlytics` (Android/iOS/macOS) & `firebase_analytics`
- **Chính sách bảo mật**: Tích hợp sẵn trong ứng dụng ([`PrivacyPolicyScreen`](lib/screens/privacy_policy_screen.dart)) và bản Web tại `/privacy-policy` ([`web/privacy-policy.html`](web/privacy-policy.html))

## Chạy và kiểm thử cục bộ
1. Cài dependencies (luôn dùng `flutter pub`, không dùng `dart pub`):
   ```powershell
   flutter pub get
   ```
2. Kiểm tra mã nguồn & chạy test (trên Windows nếu đường dẫn có dấu tiếng Việt):
   ```powershell
   flutter test --no-pub
   dart analyze lib test
   ```
3. Chạy trên Chrome:
   ```powershell
   flutter run -d chrome --no-pub
   ```

## Hướng dẫn đóng gói & xuất bản (Release)
1. **Đổi tên thư mục dự án sang đường dẫn ASCII không dấu** (sau khi đóng IDE) để tránh lỗi Gradle/CMake/LSP:
   ```powershell
   Rename-Item -Path "D:\projects làm app" -NewName "projects_lam_app"
   ```
2. **Tạo Release Keystore cho Android**:
   ```powershell
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Sau đó sao chép `android/key.properties.example` thành `android/key.properties` và điền mật khẩu keystore.
3. **Build phát hành & Deploy Web Hosting**:
   ```powershell
   flutter build appbundle --release
   flutter build web --release --no-pub
   firebase deploy --only hosting --project quytietkiem-1206f --non-interactive
   ```
