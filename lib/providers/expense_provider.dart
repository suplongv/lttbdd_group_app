import 'dart:async';
import 'package:flutter/material.dart';
import '../data/initial_data.dart';
import '../models/models.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/telemetry_service.dart';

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
        name: 'Mục tiêu Quỹ Dự Phòng (3-6 tháng)',
        targetAmount: 30000000,
        currentAmount: 0,
        icon: 'shield',
        note: 'Tự động tính từ tổng tiền tích lũy cộng dồn qua các tháng',
      ),
      SavingsGoal(
        id: 'sav-2',
        name: 'Mục tiêu Mua sắm thiết bị & Du lịch',
        targetAmount: 15000000,
        currentAmount: 0,
        icon: 'flight',
        note: 'Theo dõi tiến độ từ phần thu nhập dư cuối tháng',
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
      unawaited(TelemetryService().recordError(e, st, reason: 'firestore_init'));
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
        unawaited(
          TelemetryService().recordError(error, stackTrace, reason: 'firestore_tx_stream'),
        );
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
        unawaited(
          TelemetryService().recordError(error, stackTrace, reason: 'firestore_goals_stream'),
        );
        if (_currentUserId == uid) {
          _isSyncing = false;
          _syncError = 'Lỗi đồng bộ mục tiêu tích lũy từ Firestore.';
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
        unawaited(
          TelemetryService().recordError(error, stackTrace, reason: 'firestore_presets_stream'),
        );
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
      unawaited(TelemetryService().recordError(e, st, reason: 'firestore_refresh'));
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

  List<ExpenseCategory> get expenseCategories =>
      _categories.where((c) => c.type == TransactionType.expense).toList();

  List<ExpenseCategory> get incomeCategories =>
      _categories.where((c) => c.type == TransactionType.income).toList();

  void addCustomCategory(ExpenseCategory category) {
    _categories.add(category);
    notifyListeners();
  }

  ExpenseCategory findCategory(String categoryId, {TransactionType? fallbackType}) {
    for (final c in _categories) {
      if (c.id == categoryId) return c;
    }
    return ExpenseCategory(
      id: categoryId,
      name: fallbackType == TransactionType.income ? 'Thu nhập' : 'Chi tiêu',
      iconName: 'other',
      color: const Color(0xFF5C635E),
      type: fallbackType ?? TransactionType.expense,
    );
  }

  double get totalIncome => transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get balance => totalIncome - totalExpense;

  /// Tổng tích lũy cộng dồn qua tất cả các tháng = Tổng thu nhập - Tổng chi tiêu
  double get totalAccumulatedSavings => balance;

  /// Tiền đã tích lũy cộng dồn từ các tháng trước tháng hiện tại
  double get previousMonthsAccumulated => currentMonthSummary.previousCumulative;

  /// Tổng kết của tháng hiện tại
  MonthlyAccumulationSummary get currentMonthSummary {
    final now = DateTime.now();
    return summaryForMonth(now.year, now.month);
  }

  /// Danh sách tổng kết từng tháng (sắp xếp từ tháng mới nhất đến cũ nhất)
  List<MonthlyAccumulationSummary> get monthlySummaries {
    final now = DateTime.now();
    final monthKeys = <(int, int)>{(now.year, now.month)};
    for (final tx in transactions) {
      monthKeys.add((tx.date.year, tx.date.month));
    }

    final sortedAsc = monthKeys.toList()
      ..sort((a, b) {
        if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
        return a.$2.compareTo(b.$2);
      });

    var runningCumulative = 0.0;
    final summaries = <MonthlyAccumulationSummary>[];

    for (final (year, month) in sortedAsc) {
      var inc = 0.0;
      var exp = 0.0;
      for (final tx in transactions) {
        if (tx.date.year == year && tx.date.month == month) {
          if (tx.type == TransactionType.income) {
            inc += tx.amount;
          } else {
            exp += tx.amount;
          }
        }
      }

      final summary = MonthlyAccumulationSummary(
        year: year,
        month: month,
        totalIncome: inc,
        totalExpense: exp,
        previousCumulative: runningCumulative,
        isCurrentMonth: year == now.year && month == now.month,
      );
      summaries.add(summary);
      runningCumulative += summary.monthlyNet;
    }

    return summaries.reversed.toList();
  }

  /// Tra cứu tổng kết & tích lũy cộng dồn cho bất kỳ tháng/năm nào
  MonthlyAccumulationSummary summaryForMonth(int year, int month) {
    for (final summary in monthlySummaries) {
      if (summary.year == year && summary.month == month) {
        return summary;
      }
    }

    final now = DateTime.now();
    final monthStart = DateTime(year, month, 1);
    var prevCumulative = 0.0;
    for (final tx in transactions) {
      if (tx.date.isBefore(monthStart)) {
        if (tx.type == TransactionType.income) {
          prevCumulative += tx.amount;
        } else {
          prevCumulative -= tx.amount;
        }
      }
    }

    return MonthlyAccumulationSummary(
      year: year,
      month: month,
      totalIncome: 0,
      totalExpense: 0,
      previousCumulative: prevCumulative,
      isCurrentMonth: year == now.year && month == now.month,
    );
  }

  static String monthlyIncomeTxId(int year, int month) =>
      'monthly_income_${year}_${month.toString().padLeft(2, '0')}';

  double getPrimaryMonthlyIncome(int year, int month) {
    final targetId = monthlyIncomeTxId(year, month);
    for (final tx in transactions) {
      if (tx.id == targetId) {
        return tx.amount;
      }
    }
    return 0.0;
  }

  /// Nhập hoặc cập nhật thu nhập đầu tháng (không tạo trùng khi sửa lại)
  void setMonthlyIncome({
    required double amount,
    int? year,
    int? month,
    String? note,
  }) {
    if (amount <= 0) return;
    final now = DateTime.now();
    final targetYear = year ?? now.year;
    final targetMonth = month ?? now.month;
    final id = monthlyIncomeTxId(targetYear, targetMonth);
    final label = '${targetMonth.toString().padLeft(2, '0')}/$targetYear';

    final tx = TransactionItem(
      id: id,
      categoryId: 'monthly_income',
      categoryName: 'Thu nhập đầu tháng',
      amount: amount,
      type: TransactionType.income,
      date: DateTime(targetYear, targetMonth, 1, 8, 0),
      note: (note != null && note.trim().isNotEmpty)
          ? note.trim()
          : 'Thu nhập đầu tháng $label',
    );

    final existingIdx = transactions.indexWhere((t) => t.id == id);
    if (existingIdx != -1) {
      transactions[existingIdx] = tx;
    } else {
      transactions.add(tx);
    }
    transactions.sort((a, b) => b.date.compareTo(a.date));

    notifyListeners();
    unawaited(
      TelemetryService().logMonthlyIncomeSet(year: targetYear, month: targetMonth),
    );
    _runCloudTask(
      (uid) => _firestoreService.saveTransactionAndGoals(uid, tx, const []),
    );
  }

  SavingsGoal get emergencyFund {
    return savingsGoals.firstWhere(
      (g) => g.id == 'sav-1',
      orElse: () => savingsGoals.isNotEmpty
          ? savingsGoals.first
          : SavingsGoal(
              id: 'sav-1',
              name: 'Mục tiêu Quỹ Dự Phòng (3-6 tháng)',
              targetAmount: 30000000,
              currentAmount: 0,
              icon: 'shield',
              note: 'Tích lũy cộng dồn qua các tháng',
            ),
    );
  }

  void _runCloudTask(Future<void> Function(String uid) task) {
    final uid = _currentUserId;
    if (!_firestoreService.canSyncUid(uid)) return;
    unawaited(
      task(uid).catchError((Object e, StackTrace st) {
        debugPrint('Firestore write error: $e\n$st');
        unawaited(TelemetryService().recordError(e, st, reason: 'firestore_write'));
        if (_currentUserId == uid) {
          _syncError = 'Lỗi lưu dữ liệu lên Firestore.';
          notifyListeners();
        }
      }),
    );
  }

  void addIncome({
    required double amount,
    String note = 'Thu nhập bổ sung',
    DateTime? date,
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
    );
    transactions.insert(0, newTx);
    transactions.sort((a, b) => b.date.compareTo(a.date));

    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.saveTransactionAndGoals(uid, newTx, const []),
    );
  }

  void addExpense({
    required String categoryId,
    required String categoryName,
    required double amount,
    String? subcategory,
    String note = '',
    DateTime? date,
  }) {
    if (amount <= 0) return;

    final newTx = TransactionItem(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      categoryId: categoryId,
      categoryName: categoryName,
      subcategory: subcategory,
      amount: amount,
      type: TransactionType.expense,
      date: date ?? DateTime.now(),
      note: note,
    );
    transactions.insert(0, newTx);
    transactions.sort((a, b) => b.date.compareTo(a.date));

    notifyListeners();
    unawaited(TelemetryService().logExpenseRecorded(categoryId: categoryId));
    _runCloudTask(
      (uid) => _firestoreService.saveTransactionAndGoals(uid, newTx, const []),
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
  }) {
    if (amount <= 0) return;
    final index = transactions.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final oldTx = transactions[index];

    final newCategoryId = type == TransactionType.income
        ? (oldTx.categoryId == 'monthly_income' ? 'monthly_income' : 'income')
        : (categoryId ?? oldTx.categoryId);
    final newCategoryName = type == TransactionType.income
        ? (oldTx.categoryId == 'monthly_income' ? 'Thu nhập đầu tháng' : 'Thu nhập')
        : (categoryName ?? oldTx.categoryName);
    final newSubcategory =
        type == TransactionType.income ? null : (subcategory ?? oldTx.subcategory);

    final updatedTx = TransactionItem(
      id: oldTx.id,
      categoryId: newCategoryId,
      categoryName: newCategoryName,
      subcategory: newSubcategory,
      amount: amount,
      type: type,
      date: date ?? oldTx.date,
      note: note ?? oldTx.note,
    );
    transactions[index] = updatedTx;
    transactions.sort((a, b) => b.date.compareTo(a.date));

    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.saveTransactionAndGoals(uid, updatedTx, const []),
    );
  }

  void deleteTransaction(String id) {
    final index = transactions.indexWhere((t) => t.id == id);
    if (index == -1) return;

    transactions.removeAt(index);
    notifyListeners();
    _runCloudTask(
      (uid) => _firestoreService.deleteTransactionAndSyncGoals(uid, id, const []),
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
