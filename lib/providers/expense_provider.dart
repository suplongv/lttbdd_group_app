import 'package:flutter/material.dart';
import '../models/models.dart';
import '../data/initial_data.dart';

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
      savingsGoals: [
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
      ],
    );
  }
}

class ExpenseProvider extends ChangeNotifier {
  final Map<String, _UserExpenseStore> _userStores = {
    'default': _UserExpenseStore.withInitialSampleData(),
    'user_demo_01': _UserExpenseStore.withInitialSampleData(),
    'user_admin_01': _UserExpenseStore.withInitialSampleData(),
  };

  String _currentUserId = 'default';
  final List<ExpenseCategory> _categories = List.from(initialCategories);

  _UserExpenseStore get _currentStore {
    return _userStores.putIfAbsent(
      _currentUserId,
      () => _UserExpenseStore.cleanDefault(),
    );
  }

  /// Đồng bộ dữ liệu theo tài khoản người dùng đang đăng nhập
  void setCurrentUser(String? uid) {
    final nextUserId = (uid == null || uid.isEmpty) ? 'default' : uid;
    if (_currentUserId != nextUserId) {
      _currentUserId = nextUserId;
      _userStores.putIfAbsent(
        _currentUserId,
        () => _UserExpenseStore.cleanDefault(),
      );
      notifyListeners();
    }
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
    notifyListeners();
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
  }) {
    if (amount <= 0) return;
    final index = transactions.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final oldTx = transactions[index];

    // Hoàn tác tác động cũ lên quỹ tiết kiệm (nếu có)
    if (oldTx.type == TransactionType.expense &&
        (oldTx.categoryId == 'savings' || oldTx.savingsGoalId != null)) {
      final oldGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: oldTx.savingsGoalId,
        subcategory: oldTx.subcategory,
      );
      _adjustSavingsGoalBalance(oldGoalIdx, -oldTx.amount);
    } else if (oldTx.type == TransactionType.income && oldTx.savingsGoalId != null) {
      final oldGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: oldTx.savingsGoalId,
      );
      _adjustSavingsGoalBalance(oldGoalIdx, oldTx.amount);
    }

    final newCategoryId = type == TransactionType.income
        ? 'income'
        : (categoryId ?? oldTx.categoryId);
    final newCategoryName = type == TransactionType.income
        ? 'Thu nhập'
        : (categoryName ?? oldTx.categoryName);

    String? newGoalId;
    String? newSubcategory = type == TransactionType.income ? null : (subcategory ?? oldTx.subcategory);

    // Áp dụng tác động mới lên quỹ tiết kiệm (nếu có)
    if (type == TransactionType.expense && newCategoryId == 'savings') {
      final newGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: oldTx.savingsGoalId,
        subcategory: newSubcategory,
      );
      if (newGoalIdx != -1) {
        newGoalId = savingsGoals[newGoalIdx].id;
        newSubcategory ??= savingsGoals[newGoalIdx].name;
        _adjustSavingsGoalBalance(newGoalIdx, amount);
      }
    } else if (type == TransactionType.income && oldTx.savingsGoalId != null) {
      final newGoalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: oldTx.savingsGoalId,
      );
      if (newGoalIdx != -1) {
        newGoalId = savingsGoals[newGoalIdx].id;
        _adjustSavingsGoalBalance(newGoalIdx, -amount);
      }
    }

    transactions[index] = TransactionItem(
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

    notifyListeners();
  }

  void deleteTransaction(String id) {
    final index = transactions.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final tx = transactions[index];

    // Đồng bộ lại số dư quỹ tiết kiệm khi xóa giao dịch nạp/rút quỹ
    if (tx.type == TransactionType.expense &&
        (tx.categoryId == 'savings' || tx.savingsGoalId != null)) {
      final goalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: tx.savingsGoalId,
        subcategory: tx.subcategory,
      );
      _adjustSavingsGoalBalance(goalIdx, -tx.amount);
    } else if (tx.type == TransactionType.income && tx.savingsGoalId != null) {
      final goalIdx = _resolveSavingsGoalIndex(
        savingsGoalId: tx.savingsGoalId,
      );
      _adjustSavingsGoalBalance(goalIdx, tx.amount);
    }

    transactions.removeAt(index);
    notifyListeners();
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
      presets[index] = presets[index].copyWith(price: newPrice);
      notifyListeners();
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
      presets[index] = presets[index].copyWith(
        name: name,
        price: price,
        unit: unit,
      );
      notifyListeners();
    }
  }

  void deletePresetItem(String presetId) {
    presets.removeWhere((p) => p.id == presetId);
    notifyListeners();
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

  void withdrawFromSavings(String goalId, double amount) {
    if (amount <= 0) return;
    final index = savingsGoals.indexWhere((g) => g.id == goalId);
    if (index != -1) {
      final goal = savingsGoals[index];
      final actualWithdrawn = amount > goal.currentAmount ? goal.currentAmount : amount;
      if (actualWithdrawn <= 0) return;
      savingsGoals[index] = goal.copyWith(
        currentAmount: goal.currentAmount - actualWithdrawn,
      );
      addIncome(
        amount: actualWithdrawn,
        note: 'Rút từ ${goal.name}',
        savingsGoalId: goal.id,
      );
    }
  }

  void resetToCleanDefault() {
    _userStores[_currentUserId] = _UserExpenseStore.cleanDefault();
    notifyListeners();
  }
}