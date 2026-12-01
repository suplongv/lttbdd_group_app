import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:expense_planner_flutter/main.dart';
import 'package:expense_planner_flutter/models/models.dart';
import 'package:expense_planner_flutter/models/user_model.dart';
import 'package:expense_planner_flutter/providers/auth_provider.dart';
import 'package:expense_planner_flutter/providers/expense_provider.dart';
import 'package:expense_planner_flutter/providers/reminder_provider.dart';
import 'package:expense_planner_flutter/services/auth_service.dart';
import 'package:expense_planner_flutter/services/export_service.dart';
import 'package:expense_planner_flutter/utils/formatters.dart';

void main() {
  SharedPreferences.setMockInitialValues({});

  group('Formatters tests', () {
    test('formatVND formats positive, zero, and negative amounts', () {
      expect(formatVND(0), '0 ₫');
      expect(formatVND(45000), '45.000 ₫');
      expect(formatVND(18000000), '18.000.000 ₫');
      expect(formatVND(-1250000), '-1.250.000 ₫');
    });

    test('formatHeaderDate and formatTransactionDate format properly', () {
      final dt = DateTime(2026, 12, 1, 9, 5);
      expect(formatHeaderDate(dt), 'Thứ 3, 01/12/2026');
      expect(formatTransactionDate(dt), '01/12 09:05');
    });
  });

  group('AuthService & AuthProvider tests', () {
    late AuthProvider authProvider;

    setUp(() async {
      authProvider = AuthProvider();
      await authProvider.logout();
    });

    tearDown(() async {
      await authProvider.logout();
    });

    test('Demo account login succeeds and logout clears session', () async {
      expect(authProvider.isAuthenticated, false);

      final ok = await authProvider.login(
        email: 'demo@gmail.com',
        password: 'password123',
      );
      expect(ok, true);
      expect(authProvider.isAuthenticated, true);
      expect(authProvider.user?.email, 'demo@gmail.com');
      expect(authProvider.errorMessage, isNull);

      await authProvider.logout();
      expect(authProvider.isAuthenticated, false);
      expect(authProvider.user, isNull);
    });

    test('Login with wrong password fails with error message', () async {
      final ok = await authProvider.login(
        email: 'demo@gmail.com',
        password: 'wrongpassword',
      );
      expect(ok, false);
      expect(authProvider.isAuthenticated, false);
      expect(authProvider.errorMessage, isNotNull);
    });

    test('Register validates password length, duplicate email, and creates user', () async {
      final shortPassOk = await authProvider.register(
        email: 'new_short@example.com',
        password: '123',
        displayName: 'Short Pass',
      );
      expect(shortPassOk, false);
      expect(authProvider.errorMessage, contains('6 ký tự'));

      final uniqueEmail = 'test_${DateTime.now().microsecondsSinceEpoch}@example.com';
      final ok = await authProvider.register(
        email: uniqueEmail,
        password: 'password123',
        displayName: 'Người Dùng Test',
      );
      expect(ok, true);
      expect(authProvider.isAuthenticated, true);
      expect(authProvider.user?.displayName, 'Người Dùng Test');

      await authProvider.logout();
      final dupOk = await authProvider.register(
        email: uniqueEmail,
        password: 'password123',
        displayName: 'Duplicate',
      );
      expect(dupOk, false);
      expect(authProvider.errorMessage, isNotNull);
    });

    test('Reset password succeeds for demo account and fails for unknown email', () async {
      final okDemo = await authProvider.resetPassword(email: 'demo@gmail.com');
      expect(okDemo, true);

      final okUnknown = await authProvider.resetPassword(email: 'unknown_user@noexist.local');
      expect(okUnknown, false);
      expect(authProvider.errorMessage, isNotNull);
    });
  });

  group('ExpenseProvider comprehensive CRUD & sync tests', () {
    late ExpenseProvider provider;

    setUp(() {
      provider = ExpenseProvider();
      provider.setCurrentUser('test_user_${DateTime.now().microsecondsSinceEpoch}');
    });

    test('Income, expense, balance, and invalid zero/negative amounts', () {
      expect(provider.totalIncome, 0);
      expect(provider.totalExpense, 0);
      expect(provider.balance, 0);

      provider.addIncome(amount: 0, note: 'Invalid');
      provider.addIncome(amount: -5000, note: 'Invalid');
      provider.addExpense(
        categoryId: 'food',
        categoryName: 'Ăn uống',
        amount: 0,
      );
      expect(provider.transactions, isEmpty);

      provider.addIncome(amount: 10000000, note: 'Lương tháng');
      provider.addExpense(
        categoryId: 'food',
        categoryName: 'Ăn uống',
        amount: 250000,
        note: 'Ăn tối',
      );

      expect(provider.totalIncome, 10000000);
      expect(provider.totalExpense, 250000);
      expect(provider.balance, 9750000);
      expect(provider.transactions.length, 2);
    });

    test('Preset CRUD and quickRecordPreset syncs savings preset', () {
      final initialCount = provider.presets.length;

      provider.addPresetItem(
        categoryId: 'food',
        name: 'Bún chả',
        price: 50000,
        unit: 'suất',
      );
      expect(provider.presets.length, initialCount + 1);

      final added = provider.presets.last;
      provider.updatePresetPrice(added.id, 55000);
      expect(provider.presets.last.price, 55000);

      provider.updatePresetItem(added.id, name: 'Bún chả đặc biệt', price: 65000, unit: 'tô');
      expect(provider.presets.last.name, 'Bún chả đặc biệt');
      expect(provider.presets.last.price, 65000);
      expect(provider.presets.last.unit, 'tô');

      final savingsPreset = provider.presets.firstWhere((p) => p.id == 'p50');
      provider.quickRecordPreset(savingsPreset);
      expect(provider.emergencyFund.currentAmount, savingsPreset.price);

      provider.deletePresetItem(added.id);
      expect(provider.presets.length, initialCount);
    });

    test('SavingsGoal CRUD, clamping withdrawal, and progress cap', () {
      provider.addSavingsGoal(
        name: 'Quỹ Mua Xe',
        targetAmount: 1000000,
        note: 'Xe máy mới',
      );
      final customGoal = provider.savingsGoals.firstWhere((g) => g.name == 'Quỹ Mua Xe');
      expect(customGoal.currentAmount, 0);

      provider.depositToSavings(customGoal.id, 1500000);
      final afterDeposit = provider.savingsGoals.firstWhere((g) => g.id == customGoal.id);
      expect(afterDeposit.currentAmount, 1500000);
      expect(afterDeposit.progressPercentage, 100);

      provider.updateSavingsGoal(customGoal.id, name: 'Quỹ Mua Xe Máy', targetAmount: 3000000);
      final afterUpdate = provider.savingsGoals.firstWhere((g) => g.id == customGoal.id);
      expect(afterUpdate.name, 'Quỹ Mua Xe Máy');
      expect(afterUpdate.progressPercentage, 50);

      final withdrawn = provider.withdrawFromSavings(customGoal.id, 5000000);
      expect(withdrawn, 1500000);
      final afterWithdraw = provider.savingsGoals.firstWhere((g) => g.id == customGoal.id);
      expect(afterWithdraw.currentAmount, 0);
      expect(provider.transactions.first.type, TransactionType.income);
      expect(provider.transactions.first.amount, 1500000);
    });

    test('updateTransaction and deleteTransaction sync savings balance accurately', () {
      provider.depositToSavings('sav-1', 1000000);
      final txId = provider.transactions.first.id;
      expect(provider.emergencyFund.currentAmount, 1000000);

      provider.updateTransaction(
        id: txId,
        amount: 200000,
        type: TransactionType.expense,
        categoryId: 'food',
        categoryName: 'Ăn uống',
      );
      expect(provider.emergencyFund.currentAmount, 0);
      expect(provider.totalExpense, 200000);

      provider.updateTransaction(
        id: txId,
        amount: 300000,
        type: TransactionType.income,
        note: 'Hoàn tiền',
      );
      expect(provider.totalExpense, 0);
      expect(provider.totalIncome, 300000);

      provider.resetToCleanDefault();
      expect(provider.transactions, isEmpty);
      expect(provider.emergencyFund.currentAmount, 0);
    });
  });

  group('Firestore model serialization tests', () {
    test('TransactionItem toMap and fromMap round-trip', () {
      final date = DateTime(2026, 12, 1, 10, 30);
      final item = TransactionItem(
        id: 'tx_100',
        categoryId: 'savings',
        categoryName: 'Tiết kiệm & Dự phòng',
        subcategory: 'Quỹ Dự Phòng Khẩn Cấp (3-6 tháng)',
        amount: 1500000,
        type: TransactionType.expense,
        date: date,
        note: 'Nạp quỹ tháng 12',
        savingsGoalId: 'sav-1',
      );

      final map = item.toMap();
      expect(map['categoryId'], 'savings');
      expect(map['type'], 'expense');
      expect(map['date'], isA<Timestamp>());
      expect(map['savingsGoalId'], 'sav-1');

      final restored = TransactionItem.fromMap('tx_100', map);
      expect(restored.id, 'tx_100');
      expect(restored.categoryId, 'savings');
      expect(restored.categoryName, 'Tiết kiệm & Dự phòng');
      expect(restored.subcategory, 'Quỹ Dự Phòng Khẩn Cấp (3-6 tháng)');
      expect(restored.amount, 1500000);
      expect(restored.type, TransactionType.expense);
      expect(restored.date, date);
      expect(restored.note, 'Nạp quỹ tháng 12');
      expect(restored.savingsGoalId, 'sav-1');
    });

    test('SavingsGoal, PresetItem, and AppUser round-trip', () {
      final goal = SavingsGoal(
        id: 'sav-1',
        name: 'Quỹ Dự Phòng',
        targetAmount: 30000000,
        currentAmount: 5000000,
        icon: 'shield',
        note: 'An toàn',
      );
      final restoredGoal = SavingsGoal.fromMap('sav-1', goal.toMap());
      expect(restoredGoal.name, 'Quỹ Dự Phòng');
      expect(restoredGoal.currentAmount, 5000000);

      final preset = PresetItem(
        id: 'p1',
        categoryId: 'food',
        name: 'Phở bò',
        price: 45000,
        marketPrice: 45000,
        unit: 'tô',
      );
      final restoredPreset = PresetItem.fromMap('p1', preset.toMap());
      expect(restoredPreset.name, 'Phở bò');
      expect(restoredPreset.price, 45000);

      final createdAt = DateTime(2026, 11, 1, 8, 0);
      final user = AppUser(
        uid: 'uid_abc',
        email: 'user@example.com',
        displayName: 'Nguyễn Văn A',
        createdAt: createdAt,
      );
      final userMap = user.toMap(initialized: true);
      expect(userMap['initialized'], true);
      final restoredUser = AppUser.fromMap('uid_abc', userMap);
      expect(restoredUser.displayName, 'Nguyễn Văn A');
      expect(restoredUser.createdAt, createdAt);
    });
  });

  group('Phase 2 features tests (Export, Reminder, Withdraw return, Search)', () {
    test('withdrawFromSavings returns 0 when empty and clamped amount when overdrawn', () {
      final provider = ExpenseProvider();
      provider.setCurrentUser('phase2_withdraw_${DateTime.now().microsecondsSinceEpoch}');

      expect(provider.withdrawFromSavings('sav-1', 500000), 0.0);

      provider.depositToSavings('sav-1', 300000);
      final actual = provider.withdrawFromSavings('sav-1', 900000);
      expect(actual, 300000);
      expect(provider.emergencyFund.currentAmount, 0);
    });

    test('ExportService generates valid UTF-8 BOM CSV and PDF bytes', () async {
      final txs = [
        TransactionItem(
          id: 'tx_1',
          categoryId: 'food',
          categoryName: 'Ăn uống',
          subcategory: 'Phở bò',
          amount: 45000,
          type: TransactionType.expense,
          date: DateTime(2026, 12, 1, 8, 30),
          note: 'Ăn sáng, quận 1',
        ),
      ];
      final goals = [
        SavingsGoal(
          id: 'sav-1',
          name: 'Quỹ Khẩn Cấp',
          targetAmount: 10000000,
          currentAmount: 2000000,
        ),
      ];

      final csvBytes = ExportService().generateCsvBytes(txs);
      expect(csvBytes.take(3).toList(), [0xEF, 0xBB, 0xBF]);
      final csvText = utf8.decode(csvBytes.sublist(3));
      expect(csvText, contains('Ăn uống'));
      expect(csvText, contains('"Ăn sáng, quận 1"'));

      final pdfBytes = await ExportService().generatePdfBytes(
        transactions: txs,
        savingsGoals: goals,
        totalIncome: 5000000,
        totalExpense: 45000,
      );
      expect(pdfBytes.length, greaterThan(100));
      expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');
    });

    test('ReminderProvider persists enable state and custom TimeOfDay', () async {
      SharedPreferences.setMockInitialValues({});
      final reminder = ReminderProvider();
      await reminder.loadSettings();
      expect(reminder.isEnabled, false);
      expect(reminder.formattedTime, '20:00');

      await reminder.setEnabled(true);
      await reminder.setReminderTime(const TimeOfDay(hour: 21, minute: 30));
      expect(reminder.isEnabled, true);
      expect(reminder.formattedTime, '21:30');

      final reloaded = ReminderProvider();
      await reloaded.loadSettings();
      expect(reloaded.isEnabled, true);
      expect(reloaded.formattedTime, '21:30');
    });

    testWidgets('UI flow: Login -> 4 tabs -> HomeScreen search filter', (WidgetTester tester) async {
      await tester.pumpWidget(const ExpensePlannerApp());
      await tester.pumpAndSettle();

      expect(find.text('Sổ Chi Tiêu Thông Minh'), findsOneWidget);
      expect(find.text('Đăng nhập bằng Google'), findsOneWidget);

      final demoButton = find.text('Đăng nhập nhanh với tài khoản Demo');
      await tester.ensureVisible(demoButton);
      await tester.tap(demoButton);
      await tester.pumpAndSettle();

      expect(find.text('Tổng số dư hiện có'), findsOneWidget);
      expect(find.text('Ghi nhanh chi tiêu'), findsOneWidget);

      // Search filter on HomeScreen
      final searchField = find.widgetWithText(TextField, 'Tìm theo ghi chú, mục chi tiêu...');
      expect(searchField, findsOneWidget);
      await tester.ensureVisible(searchField);
      await tester.enterText(searchField, 'Cơm trưa');
      await tester.pumpAndSettle();
      expect(find.text('1/7 giao dịch'), findsOneWidget);

      // Switch through remaining tabs
      await tester.tap(find.text('Danh mục'));
      await tester.pumpAndSettle();
      expect(find.text('Danh Mục Chi Tiêu'), findsOneWidget);

      await tester.tap(find.text('Thống kê'));
      await tester.pumpAndSettle();
      expect(find.text('Thống Kê Chi Tiêu'), findsOneWidget);

      await tester.tap(find.text('Cá nhân'));
      await tester.pumpAndSettle();
      expect(find.text('Tài Khoản & Quỹ Tiết Kiệm'), findsOneWidget);

      await AuthService().signOut();
      await tester.pumpAndSettle();
    });
  });
}
