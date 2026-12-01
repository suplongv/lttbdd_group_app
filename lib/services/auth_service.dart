import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import '../models/user_model.dart';
import 'firestore_service.dart';
import 'telemetry_service.dart';

/// Dịch vụ Xác thực người dùng (AuthService) kết nối trực tiếp với Firebase Authentication.
/// Hỗ trợ:
/// - Đăng nhập bằng Google (Google Sign-In trên Web & Mobile)
/// - Đăng nhập / Đăng ký bằng Email & Mật khẩu trên Firebase Auth
/// - Tài khoản Demo tích hợp sẵn ở chế độ Debug/Profile (ẩn hoàn toàn ở bản Release)
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  AuthService._internal() {
    _initFirebaseAuthListener();
  }

  final FirestoreService _firestoreService = FirestoreService();

  FirebaseAuth? get _firebaseAuth {
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  // Danh sách tài khoản Demo dự phòng (chỉ kích hoạt khi !kReleaseMode)
  final Map<String, _StoredUser> _users = {
    'demo@gmail.com': _StoredUser(
      password: 'password123',
      user: AppUser(
        uid: 'user_demo_01',
        email: 'demo@gmail.com',
        displayName: 'Nguyễn Văn Demo',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
    ),
    'admin@sochitieu.vn': _StoredUser(
      password: 'password123',
      user: AppUser(
        uid: 'user_admin_01',
        email: 'admin@sochitieu.vn',
        displayName: 'Chủ Quỹ Thông Thái',
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
      ),
    ),
  };

  AppUser? _currentUser;
  final _authStateController = StreamController<AppUser?>.broadcast();

  void _initFirebaseAuthListener() {
    try {
      final auth = _firebaseAuth;
      if (auth == null) return;

      if (auth.currentUser != null) {
        _currentUser = _mapFirebaseUser(auth.currentUser!);
      }

      auth.authStateChanges().listen((User? fbUser) {
        if (fbUser != null) {
          _currentUser = _mapFirebaseUser(fbUser);
          _authStateController.add(_currentUser);
        } else if (_currentUser != null && !_users.containsKey(_currentUser!.email)) {
          _currentUser = null;
          _authStateController.add(null);
        }
      });
    } catch (_) {
      // Bỏ qua trong môi trường test chưa khởi tạo Firebase
    }
  }

  AppUser _mapFirebaseUser(User fbUser, {String? fallbackName}) {
    final email = fbUser.email ?? '';
    final defaultName = email.isNotEmpty ? email.split('@').first : 'Người dùng';
    return AppUser(
      uid: fbUser.uid,
      email: email,
      displayName: (fbUser.displayName != null && fbUser.displayName!.trim().isNotEmpty)
          ? fbUser.displayName!.trim()
          : (fallbackName != null && fallbackName.trim().isNotEmpty
              ? fallbackName.trim()
              : defaultName),
      photoUrl: fbUser.photoURL,
      createdAt: fbUser.metadata.creationTime ?? DateTime.now(),
    );
  }

  void _syncProfileSafe(AppUser user) {
    unawaited(
      _firestoreService.upsertUserProfile(user).catchError((_) {}),
    );
    unawaited(TelemetryService().setUserId(user.uid));
  }

  AppUser? get currentUser => _currentUser;
  Stream<AppUser?> get authStateChanges => _authStateController.stream;

  /// Đăng nhập bằng tài khoản Google (Firebase Google Auth Provider)
  Future<AppUser> signInWithGoogle() async {
    final auth = _firebaseAuth;
    if (auth == null) {
      throw AuthException('Firebase chưa được khởi tạo. Vui lòng kiểm tra cấu hình.');
    }

    try {
      final googleProvider = GoogleAuthProvider();
      googleProvider.addScope('email');
      googleProvider.addScope('profile');
      googleProvider.setCustomParameters({'prompt': 'select_account'});

      UserCredential credential;
      if (kIsWeb) {
        credential = await auth.signInWithPopup(googleProvider);
      } else {
        credential = await auth.signInWithProvider(googleProvider);
      }

      final fbUser = credential.user;
      if (fbUser == null) {
        throw AuthException('Không lấy được thông tin tài khoản Google.');
      }

      _currentUser = _mapFirebaseUser(fbUser);
      _authStateController.add(_currentUser);
      _syncProfileSafe(_currentUser!);
      unawaited(TelemetryService().logLogin('google'));
      return _currentUser!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e));
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Đăng nhập Google không thành công: $e');
    }
  }

  /// Đăng nhập bằng Email và Mật khẩu
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    // 1. Hỗ trợ tài khoản Demo tích hợp sẵn ở chế độ non-release
    if (!kReleaseMode) {
      final storedDemo = _users[normalizedEmail];
      if (storedDemo != null && storedDemo.password == password) {
        await Future.delayed(const Duration(milliseconds: 300));
        _currentUser = storedDemo.user;
        _authStateController.add(_currentUser);
        return _currentUser!;
      }
    }

    // 2. Đăng nhập qua Firebase Authentication thật
    final auth = _firebaseAuth;
    if (auth != null) {
      try {
        final credential = await auth.signInWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
        if (credential.user != null) {
          _currentUser = _mapFirebaseUser(credential.user!);
          _authStateController.add(_currentUser);
          _syncProfileSafe(_currentUser!);
          unawaited(TelemetryService().logLogin('email'));
          return _currentUser!;
        }
      } on FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      }
    }

    if (!kReleaseMode && _users.containsKey(normalizedEmail)) {
      throw AuthException('Mật khẩu không chính xác. Vui lòng thử lại.');
    }
    throw AuthException('Không tìm thấy tài khoản với email này.');
  }

  /// Đăng ký tài khoản mới bằng Email và Mật khẩu
  Future<AppUser> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (password.length < 6) {
      throw AuthException('Mật khẩu phải có độ dài ít nhất 6 ký tự.');
    }

    final auth = _firebaseAuth;
    if (auth != null) {
      try {
        final credential = await auth.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
        final fbUser = credential.user;
        if (fbUser != null) {
          final cleanName = displayName.trim().isEmpty ? 'Người dùng mới' : displayName.trim();
          await fbUser.updateDisplayName(cleanName);
          _currentUser = _mapFirebaseUser(fbUser, fallbackName: cleanName);
          _authStateController.add(_currentUser);
          _syncProfileSafe(_currentUser!);
          unawaited(TelemetryService().logSignUp('email'));
          return _currentUser!;
        }
      } on FirebaseAuthException catch (e) {
        if (kReleaseMode ||
            (e.code != 'operation-not-allowed' && e.code != 'configuration-not-found')) {
          throw AuthException(_mapFirebaseAuthError(e));
        }
      }
    }

    if (kReleaseMode) {
      throw AuthException('Không thể đăng ký tài khoản vào lúc này. Vui lòng thử lại.');
    }

    if (_users.containsKey(normalizedEmail)) {
      throw AuthException('Email này đã được sử dụng bởi một tài khoản khác.');
    }

    final newUser = AppUser(
      uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
      email: normalizedEmail,
      displayName: displayName.trim().isEmpty ? 'Người dùng mới' : displayName.trim(),
      createdAt: DateTime.now(),
    );

    _users[normalizedEmail] = _StoredUser(
      password: password,
      user: newUser,
    );

    _currentUser = newUser;
    _authStateController.add(_currentUser);
    return newUser;
  }

  /// Gửi email khôi phục mật khẩu
  Future<void> sendPasswordResetEmail({required String email}) async {
    final normalizedEmail = email.trim().toLowerCase();
    final auth = _firebaseAuth;
    final isDemoAccount = !kReleaseMode && _users.containsKey(normalizedEmail);

    if (auth != null && !isDemoAccount) {
      try {
        await auth.sendPasswordResetEmail(email: normalizedEmail);
        return;
      } on FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      }
    }

    if (!isDemoAccount) {
      throw AuthException('Không tìm thấy tài khoản với email này.');
    }
  }

  /// Đăng xuất tài khoản
  Future<void> signOut() async {
    final auth = _firebaseAuth;
    if (auth != null) {
      try {
        await auth.signOut();
      } catch (_) {}
    }
    _currentUser = null;
    _authStateController.add(null);
    unawaited(TelemetryService().setUserId(null));
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không chính xác.';
      case 'wrong-password':
        return 'Mật khẩu không chính xác. Vui lòng thử lại.';
      case 'email-already-in-use':
        return 'Email này đã được sử dụng bởi một tài khoản khác.';
      case 'invalid-email':
        return 'Địa chỉ email không hợp lệ.';
      case 'weak-password':
        return 'Mật khẩu quá yếu (tối thiểu 6 ký tự).';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return 'Bạn đã đóng cửa sổ đăng nhập Google.';
      case 'popup-blocked':
        return 'Trình duyệt đã chặn cửa sổ bật lên (Popup). Vui lòng cho phép Popup để đăng nhập Google.';
      case 'unauthorized-domain':
        return 'Tên miền hiện tại chưa được cấp phép trong Firebase Console (Authentication > Settings > Authorized domains).';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Phương thức đăng nhập này chưa được bật trong Firebase Console (Authentication > Sign-in method > Google / Email).';
      case 'network-request-failed':
        return 'Lỗi kết nối mạng. Vui lòng kiểm tra Internet và thử lại.';
      default:
        return e.message ?? 'Đã xảy ra lỗi xác thực Firebase (${e.code}).';
    }
  }
}

class _StoredUser {
  final String password;
  final AppUser user;

  _StoredUser({required this.password, required this.user});
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}
