import 'package:flutter_test/flutter_test.dart';
import 'package:expense_planner_flutter/main.dart';
import 'package:expense_planner_flutter/providers/expense_provider.dart';
import 'package:expense_planner_flutter/models/models.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ExpensePlannerApp());
    expect(find.byType(ExpensePlannerApp), findsOneWidget);
  });

  group('Database / ExpenseProvider tests', () {
    test('Initial savings goals match initial savings transactions', () {
      final provider = ExpenseProvider();
      final sav1 = provider.savingsGoals.firstWhere((g) => g.id == 'sav-1');
      final sav2 = provider.savingsGoals.firstWhere((g) => g.id == 'sav-2');

      expect(sav1.currentAmount, 5000000);
      expect(sav2.currentAmount, 2500000);
    });

    test('Deposit, withdraw, and deleteTransaction keep SavingsGoal in sync', () {
      final provider = ExpenseProvider();
      final initialFund = provider.emergencyFund.currentAmount;

      // Deposit 1,000,000 into sav-1
      provider.depositToSavings('sav-1', 1000000);
      expect(provider.emergencyFund.currentAmount, initialFund + 1000000);

      // Delete that deposit transaction -> should revert sav-1 back to initialFund
      final depositTx = provider.transactions.first;
      provider.deleteTransaction(depositTx.id);
      expect(provider.emergencyFund.currentAmount, initialFund);

      // Withdraw 500,000 from sav-1
      provider.withdrawFromSavings('sav-1', 500000);
      expect(provider.emergencyFund.currentAmount, initialFund - 500000);

      // Delete that withdrawal transaction -> should restore 500,000 back to sav-1
      final withdrawTx = provider.transactions.first;
      provider.deleteTransaction(withdrawTx.id);
      expect(provider.emergencyFund.currentAmount, initialFund);
    });

    test('Update transaction updates amount and savings goal properly', () {
      final provider = ExpenseProvider();
      final initialFund = provider.emergencyFund.currentAmount;

      provider.depositToSavings('sav-1', 1000000);
      final tx = provider.transactions.first;
      expect(provider.emergencyFund.currentAmount, initialFund + 1000000);

      provider.updateTransaction(
        id: tx.id,
        amount: 2000000,
        type: TransactionType.expense,
        categoryId: 'savings',
        categoryName: 'Tiết kiệm & Dự phòng',
      );
      expect(provider.emergencyFund.currentAmount, initialFund + 2000000);
    });

    test('Per-user data isolation works across accounts', () {
      final provider = ExpenseProvider();
      provider.setCurrentUser('user_demo_01');
      expect(provider.transactions.isNotEmpty, true);

      // Switch to a brand new user
      provider.setCurrentUser('new_user_99');
      expect(provider.transactions.isEmpty, true);
      expect(provider.emergencyFund.currentAmount, 0);

      provider.addIncome(amount: 5000000, note: 'Lương mới');
      expect(provider.transactions.length, 1);

      // Switch back to demo user -> demo user's transactions remain intact
      provider.setCurrentUser('user_demo_01');
      expect(provider.transactions.length, greaterThan(1));
    });
  });
}
