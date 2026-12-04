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
import 'package:expense_planner_flutter/services/telemetry_service.dart';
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

  group('Monthly Accumulation & ExpenseProvider tests', () {
    late ExpenseProvider provider;

    setUp(() {
      provider = ExpenseProvider();
      provider.setCurrentUser('test_user_${DateTime.now().microsecondsSinceEpoch}');
    });

    test('setMonthlyIncome creates and updates primary monthly income without duplication', () {
      provider.setMonthlyIncome(amount: 15000000, year: 2026, month: 10);
      expect(provider.getPrimaryMonthlyIncome(2026, 10), 15000000);
      expect(provider.transactions.length, 1);

      provider.setMonthlyIncome(amount: 18000000, year: 2026, month: 10);
      expect(provider.getPrimaryMonthlyIncome(2026, 10), 18000000);
      expect(provider.transactions.length, 1);
      expect(provider.totalIncome, 18000000);
    });

    test('Multi-month cumulative savings calculation across 3 months including overspending', () {
      provider.setMonthlyIncome(amount: 20000000, year: 2026, month: 9);
      provider.addExpense(
        categoryId: 'home',
        categoryName: 'Nhà cửa & Hóa đơn',
        amount: 8000000,
        date: DateTime(2026, 9, 10),
      );

      provider.setMonthlyIncome(amount: 15000000, year: 2026, month: 10);
      provider.addExpense(
        categoryId: 'incident',
        categoryName: 'Phát sinh & Hiếu hỷ',
        amount: 17000000,
        date: DateTime(2026, 10, 15),
      );

      provider.setMonthlyIncome(amount: 18000000, year: 2026, month: 11);
      provider.addExpense(
        categoryId: 'food',
        categoryName: 'Ăn uống',
        amount: 5000000,
        date: DateTime(2026, 11, 20),
      );

      final sep = provider.summaryForMonth(2026, 9);
      expect(sep.previousCumulative, 0);
      expect(sep.monthlyNet, 12000000);
      expect(sep.cumulativeTotal, 12000000);

      final oct = provider.summaryForMonth(2026, 10);
      expect(oct.previousCumulative, 12000000);
      expect(oct.monthlyNet, -2000000);
      expect(oct.cumulativeTotal, 10000000);

      final nov = provider.summaryForMonth(2026, 11);
      expect(nov.previousCumulative, 10000000);
      expect(nov.monthlyNet, 13000000);
      expect(nov.cumulativeTotal, 23000000);

      final dec = provider.summaryForMonth(2026, 12);
      expect(dec.previousCumulative, 23000000);
      expect(dec.cumulativeTotal, 23000000);

      expect(provider.totalAccumulatedSavings, 23000000);
    });

    test('Demo initial data spans 3 months with accurate cumulative savings', () {
      final demoProvider = ExpenseProvider();
      demoProvider.setCurrentUser('user_demo_01');

      expect(demoProvider.previousMonthsAccumulated, 19000000);
      expect(demoProvider.currentMonthSummary.monthlyNet, 14435000);
      expect(demoProvider.totalAccumulatedSavings, 33435000);
    });

    test('Preset CRUD, SavingsGoal progressForAmount, updateTransaction, and reset', () {
      final initialCount = provider.presets.length;
      provider.addPresetItem(
        categoryId: 'food',
        name: 'Bún chả',
        price: 50000,
        unit: 'suất',
      );
      expect(provider.presets.length, initialCount + 1);

      final added = provider.presets.last;
      provider.updatePresetItem(added.id, name: 'Bún chả đặc biệt', price: 65000, unit: 'tô');
      expect(provider.presets.last.price, 65000);
      provider.deletePresetItem(added.id);
      expect(provider.presets.length, initialCount);

      final goal = SavingsGoal(
        id: 'sav-test',
        name: 'Quỹ Test',
        targetAmount: 10000000,
        currentAmount: 0,
      );
      expect(goal.progressForAmount(-500000), 0);
      expect(goal.progressForAmount(5000000), 50);
      expect(goal.progressForAmount(15000000), 100);

      provider.addIncome(amount: 1000000, note: 'Thưởng');
      final txId = provider.transactions.first.id;
      provider.updateTransaction(
        id: txId,
        amount: 200000,
        type: TransactionType.expense,
        categoryId: 'food',
        categoryName: 'Ăn uống',
      );
      expect(provider.totalIncome, 0);
      expect(provider.totalExpense, 200000);

      provider.resetToCleanDefault();
      expect(provider.transactions, isEmpty);
      expect(provider.totalAccumulatedSavings, 0);
    });
  });

  group('Firestore, Export, Reminder & Telemetry safety tests', () {
    test('TransactionItem and AppUser map round-trip', () {
      final date = DateTime(2026, 12, 1, 10, 30);
      final item = TransactionItem(
        id: 'tx_100',
        categoryId: 'monthly_income',
        categoryName: 'Thu nhập đầu tháng',
        amount: 18000000,
        type: TransactionType.income,
        date: date,
        note: 'Thu nhập đầu tháng 12/2026',
      );
      final map = item.toMap();
      expect(map['type'], 'income');
      expect(map['date'], isA<Timestamp>());
      final restored = TransactionItem.fromMap('tx_100', map);
      expect(restored.amount, 18000000);
      expect(restored.date, date);

      final user = AppUser(
        uid: 'uid_abc',
        email: 'user@example.com',
        displayName: 'Nguyễn Văn A',
        createdAt: date,
      );
      final restoredUser = AppUser.fromMap('uid_abc', user.toMap(initialized: true));
      expect(restoredUser.displayName, 'Nguyễn Văn A');
    });

    test('ExportService generates valid UTF-8 BOM CSV and PDF with monthlySummaries', () async {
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
      final summaries = [
        MonthlyAccumulationSummary(
          year: 2026,
          month: 12,
          totalIncome: 18000000,
          totalExpense: 45000,
          previousCumulative: 9500000,
          isCurrentMonth: true,
        ),
      ];
      final goals = [
        SavingsGoal(
          id: 'sav-1',
          name: 'Quỹ Khẩn Cấp',
          targetAmount: 30000000,
          currentAmount: 0,
        ),
      ];

      final csvBytes = ExportService().generateCsvBytes(txs);
      expect(csvBytes.take(3).toList(), [0xEF, 0xBB, 0xBF]);
      expect(utf8.decode(csvBytes.sublist(3)), contains('Ăn uống'));

      final pdfBytes = await ExportService().generatePdfBytes(
        transactions: txs,
        savingsGoals: goals,
        monthlySummaries: summaries,
        totalIncome: 27500000,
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

      await reminder.setEnabled(true);
      await reminder.setReminderTime(const TimeOfDay(hour: 21, minute: 30));
      expect(reminder.isEnabled, true);
      expect(reminder.formattedTime, '21:30');
    });

    test('TelemetryService methods run safely without throwing when Firebase is uninitialized', () async {
      final telemetry = TelemetryService();
      expect(telemetry.buildNavigatorObserver(), isNull);
      await telemetry.initializeGlobalErrorHandling();
      await telemetry.setUserId('user_demo_01');
      await telemetry.setUserId('real_uid_123');
      await telemetry.logLogin('google');
      await telemetry.logSignUp('email');
      await telemetry.logMonthlyIncomeSet(year: 2026, month: 12);
      await telemetry.logExpenseRecorded(categoryId: 'food');
      await telemetry.logReportExported(format: 'pdf');
      await telemetry.recordError(Exception('test'), StackTrace.current, reason: 'unit_test');
    });
  });

  group('UI Widget functional flow tests', () {
    tearDown(() async {
      await AuthService().signOut();
    });

    testWidgets('Login -> PrivacyPolicy -> Demo -> Home -> Analytics -> Profile',
        (WidgetTester tester) async {
      await tester.pumpWidget(const ExpensePlannerApp());
      await tester.pumpAndSettle();

      // Open PrivacyPolicyScreen from LoginScreen
      final privacyBtn = find.text('Chính sách bảo mật & Quyền riêng tư');
      await tester.ensureVisible(privacyBtn);
      await tester.tap(privacyBtn);
      await tester.pumpAndSettle();
      expect(find.text('Chính Sách Bảo Mật'), findsOneWidget);
      expect(find.text('1. Thông tin thu thập'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Login with Demo credentials
      await tester.enterText(find.byType(TextField).at(0), 'demo@gmail.com');
      await tester.enterText(find.byType(TextField).at(1), 'password123');
      final loginBtn = find.text('Đăng Nhập');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pumpAndSettle();

      expect(find.text('Tích lũy cộng dồn qua các tháng'), findsOneWidget);
      expect(find.text('Nạp quỹ'), findsNothing);

      final searchField = find.widgetWithText(TextField, 'Tìm theo ghi chú, mục chi tiêu...');
      await tester.ensureVisible(searchField);
      await tester.enterText(searchField, 'Cơm trưa');
      await tester.pumpAndSettle();
      expect(find.text('1/12 giao dịch'), findsOneWidget);

      await tester.tap(find.text('Danh mục'));
      await tester.pumpAndSettle();
      expect(find.text('Danh Mục Chi Tiêu'), findsOneWidget);

      await tester.tap(find.text('Thống kê'));
      await tester.pumpAndSettle();
      expect(find.text('Thống Kê Chi Tiêu'), findsOneWidget);
      expect(find.text('Bảng cộng dồn tích lũy qua các tháng'), findsOneWidget);

      await tester.tap(find.text('Cá nhân'));
      await tester.pumpAndSettle();
      expect(find.text('Tài Khoản & Tổng Kết Tích Lũy'), findsOneWidget);
      expect(find.text('Tra cứu tích lũy cộng dồn theo tháng'), findsOneWidget);
      expect(find.text('Chính sách bảo mật & Quyền riêng tư'), findsOneWidget);

      await AuthService().signOut();
      await tester.pumpAndSettle();
    });
  });
}
