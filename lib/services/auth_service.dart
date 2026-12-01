import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../models/user_model.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final fb.FirebaseAuth _firebaseAuth = fb.FirebaseAuth.instance;

  AppUser? _mapFirebaseUser(fb.User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: (user.displayName != null && user.displayName!.isNotEmpty)
          ? user.displayName!
          : 'Người dùng',
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );
  }

  AppUser? get currentUser => _mapFirebaseUser(_firebaseAuth.currentUser);

  Stream<AppUser?> get authStateChanges {
    return _firebaseAuth.authStateChanges().map(_mapFirebaseUser);
  }

  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final user = _mapFirebaseUser(credential.user);
      if (user == null) {
        throw AuthException('Không lấy được dữ liệu tài khoản sau khi đăng nhập.');
      }
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_handleFirebaseAuthError(e));
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Đã xảy ra lỗi không xác định. Vui lòng thử lại.');
    }
  }

  Future<AppUser> signInAsDemo() async {
    const demoEmail = 'demo@gmail.com';
    const demoPass = 'password123';

    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: demoEmail,
        password: demoPass,
      );
      return _mapFirebaseUser(credential.user)!;
    } catch (_) {
      try {
        final credential = await _firebaseAuth.createUserWithEmailAndPassword(
          email: demoEmail,
          password: demoPass,
        );
        final user = credential.user;
        if (user != null) {
          await user.updateDisplayName('Tài khoản Demo');
          await user.reload();
          return _mapFirebaseUser(_firebaseAuth.currentUser)!;
        }
      } catch (_) {}

      return AppUser(
        uid: 'demo_user_guest',
        email: demoEmail,
        displayName: 'Tài khoản Demo',
        createdAt: DateTime.now(),
      );
    }
  }

  Future<AppUser> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final fbUser = credential.user;
      if (fbUser == null) {
        throw AuthException('Đăng ký không thành công.');
      }

      final trimmedName = displayName.trim().isEmpty ? 'Người dùng mới' : displayName.trim();
      await fbUser.updateDisplayName(trimmedName);
      await fbUser.reload();

      final updatedUser = _firebaseAuth.currentUser;
      return _mapFirebaseUser(updatedUser)!;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_handleFirebaseAuthError(e));
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Đã xảy ra lỗi không xác định. Vui lòng thử lại.');
    }
  }

  Future<AppUser?> updateDisplayName(String displayName) async {
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser == null) return null;

    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return currentUser;

    try {
      await fbUser.updateDisplayName(trimmed);
      await fbUser.reload();
      return _mapFirebaseUser(_firebaseAuth.currentUser);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_handleFirebaseAuthError(e));
    }
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_handleFirebaseAuthError(e));
    }
  }

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await _firebaseAuth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (fb.PhoneAuthCredential credential) async {
        await _firebaseAuth.signInWithCredential(credential);
      },
      verificationFailed: (fb.FirebaseAuthException e) {
        onError(_handleFirebaseAuthError(e));
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  Future<AppUser> signInWithOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = fb.PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) throw AuthException('Đăng nhập thất bại.');
      return _mapFirebaseUser(user)!;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_handleFirebaseAuthError(e));
    }
  }

  Future<AppUser> signInWithGoogle() async {
    try {
      final googleProvider = fb.GoogleAuthProvider();
      fb.UserCredential userCredential;

      if (kIsWeb) {
        // Trên Web: Dùng Cửa sổ Popup đăng nhập chuẩn của Firebase
        userCredential = await _firebaseAuth.signInWithPopup(googleProvider);
      } else {
        // Trên Android / Desktop
        userCredential = await _firebaseAuth.signInWithProvider(googleProvider);
      }

      final user = userCredential.user;
      if (user == null) {
        throw AuthException('Đăng nhập Google thất bại.');
      }
      return _mapFirebaseUser(user)!;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_handleFirebaseAuthError(e));
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Đã xảy ra lỗi khi đăng nhập Google: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }

  String _handleFirebaseAuthError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không chính xác.';
      case 'email-already-in-use':
        return 'Địa chỉ email này đã được sử dụng bởi một tài khoản khác.';
      case 'invalid-email':
        return 'Địa chỉ email không đúng định dạng.';
      case 'weak-password':
        return 'Mật khẩu quá yếu. Vui lòng sử dụng mật khẩu có ít nhất 6 ký tự.';
      case 'user-disabled':
        return 'Tài khoản này đã bị khóa hoặc vô hiệu hóa.';
      case 'too-many-requests':
        return 'Quá nhiều yêu cầu không thành công. Vui lòng thử lại sau ít phút.';
      case 'operation-not-allowed':
        return 'Phương thức đăng nhập này chưa được kích hoạt trên Firebase Console.';
      case 'network-request-failed':
        return 'Không thể kết nối đến máy chủ. Vui lòng kiểm tra lại kết nối mạng.';
      default:
        return e.message ?? 'Đã xảy ra lỗi khi xác thực (${e.code}).';
    }
  }
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}