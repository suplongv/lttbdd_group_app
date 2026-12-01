import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Chính Sách Bảo Mật',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Color(0xFF223B20),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF223B20), Color(0xFF335830)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sổ Chi Tiêu & Tích Lũy Cộng Dồn',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Định danh: vn.sochitieu.app • Cập nhật: 01/12/2026',
                    style: TextStyle(color: Color(0xFFD6E6B8), fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildPolicySection(
              icon: Icons.badge_outlined,
              title: '1. Thông tin thu thập',
              body:
                  '• Thông tin tài khoản: Email, tên hiển thị và ảnh đại diện (khi đăng nhập bằng Google Sign-In) thông qua Firebase Authentication.\n'
                  '• Dữ liệu bạn tự nhập: Thu nhập đầu tháng, các khoản chi tiêu hằng ngày, mục chi tiêu mẫu và mục tiêu tích lũy tham chiếu.',
            ),
            _buildPolicySection(
              icon: Icons.verified_user_outlined,
              title: '2. Lưu trữ bảo mật & Cô lập dữ liệu',
              body:
                  '• Dữ liệu thu chi của mỗi tài khoản được lưu tách biệt theo mã người dùng (uid) trên Cloud Firestore vùng asia-southeast1 và được bảo vệ bằng Security Rules.\n'
                  '• Chúng tôi tuyệt đối không bán, không chia sẻ hoặc khai thác dữ liệu tài chính cá nhân của bạn cho mục đích quảng cáo.',
            ),
            _buildPolicySection(
              icon: Icons.analytics_outlined,
              title: '3. Giám sát sự cố & Phân tích ẩn danh',
              body:
                  '• Ứng dụng tích hợp Firebase Crashlytics và Firebase Analytics nhằm phát hiện lỗi kỹ thuật và cải thiện độ ổn định.\n'
                  '• Không ghi nhận số tiền giao dịch hay ghi chú cá nhân vào nhật ký lỗi.',
            ),
            _buildPolicySection(
              icon: Icons.delete_sweep_outlined,
              title: '4. Quyền kiểm soát & Xóa dữ liệu',
              body:
                  '• Bạn có thể xuất toàn bộ dữ liệu ra file CSV hoặc PDF bất kỳ lúc nào.\n'
                  '• Chức năng "Đặt lại dữ liệu ban đầu" trong mục Tài khoản cho phép xóa toàn bộ giao dịch trên Cloud Firestore ngay lập tức.',
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPolicySection({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF223B20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF223B20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade800, height: 1.5),
          ),
        ],
      ),
    );
  }
}
