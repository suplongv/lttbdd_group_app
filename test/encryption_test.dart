import 'package:flutter_test/flutter_test.dart';
import 'package:expense_planner_flutter/services/encryption_service.dart';

void main() {
  test('Kiểm tra mã hóa và giải mã AES-256-GCM', () {
    const userUid = 'user_test_123456';
    final encService = EncryptionService(userUid);

    final originalPayload = {
      'id': 'tx_1001',
      'categoryName': 'Ăn uống',
      'amount': 150000.0,
      'note': 'Cơm trưa cùng đồng nghiệp (Bảo mật)',
    };

    // Mã hóa
    final encrypted = encService.encryptPayload(originalPayload);
    expect(encrypted['encrypted'], equals(true));
    expect(encrypted['algo'], equals('AES-256-GCM'));
    expect(encrypted['payload'], isNotEmpty);
    expect(encrypted['iv'], isNotEmpty);

    // Dữ liệu trên Firestore đã được mã hóa không chứa văn bản thô
    expect(encrypted['payload'], isNot(contains('Ăn uống')));

    // Giải mã
    final decrypted = encService.decryptPayload(encrypted);
    expect(decrypted['id'], equals('tx_1001'));
    expect(decrypted['categoryName'], equals('Ăn uống'));
    expect(decrypted['amount'], equals(150000.0));
    expect(decrypted['note'], equals('Cơm trưa cùng đồng nghiệp (Bảo mật)'));
  });
}
