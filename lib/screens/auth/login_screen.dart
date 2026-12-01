import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/save_for_you_logo.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage!),
          backgroundColor: AppColors.expenseRed,
        ),
      );
    }
  }

  void _fillDemoAndLogin() async {
    _emailController.text = 'demo@gmail.com';
    _passwordController.text = 'password123';
    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.loginDemo();
    if (!mounted) return;

    if (success) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage!),
          backgroundColor: AppColors.expenseRed,
        ),
      );
    }
  }

  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController(text: _emailController.text.trim());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.creamBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Quên mật khẩu?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppColors.darkGreen),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nhập email của bạn để nhận liên kết khôi phục mật khẩu:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'Email của bạn',
                filled: true,
                fillColor: AppColors.authInputFill,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailCtrl.text.trim();
              if (email.isNotEmpty) {
                final authProvider = context.read<AuthProvider>();
                final ok = await authProvider.resetPassword(email: email);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Đã gửi hướng dẫn khôi phục mật khẩu vào $email'
                          : (authProvider.errorMessage ?? 'Không thể gửi email khôi phục')),
                      backgroundColor: ok ? AppColors.darkGreen : AppColors.expenseRed,
                    ),
                  );
                }
              }
            },
            child: const Text('Gửi yêu cầu'),
          ),
        ],
      ),
    );
  }

  InputDecoration _pillInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 16, right: 10),
        child: Icon(prefixIcon, color: AppColors.textSecondary, size: 21),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 46, minHeight: 24),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.authInputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: AppColors.authInputBorder, width: 1.1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: AppColors.darkGreen, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: AppColors.expenseRed, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: AppColors.expenseRed, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SaveForYouLogo(size: 50, showDarkBox: false, fontSize: 18),
                  const SizedBox(height: 18),
                  const Text(
                    'Chào mừng trở lại!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tiếp tục hành trình tiết kiệm của bạn',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Email
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _pillInputDecoration(
                      hintText: 'Email',
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Vui lòng nhập email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  // Mật khẩu
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: _pillInputDecoration(
                      hintText: 'Mật khẩu',
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textSecondary,
                            size: 21,
                          ),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Vui lòng nhập mật khẩu';
                      }
                      if (val.length < 6) {
                        return 'Mật khẩu phải từ 6 ký tự';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showForgotPasswordDialog,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Quên mật khẩu?',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Nút Đăng nhập
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: authProvider.isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: authProvider.isLoading
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                          : const Text(
                        'Đăng nhập',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Dải phân cách "Hoặc"
                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.dividerColor.withValues(alpha: 0.7))),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'Hoặc',
                          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.dividerColor.withValues(alpha: 0.7))),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Nút Đăng nhập Google nguyên bản của bạn
                  SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: authProvider.isLoading
                          ? null
                          : () async {
                        final success = await authProvider.signInWithGoogle();
                        if (!mounted) return;
                        if (success) {
                          if (context.mounted) {
                            Navigator.of(context).popUntil((route) => route.isFirst);
                          }
                        } else if (authProvider.errorMessage != null) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(authProvider.errorMessage!),
                                backgroundColor: AppColors.expenseRed,
                              ),
                            );
                          }
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.authInputFill,
                        foregroundColor: AppColors.darkGreen,
                        side: const BorderSide(color: AppColors.authInputBorder, width: 1.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _GoogleGLogo(size: 20),
                          SizedBox(width: 10),
                          Text(
                            'Đăng nhập bằng Google',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Nút Đăng ký viền mảnh
                  SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: authProvider.isLoading
                          ? null
                          : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RegisterScreen()),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.authInputFill,
                        foregroundColor: AppColors.darkGreen,
                        side: const BorderSide(color: AppColors.authInputBorder, width: 1.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: const Text(
                        'Đăng ký',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: authProvider.isLoading ? null : _fillDemoAndLogin,
                      child: const Text(
                        'Trải nghiệm nhanh với tài khoản Demo',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.greetingGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleGLogo extends StatelessWidget {
  final double size;
  const _GoogleGLogo({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleGLogoPainter(),
      ),
    );
  }
}

class _GoogleGLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    // 1. Đỏ (Cung trên)
    final Paint redPaint = Paint()..color = const Color(0xFFEA4335);
    final Path redPath = Path()
      ..moveTo(12.0, 5.0)
      ..cubicTo(14.86, 5.0, 17.15, 6.04, 18.81, 7.55)
      ..lineTo(22.18, 4.18)
      ..cubicTo(19.5, 1.68, 16.07, 0.0, 12.0, 0.0)
      ..cubicTo(7.33, 0.0, 3.27, 2.68, 1.25, 6.6)
      ..lineTo(5.17, 9.64)
      ..cubicTo(6.12, 6.94, 8.81, 5.0, 12.0, 5.0)
      ..close();
    canvas.drawPath(redPath, redPaint);

    // 2. Xanh dương (Thanh ngang và cung bên phải)
    final Paint bluePaint = Paint()..color = const Color(0xFF4285F4);
    final Path bluePath = Path()
      ..moveTo(23.49, 12.27)
      ..cubicTo(23.49, 11.48, 23.41, 10.73, 23.3, 10.0)
      ..lineTo(12.0, 10.0)
      ..lineTo(12.0, 14.51)
      ..lineTo(18.47, 14.51)
      ..cubicTo(18.18, 15.99, 17.31, 17.24, 16.0, 18.12)
      ..lineTo(19.83, 21.09)
      ..cubicTo(22.07, 19.02, 23.49, 15.92, 23.49, 12.27)
      ..close();
    canvas.drawPath(bluePath, bluePaint);

    // 3. Xanh lá (Cung dưới)
    final Paint greenPaint = Paint()..color = const Color(0xFF34A853);
    final Path greenPath = Path()
      ..moveTo(12.0, 24.0)
      ..cubicTo(15.89, 24.0, 19.16, 22.71, 21.48, 20.58)
      ..lineTo(17.65, 17.61)
      ..cubicTo(16.27, 18.54, 14.34, 19.0, 12.0, 19.0)
      ..cubicTo(8.81, 19.0, 6.12, 17.06, 5.16, 14.36)
      ..lineTo(1.24, 17.41)
      ..cubicTo(3.25, 21.32, 7.31, 24.0, 12.0, 24.0)
      ..close();
    canvas.drawPath(greenPath, greenPaint);

    // 4. Vàng (Cung bên trái)
    final Paint yellowPaint = Paint()..color = const Color(0xFFFBBC05);
    final Path yellowPath = Path()
      ..moveTo(5.16, 14.36)
      ..cubicTo(4.91, 13.62, 4.77, 12.83, 4.77, 12.0)
      ..cubicTo(4.77, 11.17, 4.91, 10.38, 5.16, 9.64)
      ..lineTo(1.25, 6.6)
      ..cubicTo(0.45, 8.21, 0.0, 10.05, 0.0, 12.0)
      ..cubicTo(0.0, 13.95, 0.45, 15.79, 1.24, 17.41)
      ..lineTo(5.16, 14.36)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}