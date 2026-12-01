import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/models.dart';
import '../models/user_model.dart';

/// Dịch vụ đồng bộ dữ liệu người dùng với Cloud Firestore (`(default)` database).
/// Cấu trúc dữ liệu:
/// - `users/{uid}`
/// - `users/{uid}/transactions/{txId}`
/// - `users/{uid}/savings_goals/{goalId}`
/// - `users/{uid}/presets/{presetId}`
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  static const Set<String> _localOnlyUids = {
    'default',
    'user_demo_01',
    'user_admin_01',
  };

  FirebaseFirestore? get _db {
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  /// Chỉ đồng bộ Firestore khi Firebase đã khởi tạo và phiên đăng nhập Firebase Auth khớp `uid`.
  bool canSyncUid(String uid) {
    if (uid.isEmpty || _localOnlyUids.contains(uid)) return false;
    try {
      if (Firebase.apps.isEmpty) return false;
      final authUser = FirebaseAuth.instance.currentUser;
      return authUser != null && authUser.uid == uid;
    } catch (_) {
      return false;
    }
  }

  DocumentReference<Map<String, dynamic>> _userDoc(
    FirebaseFirestore db,
    String uid,
  ) =>
      db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _txCol(
    FirebaseFirestore db,
    String uid,
  ) =>
      _userDoc(db, uid).collection('transactions');

  CollectionReference<Map<String, dynamic>> _goalsCol(
    FirebaseFirestore db,
    String uid,
  ) =>
      _userDoc(db, uid).collection('savings_goals');

  CollectionReference<Map<String, dynamic>> _presetsCol(
    FirebaseFirestore db,
    String uid,
  ) =>
      _userDoc(db, uid).collection('presets');

  Future<void> upsertUserProfile(AppUser user) async {
    final db = _db;
    if (db == null || !canSyncUid(user.uid)) return;

    final userRef = _userDoc(db, user.uid);
    final existing = await userRef.get();
    final hasCreatedAt = existing.exists && existing.data()?['createdAt'] != null;

    await userRef.set(
      user.toMap(
        useServerTimestamp: true,
        includeCreatedAt: !hasCreatedAt,
      ),
      SetOptions(merge: true),
    );
  }

  /// Khởi tạo danh mục quỹ mặc định và các mục chi tiêu mẫu cho tài khoản mới trên Firestore.
  Future<void> ensureUserInitialized({
    required String uid,
    AppUser? user,
    required List<SavingsGoal> defaultGoals,
    required List<PresetItem> defaultPresets,
  }) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return;

    final userRef = _userDoc(db, uid);
    final doc = await userRef.get();
    final isInitialized = doc.exists && doc.data()?['initialized'] == true;
    if (isInitialized) return;

    final hasCreatedAt = doc.exists && doc.data()?['createdAt'] != null;
    final batch = db.batch();
    final profile = user ??
        AppUser(
          uid: uid,
          email: FirebaseAuth.instance.currentUser?.email ?? '',
          displayName: FirebaseAuth.instance.currentUser?.displayName ?? 'Người dùng',
          photoUrl: FirebaseAuth.instance.currentUser?.photoURL,
          createdAt: DateTime.now(),
        );

    batch.set(
      userRef,
      profile.toMap(
        initialized: true,
        useServerTimestamp: true,
        includeCreatedAt: !hasCreatedAt,
      ),
      SetOptions(merge: true),
    );

    final existingGoals = await _goalsCol(db, uid).limit(1).get();
    if (existingGoals.docs.isEmpty) {
      for (final goal in defaultGoals) {
        batch.set(
          _goalsCol(db, uid).doc(goal.id),
          goal.toMap(useServerTimestamp: true),
        );
      }
    }

    final existingPresets = await _presetsCol(db, uid).limit(1).get();
    if (existingPresets.docs.isEmpty) {
      for (final preset in defaultPresets) {
        batch.set(
          _presetsCol(db, uid).doc(preset.id),
          preset.toMap(useServerTimestamp: true),
        );
      }
    }

    await batch.commit();
  }

  Stream<List<TransactionItem>> watchTransactions(String uid) {
    final db = _db;
    if (db == null) return const Stream.empty();

    return _txCol(db, uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(TransactionItem.fromFirestore).toList());
  }

  Stream<List<SavingsGoal>> watchSavingsGoals(String uid) {
    final db = _db;
    if (db == null) return const Stream.empty();

    return _goalsCol(db, uid)
        .snapshots()
        .map((snap) => snap.docs.map(SavingsGoal.fromFirestore).toList());
  }

  Stream<List<PresetItem>> watchPresets(String uid) {
    final db = _db;
    if (db == null) return const Stream.empty();

    return _presetsCol(db, uid)
        .snapshots()
        .map((snap) => snap.docs.map(PresetItem.fromFirestore).toList());
  }

  Future<
      ({
        List<TransactionItem> transactions,
        List<SavingsGoal> goals,
        List<PresetItem> presets,
      })?> fetchAllUserData(String uid) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return null;

    final results = await Future.wait([
      _txCol(db, uid).orderBy('date', descending: true).get(),
      _goalsCol(db, uid).get(),
      _presetsCol(db, uid).get(),
    ]);

    return (
      transactions: results[0].docs.map(TransactionItem.fromFirestore).toList(),
      goals: results[1].docs.map(SavingsGoal.fromFirestore).toList(),
      presets: results[2].docs.map(PresetItem.fromFirestore).toList(),
    );
  }

  Future<void> saveTransactionAndGoals(
    String uid,
    TransactionItem tx,
    List<SavingsGoal> updatedGoals,
  ) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return;

    final batch = db.batch();
    batch.set(
      _txCol(db, uid).doc(tx.id),
      tx.toMap(useServerTimestamp: true),
    );
    for (final goal in updatedGoals) {
      batch.set(
        _goalsCol(db, uid).doc(goal.id),
        goal.toMap(useServerTimestamp: true),
      );
    }
    await batch.commit();
  }

  Future<void> deleteTransactionAndSyncGoals(
    String uid,
    String txId,
    List<SavingsGoal> updatedGoals,
  ) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return;

    final batch = db.batch();
    batch.delete(_txCol(db, uid).doc(txId));
    for (final goal in updatedGoals) {
      batch.set(
        _goalsCol(db, uid).doc(goal.id),
        goal.toMap(useServerTimestamp: true),
      );
    }
    await batch.commit();
  }

  Future<void> saveSavingsGoal(String uid, SavingsGoal goal) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return;

    await _goalsCol(db, uid).doc(goal.id).set(
          goal.toMap(useServerTimestamp: true),
        );
  }

  Future<void> savePreset(String uid, PresetItem preset) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return;

    await _presetsCol(db, uid).doc(preset.id).set(
          preset.toMap(useServerTimestamp: true),
        );
  }

  Future<void> deletePreset(String uid, String presetId) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return;

    await _presetsCol(db, uid).doc(presetId).delete();
  }

  Future<void> resetUserData(
    String uid, {
    required List<SavingsGoal> cleanGoals,
    required List<PresetItem> defaultPresets,
  }) async {
    final db = _db;
    if (db == null || !canSyncUid(uid)) return;

    final snapshots = await Future.wait([
      _txCol(db, uid).get(),
      _goalsCol(db, uid).get(),
      _presetsCol(db, uid).get(),
    ]);

    final refsToDelete = <DocumentReference<Map<String, dynamic>>>[
      for (final snap in snapshots)
        for (final doc in snap.docs) doc.reference,
    ];

    const maxBatchOps = 450;
    for (var i = 0; i < refsToDelete.length; i += maxBatchOps) {
      final batch = db.batch();
      final end = (i + maxBatchOps < refsToDelete.length)
          ? i + maxBatchOps
          : refsToDelete.length;
      for (var j = i; j < end; j++) {
        batch.delete(refsToDelete[j]);
      }
      await batch.commit();
    }

    final seedBatch = db.batch();
    seedBatch.set(
      _userDoc(db, uid),
      {
        'initialized': true,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    for (final goal in cleanGoals) {
      seedBatch.set(
        _goalsCol(db, uid).doc(goal.id),
        goal.toMap(useServerTimestamp: true),
      );
    }
    for (final preset in defaultPresets) {
      seedBatch.set(
        _presetsCol(db, uid).doc(preset.id),
        preset.toMap(useServerTimestamp: true),
      );
    }
    await seedBatch.commit();
  }
}
