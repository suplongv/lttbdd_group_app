# Workspace Rules: Sổ Chi Tiêu & Quỹ Tiết Kiệm (Flutter)

## 1. Môi trường Windows & Đường dẫn có dấu tiếng Việt
- Đường dẫn workspace hiện tại (`d:\projects làm app`) chứa ký tự UTF-8 có dấu (`à`), gây lỗi đếm byte LSP khiến `flutter analyze` thoát với mã `255`.
- Luôn dùng `dart analyze lib test` để kiểm tra tĩnh và `flutter test --no-pub` để chạy test.
- Luôn dùng `flutter pub get` / `flutter pub add` (không dùng `dart pub get` / `dart pub add`) để không làm mất `flutter_web_plugins` trong `.dart_tool/package_config.json`.
- Khi cần build/phát hành chính thức (Android Gradle, iOS, CMake), ưu tiên di chuyển hoặc đổi tên thư mục sang đường dẫn ASCII không dấu.

## 2. Quy tắc nghiệp vụ Tích lũy Cộng dồn theo Tháng
- Ứng dụng không sử dụng ví nạp/rút kiểu MoMo; không có thao tác "Nạp tiền" hay "Rút tiền" thủ công khỏi quỹ.
- Người dùng nhập tổng **Thu nhập đầu tháng** qua `setMonthlyIncome` (id `monthly_income_YYYY_MM`, `categoryId: 'monthly_income'`).
- Cuối tháng (và tạm tính trong tháng), phần dư của tháng được tính tự động bằng `Thu nhập tháng - Tổng chi tiêu tháng` và cộng dồn với toàn bộ các tháng trước (`MonthlyAccumulationSummary.cumulativeTotal`).
- Tiến độ `SavingsGoal` là mốc tham chiếu tự động tính từ `totalAccumulatedSavings` qua `progressForAmount(...)`.
- Dữ liệu người dùng phải được cô lập theo `uid` thông qua `ChangeNotifierProxyProvider<AuthProvider, ExpenseProvider>` và `setCurrentAppUser` / `setCurrentUser`.

## 3. Kiểm chứng tích hợp Firebase
- Không đánh đồng sự tồn tại của `firebase_options.dart` / `Firebase.initializeApp()` với việc dữ liệu đã lưu trên Cloud.
- Luôn kiểm tra `pubspec.yaml` (`firebase_auth`, `cloud_firestore`) và code thực tế trong `lib/services/` và `lib/providers/` để xác nhận dữ liệu đang lưu trên RAM (In-Memory) hay trên Firebase thật.
- Khi dùng `firebase_auth` / `cloud_firestore` trong môi trường unit/widget test không khởi tạo Firebase native, luôn bọc `Firebase.apps.isNotEmpty` an toàn để giữ khả năng test offline với tài khoản Demo.
