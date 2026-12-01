import 'dart:async';
import 'package:flutter/material.dart';
import '../data/initial_data.dart';
import '../models/models.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

class _UserExpenseStore {
  List<TransactionItem> transactions;
  List<PresetItem> presets;
  List<SavingsGoal> savingsGoals;

  _UserExpenseStore({
    required this.transactions,
    required this.presets,
    required this.savingsGoals,
  });

  factory _UserExpenseStore.withInitialSampleData() {
    return _UserExpenseStore(
      transactions: List.from(initialTransactions),
      presets: List.from(initialPresetItems),
      savingsGoals: List.from(initialSavingsGoals),
    );
  }

  factory _UserExpenseStore.cleanDefault() {
    return _UserExpenseStore(
      transactions: [],
      presets: List.from(initialPresetItems),
      savingsGoals: _buildCleanDefaultGoals(),
    );
  }

  static List<SavingsGoal> _buildCleanDefaultGoals() {
    return [
      SavingsGoal(
        id: 'sav-1',
        name: 'Quỹ Dự Phòng Khẩn Cấp (3-6 tháng)',
        targetAmount: 30000000,
        currentAmount: 0,
        icon: 'shield',
        note: 'Tiền mặt an toàn đề phòng sự cố bất ngờ',
      ),
      SavingsGoal(
        id: 'sav-2',
        name: 'Mua sắm thiết bị & Du lịch',
        targetAmount: 15000000,
        currentAmount: 0,
        icon: 'flight',
        note: 'Tích lũy mua sắm',
      ),
    ];
  }
}

class ExpenseProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  final Map<String, _UserExpenseStore> _userStores = {
    'default': _UserExpenseStore.withInitialSampleData(),
    'user_demo_01': _UserExpenseStore.withInitialSampleData(),
    'user_admin_01': _UserExpenseStore.withInitialSampleData(),
  };

  String _currentUserId = 'default';
  final List<ExpenseCategory> _categories = List.from(initialCategories);

  bool _isSyncing = false;
  String? _syncError;

  StreamSubscription<List<TransactionItem>>? _txSub;
  StreamSubscription<List<SavingsGoal>>? _goalsSub;
  StreamSubscription<List<PresetItem>>? _presetsSub;

  _UserExpenseStore get _currentStore {
    return _userStores.putIfAbsent(
      _currentUserId,
      () => _UserExpenseStore.cleanDefault(),
    );
  }

  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;

  bool get hasRecordedToday {
    final now = DateTime.now();
    return transactions.any(
      (t) =>
          t.date.year == now.year &&
          t.date.month == now.month &&
          t.date.day == now.day,
    );
  }

  void clearSyncError() {
    _syncError = null;
    notifyListeners();
  }

  /// Đồng bộ dữ liệu theo `AppUser` (ưu tiên dùng từ `ChangeNotifierProxyProvider`)
  void setCurrentAppUser(AppUser? user) {
    setCurrentUser(user?.uid, appUser: user);
  }

  /// Đồng bộ dữ liệu theo `uid` người dùng đang đăng nhập
  void setCurrentUser(String? uid, {AppUser? appUser}) {
    final nextUserId = (uid == null || uid.isEmpty) ? 'default' : uid;
    if (_currentUserId != nextUserId) {
      _currentUserId = nextUserId;
      _userStores.putIfAbsent(
        _currentUserId,
        () => _UserExpenseStore.cleanDefault(),
      );
      _cancelSubscriptions();

      if (_firestoreService.canSyncUid(_currentUserId)) {
        _startFirestoreSync(_currentUserId, appUser: appUser);
      } else {
        _isSyncing = false;
        _syncError = null;
      }

      notifyListeners();
    }
  }

  void _cancelSubscriptions() {
    _txSub?.cancel();
    _goalsSub?.cancel();
    _presetsSub?.cancel();
    _txSub = null;
    _goalsSub = null;
    _presetsSub = null;
  }

  void _startFirestoreSync(String uid, {AppUser? appUser}) {
    _isSyncing = true;
    _syncError = null;

    unawaited(
      _initAndSubscribe(uid, appUser: appUser),
    );
  }

  Future<void> _initAndSubscribe(String uid, {AppUser? appUser}) async {
    try {
      await _firestoreService.ensureUserInitialized(
        uid: uid,
        user: appUser,
        defaultGoals: _UserExpenseStore._buildCleanDefaultGoals(),
        defaultPresets: List.from(initialPresetItems),
      );
    } catch (e, st) {
      debugPrint('Firestore initialization error: $e\n$st');
      if (_currentUserId == uid) {
        _syncError = 'Không thể đồng bộ khởi tạo dữ liệu Cloud: $e';
        _isSyncing = false;
        notifyListeners();
      }
      return;
    }

    if (_currentUserId != uid) return;

    _txSub = _firestoreService.watchTransactions(uid).listen(
      (items) {
        if (_currentUserId != uid) return;
        _currentStore.transactions = items;
        _isSyncing = false;
        _syncError = null;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Firestore transactions stream error: $error\n$stackTrace');
        if (_currentUserId == uid) {
          _isSyncing = false;
          _syncError = 'Lỗi đồng bộ giao dịch từ Firestore.';
          notifyListeners();
        }
      },
    );

    _goalsSub = _firestoreService.watchSavingsGoals(uid).listen(
      (goals) {
        if (_currentUserId != uid) return;
        if (goals.isNotEmpty) {
          _currentStore.savingsGoals = goals;
        }
        _isSyncing = false;
        _syncError = null;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Firestore savings_goals stream error: $error\n$stackTrace');
        if (_currentUserId == uid) {
          _isSyncing = false;
          _syncError = 'Lỗi đồng bộ quỹ tiết kiệm từ Firestore.';
          notifyListeners();
        }
      },
    );

    _presetsSub = _firestoreService.watchPresets(uid).listen(
      (presets) {
        if (_currentUserId != uid) return;
        if (presets.isNotEmpty) {
          _currentStore.presets = presets;
        }
        _isSyncing = false;
        _syncError = null;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Firestore presets stream error: $error\n$stackTrace');
        if (_currentUserId == uid) {
          _isSyncing = false;
          _syncError = 'Lỗi đồng bộ mục mẫu từ Firestore.';
          notifyListeners();
        }
      },
    );
  }

  /// Tải lại dữ liệu từ Cloud Firestore (dùng cho thao tác kéo để làm mới)
  Future<void> refreshFromCloud() async {
    final uid = _currentUserId;
    if (!_firestoreService.canSyncUid(uid)) return;

    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      final data = await _firestoreService.fetchAllUserData(uid);
      if (data != null && _currentUserId == uid) {
        _currentStore.transactions = data.transactions;
        if (data.goals.isNotEmpty) {
          _currentStore.savingsGoals = data.goals;
        }
        if (data.presets.isNotEmpty) {
          _currentStore.presets = data.presets;
        }
      }
      _syncError = null;
    } catch (e, st) {
      debugPrint('Firestore manual refresh error: $e\n$st');
      _syncError = 'Không thể làm mới dữ liệu từ Firestore.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }

  List<TransactionItem> get transactions => _currentStore.transactions;
  List<PresetItem> get presets => _currentStore.presets;
  List<SavingsGoal> get savingsGoals => _currentStore.savingsGoals;
  List<ExpenseCategory> get categories => _categories;

  double get totalIncome => transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get balance => totalIncome - totalExpense;

  SavingsGoal get emergencyFund {
    return savingsGoals.firstWhere(
      (g) => g.id == 'sav-1',
      orElse: () => savingsGoals.isNotEmpty
          ? savingsGoals.first
          : SavingsGoal(
              id: 'sav-1',
              name: 'Quỹ Dự Phòng Khẩn Cấp (3-6 tháng)',
              targetAmount: 30000000,
              currentAmount: 0,
              icon: 'shield',
              note: 'Tiền mặt an toàn',
            ),
    );
  }

  int _resolveSavingsGoalIndex({String? savingsGoalId, String? subcategory}) {
    final goals = savingsGoals;
    if (goals.isEmpty) return -1;

    if (savingsGoalId != null && savingsGoalId.isNotEmpty) {
      final idx = goals.indexWhere((g) => g.id == savingsGoalId);
      if (idx != -1) return idx;
    }

    if (subcategory != null && subcategory.isNotEmpty) {
      final exactIdx = goals.indexWhere((g) => g.name == subcategory);
      if (exactIdx != -1) return exactIdx;

      final lower = subcategory.toLowerCase();
      if (lower.contains('du lịch') || lower.contains('thiết bị')) {
        final idx = goals.indexWhere((g) => g.id == 'sav-2');
        if (idx != -1) return idx;
      }
      if (lower.contains('khẩn cấp') || lower.contains('dự phòng')) {
        final idx = goals.indexWhere((g) => g.id == 'sav-1');
        if (idx != -1) return idx;
      }
    }

    return 0;
  }

  void _adjustSavingsGoalBalance(int goalIndex, double delta) {
    if (goalIndex < 0 || goalIndex >= savingsGoals.length) return;
    final goal = savingsGoals[goalIndex];
    final updatedAmount = (goal.currentAmount + delta).clamp(0.0, double.infinity);
    savingsGoals[goalIndex] = goal.copyWith(currentAmount: updatedAmount);
  }

  void _runCloudTask(Future<void> Function(String uid) task) {
    final uid = _currentUserId;
    if (!_firestoreService.canSyncUid(uid)) return;
    unawaited(
      task(uid).catchError((Object e, StackTrace st) {
        debugPrint('Firestore write error: $e\n$st');
        if (_currentUserId == uid) {
          _syncError = 'Lỗi lưu dữ liệu lên Firestore.';
          notifyListeners();
        }
      }),
    );
  }

  void addIncome({
    required double amount,
    String note = 'Thu nhập',
    DateTime? date,
    String? savingsGoalId,
  }) {
    if (amount <= 0) return;
    final newTx = TransactionItem(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      categoryId: 'income',
      categoryName: 'Thu nhập',
      amount: amount,
      type: TransactionType.income,
      date: date ?? DateTime.now(),
      note: note.isEmpty ? 'Thu nhập' : note,
      savingsGoalId: savingsGoalId,
    );
    transactions.insert(0, newTx);

    final updatedGoals = <SavingsGoal>[];
    if (savingsGoalId != null && savingsGoalId.isNotEmpty) {
      final idx = _resolveSavingsGoalIndex(savingsGoalId: savingsGoalId);
      if (idx != -1) {
        updatedGoals.add(savingsGoals[idx]);
      }
    }

    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.saveTransactionAndGoals(uid, newTx, updatedGoals),
    );
  }

  void addExpense({
    required String categoryId,
    required String categoryName,
    required double amount,
    String? subcategory,
    String note = '',
    DateTime? date,
    String? savingsGoalId,
    bool syncSavings = true,
  }) {
    if (amount <= 0) return;

    String? resolvedGoalId = savingsGoalId;
    String? resolvedSubcategory = subcategory;
    final updatedGoals = <SavingsGoal>[];

    if (categoryId == 'savings') {
      final goalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: savingsGoalId,
        subcategory: subcategory,
      );
      if (goalIdx != -1) {
        final goal = savingsGoals[goalIdx];
        resolvedGoalId = goal.id;
        resolvedSubcategory ??= goal.name;
        if (syncSavings) {
          _adjustSavingsGoalBalance(goalIdx, amount);
        }
        updatedGoals.add(savingsGoals[goalIdx]);
      }
    }

    final newTx = TransactionItem(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      categoryId: categoryId,
      categoryName: categoryName,
      subcategory: resolvedSubcategory,
      amount: amount,
      type: TransactionType.expense,
      date: date ?? DateTime.now(),
      note: note,
      savingsGoalId: resolvedGoalId,
    );
    transactions.insert(0, newTx);
    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.saveTransactionAndGoals(uid, newTx, updatedGoals),
    );
  }

  void updateTransaction({
    required String id,
    required double amount,
    required TransactionType type,
    String? categoryId,
    String? categoryName,
    String? subcategory,
    String? note,
    DateTime? date,
    String? savingsGoalId,
  }) {
    if (amount <= 0) return;
    final index = transactions.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final oldTx = transactions[index];
    final touchedGoalIndices = <int>{};

    // Hoàn tác tác động cũ lên quỹ tiết kiệm (nếu có)
    if (oldTx.type == TransactionType.expense &&
        (oldTx.categoryId == 'savings' || oldTx.savingsGoalId != null)) {
      final oldGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: oldTx.savingsGoalId,
        subcategory: oldTx.subcategory,
      );
      if (oldGoalIdx != -1) {
        _adjustSavingsGoalBalance(oldGoalIdx, -oldTx.amount);
        touchedGoalIndices.add(oldGoalIdx);
      }
    } else if (oldTx.type == TransactionType.income && oldTx.savingsGoalId != null) {
      final oldGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: oldTx.savingsGoalId,
      );
      if (oldGoalIdx != -1) {
        _adjustSavingsGoalBalance(oldGoalIdx, oldTx.amount);
        touchedGoalIndices.add(oldGoalIdx);
      }
    }

    final newCategoryId = type == TransactionType.income
        ? 'income'
        : (categoryId ?? oldTx.categoryId);
    final newCategoryName = type == TransactionType.income
        ? 'Thu nhập'
        : (categoryName ?? oldTx.categoryName);

    String? newGoalId;
    String? newSubcategory =
        type == TransactionType.income ? null : (subcategory ?? oldTx.subcategory);

    // Áp dụng tác động mới lên quỹ tiết kiệm (nếu có)
    if (type == TransactionType.expense && newCategoryId == 'savings') {
      final newGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: savingsGoalId ?? oldTx.savingsGoalId,
        subcategory: newSubcategory,
      );
      if (newGoalIdx != -1) {
        newGoalId = savingsGoals[newGoalIdx].id;
        newSubcategory = savingsGoals[newGoalIdx].name;
        _adjustSavingsGoalBalance(newGoalIdx, amount);
        touchedGoalIndices.add(newGoalIdx);
      }
    } else if (type == TransactionType.income &&
        (savingsGoalId ?? oldTx.savingsGoalId) != null) {
      final newGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: savingsGoalId ?? oldTx.savingsGoalId,
      );
      if (newGoalIdx != -1) {
        newGoalId = savingsGoals[newGoalIdx].id;
        _adjustSavingsGoalBalance(newGoalIdx, -amount);
        touchedGoalIndices.add(newGoalIdx);
      }
    }

    final updatedTx = TransactionItem(
      id: oldTx.id,
      categoryId: newCategoryId,
      categoryName: newCategoryName,
      subcategory: newSubcategory,
      amount: amount,
      type: type,
      date: date ?? oldTx.date,
      note: note ?? oldTx.note,
      savingsGoalId: newGoalId,
    );
    transactions[index] = updatedTx;

    final updatedGoals = [
      for (final idx in touchedGoalIndices) savingsGoals[idx],
    ];

    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.saveTransactionAndGoals(uid, updatedTx, updatedGoals),
    );
  }

  void deleteTransaction(String id) {
    final index = transactions.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final tx = transactions[index];
    final updatedGoals = <SavingsGoal>[];

    // Đồng bộ lại số dư quỹ tiết kiệm khi xóa giao dịch nạp/rút quỹ
    if (tx.type == TransactionType.expense &&
        (tx.categoryId == 'savings' || tx.savingsGoalId != null)) {
      final goalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: tx.savingsGoalId,
        subcategory: tx.subcategory,
      );
      if (goalIdx != -1) {
        _adjustSavingsGoalBalance(goalIdx, -tx.amount);
        updatedGoals.add(savingsGoals[goalIdx]);
      }
    } else if (tx.type == TransactionType.income && tx.savingsGoalId != null) {
      final goalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: tx.savingsGoalId,
      );
      if (goalIdx != -1) {
        _adjustSavingsGoalBalance(goalIdx, tx.amount);
        updatedGoals.add(savingsGoals[goalIdx]);
      }
    }

    transactions.removeAt(index);
    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.deleteTransactionAndSyncGoals(uid, id, updatedGoals),
    );
  }

  void quickRecordPreset(PresetItem preset) {
    final cat = _categories.firstWhere(
      (c) => c.id == preset.categoryId,
      orElse: () => ExpenseCategory(
        id: preset.categoryId,
        name: 'Chi tiêu',
        iconName: 'category',
        color: Colors.teal,
        description: '',
      ),
    );

    addExpense(
      categoryId: preset.categoryId,
      categoryName: cat.name,
      subcategory: preset.name,
      amount: preset.price,
      note: 'Ghi nhanh: ${preset.name}',
    );
  }

  void updatePresetPrice(String presetId, double newPrice) {
    if (newPrice <= 0) return;
    final index = presets.indexWhere((p) => p.id == presetId);
    if (index != -1) {
      final updated = presets[index].copyWith(price: newPrice);
      presets[index] = updated;
      notifyListeners();
      _runCloudTask((uid) => _firestoreService.savePreset(uid, updated));
    }
  }

  void updatePresetItem(
    String presetId, {
    String? name,
    double? price,
    String? unit,
  }) {
    final index = presets.indexWhere((p) => p.id == presetId);
    if (index != -1) {
      final updated = presets[index].copyWith(
        name: name,
        price: price,
        unit: unit,
      );
      presets[index] = updated;
      notifyListeners();
      _runCloudTask((uid) => _firestoreService.savePreset(uid, updated));
    }
  }

  void deletePresetItem(String presetId) {
    presets.removeWhere((p) => p.id == presetId);
    notifyListeners();
    _runCloudTask((uid) => _firestoreService.deletePreset(uid, presetId));
  }

  void addPresetItem({
    required String categoryId,
    required String name,
    required double price,
    String unit = 'phần',
  }) {
    if (price <= 0 || name.trim().isEmpty) return;
    final newItem = PresetItem(
      id: 'preset_${DateTime.now().microsecondsSinceEpoch}',
      categoryId: categoryId,
      name: name.trim(),
      price: price,
      marketPrice: price,
      unit: unit.trim().isEmpty ? 'lần' : unit.trim(),
    );
    presets.add(newItem);
    notifyListeners();
    _runCloudTask((uid) => _firestoreService.savePreset(uid, newItem));
  }

  void depositToSavings(String goalId, double amount) {
    if (amount <= 0) return;
    final index = savingsGoals.indexWhere((g) => g.id == goalId);
    if (index != -1) {
      final goal = savingsGoals[index];
      savingsGoals[index] = goal.copyWith(
        currentAmount: goal.currentAmount + amount,
      );
      addExpense(
        categoryId: 'savings',
        categoryName: 'Tiết kiệm & Dự phòng',
        subcategory: goal.name,
        amount: amount,
        note: 'Tích lũy vào ${goal.name}',
        savingsGoalId: goal.id,
        syncSavings: false,
      );
    }
  }

  double withdrawFromSavings(String goalId, double amount) {
    if (amount <= 0) return 0.0;
    final index = savingsGoals.indexWhere((g) => g.id == goalId);
    if (index == -1) return 0.0;

    final goal = savingsGoals[index];
    final actualWithdrawn =
        amount > goal.currentAmount ? goal.currentAmount : amount;
    if (actualWithdrawn <= 0) return 0.0;

    savingsGoals[index] = goal.copyWith(
      currentAmount: goal.currentAmount - actualWithdrawn,
    );
    addIncome(
      amount: actualWithdrawn,
      note: 'Rút từ ${goal.name}',
      savingsGoalId: goal.id,
    );
    return actualWithdrawn;
  }

  void addSavingsGoal({
    required String name,
    required double targetAmount,
    String note = '',
  }) {
    if (name.trim().isEmpty || targetAmount <= 0) return;
    final newGoal = SavingsGoal(
      id: 'sav_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      targetAmount: targetAmount,
      currentAmount: 0,
      icon: 'savings',
      note: note.trim(),
    );
    savingsGoals.add(newGoal);
    notifyListeners();
    _runCloudTask((uid) => _firestoreService.saveSavingsGoal(uid, newGoal));
  }

  void updateSavingsGoal(
    String goalId, {
    String? name,
    double? targetAmount,
    String? note,
  }) {
    final index = savingsGoals.indexWhere((g) => g.id == goalId);
    if (index != -1) {
      final updated = savingsGoals[index].copyWith(
        name: name,
        targetAmount: targetAmount,
        note: note,
      );
      savingsGoals[index] = updated;
      notifyListeners();
      _runCloudTask((uid) => _firestoreService.saveSavingsGoal(uid, updated));
    }
  }

  void resetToCleanDefault() {
    final cleanStore = _UserExpenseStore.cleanDefault();
    _userStores[_currentUserId] = cleanStore;
    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.resetUserData(
        uid,
        cleanGoals: cleanStore.savingsGoals,
        defaultPresets: cleanStore.presets,
      ),
    );
  }
}
