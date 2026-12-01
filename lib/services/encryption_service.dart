import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';

/// Dịch vụ mã hóa dữ liệu phía Client sử dụng AES-256-GCM (Authenticated Encryption).
/// Mọi dữ liệu trước khi lưu lên Cloud Firestore sẽ được mã hóa với khóa bảo mật 256-bit.
class EncryptionService {
  late final Key _key;

  EncryptionService(String userUid) {
    _key = deriveKey(userUid);
  }

  /// Tự động sinh Khóa AES 256-bit (32 bytes) từ UID người dùng bằng SHA-256
  static Key deriveKey(String userUid) {
    final salt = 'SaveForYou_AES256_GCM_Salt_2025_$userUid';
    final bytes = utf8.encode(salt);
    final digest = sha256.convert(bytes);
    return Key(Uint8List.fromList(digest.bytes));
  }

  /// Mã hóa chuỗi văn bản PlainText thành CipherText bằng AES-256-GCM
  Map<String, String> encryptText(String plainText) {
    if (plainText.isEmpty) return {'cipherText': '', 'iv': ''};
    final iv = IV.fromSecureRandom(12); // GCM khuyến nghị IV 12 bytes (96-bit)
    final encrypter = Encrypter(AES(_key, mode: AESMode.gcm));
    final encrypted = encrypter.encrypt(plainText, iv: iv);

    return {
      'cipherText': encrypted.base64,
      'iv': iv.base64,
    };
  }

  /// Giải mã CipherText về PlainText bằng AES-256-GCM
  String decryptText(String cipherTextBase64, String ivBase64) {
    if (cipherTextBase64.isEmpty || ivBase64.isEmpty) return '';
    final iv = IV.fromBase64(ivBase64);
    final encrypter = Encrypter(AES(_key, mode: AESMode.gcm));
    final encrypted = Encrypted.fromBase64(cipherTextBase64);
    return encrypter.decrypt(encrypted, iv: iv);
  }

  /// Mã hóa toàn bộ Map dữ liệu (Document payload) thành định dạng mã hóa AES-256-GCM
  Map<String, dynamic> encryptPayload(Map<String, dynamic> rawMap) {
    final jsonString = jsonEncode(rawMap);
    final encryptedResult = encryptText(jsonString);

    return {
      'payload': encryptedResult['cipherText'],
      'iv': encryptedResult['iv'],
      'encrypted': true,
      'algo': 'AES-256-GCM',
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  /// Giải mã Document payload mã hóa từ Firestore về Map dữ liệu ban đầu
  Map<String, dynamic> decryptPayload(Map<String, dynamic> docData) {
    // Nếu dữ liệu đã mã hóa theo định dạng AES-GCM
    if (docData['encrypted'] == true &&
        docData.containsKey('payload') &&
        docData.containsKey('iv')) {
      final decryptedJson = decryptText(
        docData['payload'] as String,
        docData['iv'] as String,
      );
      return jsonDecode(decryptedJson) as Map<String, dynamic>;
    }
    // Nếu là dữ liệu cũ chưa mã hóa, trả về nguyên bản
    return docData;
  }
}
