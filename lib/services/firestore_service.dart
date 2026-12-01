import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import 'encryption_service.dart';

/// Dịch vụ kết nối Cloud Firestore tích hợp mã hóa Client-side AES-256-GCM.
/// Tất cả dữ liệu lưu lên Firestore đều được mã hóa bằng AES-256-GCM,
/// đảm bảo dữ liệu cá nhân hoàn toàn an toàn ngay cả trên Server Firebase (Zero-Knowledge Encryption).
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference _userTransactionsRef(String userId) {
    return _db.collection('users').doc(userId).collection('transactions');
  }

  CollectionReference _userSavingsGoalsRef(String userId) {
    return _db.collection('users').doc(userId).collection('savings_goals');
  }

  CollectionReference _userBudgetsRef(String userId) {
    return _db.collection('users').doc(userId).collection('budgets');
  }

  // --- GIAO DỊCH (TRANSACTIONS) ---

  /// Mã hóa và lưu một Giao dịch (Chi tiêu / Thu nhập) lên Firestore
  Future<void> saveTransaction(String userId, TransactionItem transaction) async {
    final encService = EncryptionService(userId);
    final rawMap = transaction.toMap();
    final encryptedData = encService.encryptPayload(rawMap);

    await _userTransactionsRef(userId).doc(transaction.id).set(encryptedData);
  }

  /// Xóa Giao dịch trên Firestore
  Future<void> deleteTransaction(String userId, String transactionId) async {
    await _userTransactionsRef(userId).doc(transactionId).delete();
  }

  /// Lắng nghe thay đổi danh sách Giao dịch thời gian thực và tự động giải mã AES-256-GCM
  Stream<List<TransactionItem>> streamTransactions(String userId) {
    final encService = EncryptionService(userId);

    return _userTransactionsRef(userId).snapshots().map((snapshot) {
      final list = <TransactionItem>[];
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final decryptedMap = encService.decryptPayload(data);
          list.add(TransactionItem.fromMap(decryptedMap));
        } catch (e) {
          // Bỏ qua bản ghi lỗi giải mã nếu có
        }
      }
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // --- QUỸ TIẾT KIỆM (SAVINGS GOALS) ---

  /// Mã hóa và lưu Quỹ tiết kiệm
  Future<void> saveSavingsGoal(String userId, SavingsGoal goal) async {
    final encService = EncryptionService(userId);
    final rawMap = goal.toMap();
    final encryptedData = encService.encryptPayload(rawMap);

    await _userSavingsGoalsRef(userId).doc(goal.id).set(encryptedData);
  }

  /// Lắng nghe danh sách Quỹ tiết kiệm và tự động giải mã
  Stream<List<SavingsGoal>> streamSavingsGoals(String userId) {
    final encService = EncryptionService(userId);

    return _userSavingsGoalsRef(userId).snapshots().map((snapshot) {
      final list = <SavingsGoal>[];
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final decryptedMap = encService.decryptPayload(data);
          list.add(SavingsGoal.fromMap(decryptedMap));
        } catch (e) {
          // Bỏ qua bản ghi không giải mã được
        }
      }
      return list;
    });
  }

  // --- NGÂN SÁCH (BUDGETS) ---

  /// Mã hóa và lưu khoản Ngân sách
  Future<void> saveBudget(String userId, String budgetKey, double amount) async {
    final encService = EncryptionService(userId);
    final rawMap = {'key': budgetKey, 'amount': amount};
    final encryptedData = encService.encryptPayload(rawMap);

    await _userBudgetsRef(userId).doc(budgetKey).set(encryptedData);
  }

  /// Xóa khoản Ngân sách
  Future<void> deleteBudget(String userId, String budgetKey) async {
    await _userBudgetsRef(userId).doc(budgetKey).delete();
  }

  /// Lắng nghe danh sách Ngân sách thời gian thực
  Stream<Map<String, double>> streamBudgets(String userId) {
    final encService = EncryptionService(userId);

    return _userBudgetsRef(userId).snapshots().map((snapshot) {
      final budgets = <String, double>{};
      for (final doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final decryptedMap = encService.decryptPayload(data);
          final key = decryptedMap['key'] as String?;
          final amount = (decryptedMap['amount'] as num?)?.toDouble();
          if (key != null && amount != null) {
            budgets[key] = amount;
          }
        } catch (e) {
          // Bỏ qua bản ghi lỗi
        }
      }
      return budgets;
    });
  }
}
