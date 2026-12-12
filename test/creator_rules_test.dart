import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/models/expense_model.dart';
import 'package:raqmify/models/split_expense_model.dart';
import 'package:raqmify/providers/auth_provider.dart';
import 'package:raqmify/providers/expense_provider.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:raqmify/screens/expenses/expenses_tab.dart';
import 'package:raqmify/screens/split_vault/widgets/split_activity_tab_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSplitProvider extends SplitProvider {
  final List<SplitExpenseModel> _items;
  _FakeSplitProvider(this._items);

  @override
  List<SplitExpenseModel> get groupExpenses => _items;

  @override
  List<SplitExpenseModel> getExpensesForGroup(String? groupId) => _items;
}

class _FakeExpenseProvider extends ExpenseProvider {
  final List<ExpenseModel> _items;
  _FakeExpenseProvider(this._items);

  @override
  List<ExpenseModel> get expenses => _items;

  @override
  List<ExpenseModel> get filteredExpenses => _items;

  @override
  bool get isLoading => false;
}

class _FakeAuthProvider extends AuthProvider {
  @override
  bool get isPrivacyMasked => false;

  @override
  bool get isDemoUser => true;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Chunk C3: SplitExpenseModel creator & payment helpers', () {
    test('isCreatedBy matches only the creator userId', () {
      final exp = SplitExpenseModel(
        id: 'e1',
        title: 'Biryani',
        totalAmount: 1000,
        paidByUserId: 'u_creator',
        paidByName: 'Gulu',
        date: DateTime(2026, 12, 12),
        splits: [
          SplitMemberShare(userId: 'u_creator', name: 'Gulu', amount: 500, status: 'Verified'),
          SplitMemberShare(userId: 'u_other', name: 'Rehman', amount: 500, status: 'Unpaid'),
        ],
      );

      expect(exp.isCreatedBy('u_creator'), isTrue);
      expect(exp.isCreatedBy('u_other'), isFalse);
      expect(exp.isCreatedBy(''), isFalse);
    });

    test('hasPayments ignores payer Verified share and flags non-payer payment activity', () {
      SplitExpenseModel makeWithStatus(String status, {double paidAmount = 0}) {
        return SplitExpenseModel(
          id: 'e1',
          title: 'Ration',
          totalAmount: 1000,
          paidByUserId: 'u_creator',
          paidByName: 'Gulu',
          date: DateTime(2026, 12, 12),
          splits: [
            SplitMemberShare(userId: 'u_creator', name: 'Gulu', amount: 500, status: 'Verified'),
            SplitMemberShare(
              userId: 'u_other',
              name: 'Rehman',
              amount: 500,
              status: status,
              paidAmount: paidAmount,
            ),
          ],
        );
      }

      expect(makeWithStatus('Unpaid').hasPayments, isFalse);
      expect(makeWithStatus('Verified').hasPayments, isTrue);
      expect(makeWithStatus('UnderReview').hasPayments, isTrue);
      expect(makeWithStatus('PartiallyPaid', paidAmount: 200).hasPayments, isTrue);
      expect(makeWithStatus('Unpaid', paidAmount: 50).hasPayments, isTrue);
    });
  });

  group('Chunk C3: UI creator-only and locked entry rules', () {
    testWidgets('non-creator sees Added by NAME and no Delete Expense button', (tester) async {
      final expense = SplitExpenseModel(
        id: 'e1',
        title: 'Room Dinner',
        totalAmount: 1200,
        paidByUserId: 'u_creator',
        paidByName: 'Gulu',
        date: DateTime(2026, 12, 12),
        splits: [
          SplitMemberShare(userId: 'u_creator', name: 'Gulu', amount: 600, status: 'Verified'),
          SplitMemberShare(userId: 'u_other', name: 'Rehman', amount: 600, status: 'Unpaid'),
        ],
      );
      final provider = _FakeSplitProvider([expense]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SplitActivityTabView(
              splitProvider: provider,
              currentUserId: 'u_other',
              isMasked: false,
              onCreateExpense: () {},
            ),
          ),
        ),
      );

      // Expand the expense card
      await tester.tap(find.text('Room Dinner'));
      await tester.pumpAndSettle();

      expect(find.text('Added by Gulu'), findsOneWidget);
      expect(find.text('Delete Expense'), findsNothing);
    });

    testWidgets('creator with paid share sees disabled Delete Expense with helper text', (tester) async {
      final expense = SplitExpenseModel(
        id: 'e2',
        title: 'Internet Bill',
        totalAmount: 2000,
        paidByUserId: 'u_creator',
        paidByName: 'Gulu',
        date: DateTime(2026, 12, 12),
        splits: [
          SplitMemberShare(userId: 'u_creator', name: 'Gulu', amount: 1000, status: 'Verified'),
          SplitMemberShare(userId: 'u_other', name: 'Rehman', amount: 1000, status: 'Verified'),
        ],
      );
      final provider = _FakeSplitProvider([expense]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SplitActivityTabView(
              splitProvider: provider,
              currentUserId: 'u_creator',
              isMasked: false,
              onCreateExpense: () {},
            ),
          ),
        ),
      );

      await tester.tap(find.text('Internet Bill'));
      await tester.pumpAndSettle();

      expect(find.text('Has payments, cannot be deleted'), findsOneWidget);
      final btn = tester.widget<TextButton>(
        find.ancestor(of: find.text('Delete Expense'), matching: find.byType(TextButton)),
      );
      expect(btn.onPressed, isNull);
    });

    testWidgets('group-share personal expense shows Group expense chip and supports swipe + detail delete', (tester) async {
      final shareExpense = ExpenseModel(
        id: 'p1',
        title: 'Dinner (My Share)',
        amount: 500,
        category: 'Food',
        date: DateTime(2026, 12, 12),
        paymentMethod: 'Card',
        splitExpenseId: 'split_123',
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => _FakeAuthProvider()),
            ChangeNotifierProvider<ExpenseProvider>(create: (_) => _FakeExpenseProvider([shareExpense])),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: ExpensesTab()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Group expense'), findsOneWidget);
      expect(find.byType(Dismissible), findsOneWidget);

      // Open detail sheet: delete & edit actions are available
      await tester.tap(find.text('Dinner (My Share)'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Delete Expense'), findsOneWidget);
      expect(find.byTooltip('Edit Expense'), findsOneWidget);
      expect(find.text('Edit Expense'), findsOneWidget);
    });

    test('ExpenseModel.toApiPayload omits local temp id and syncStatus', () {
      final temp = ExpenseModel(
        id: 'exp_1797113195596',
        title: 'test',
        amount: 200,
        category: 'Food',
        date: DateTime(2026, 12, 13),
        paymentMethod: 'Cash',
        syncStatus: 'pending',
      );
      final payload = temp.toApiPayload();
      expect(payload.containsKey('id'), isFalse);
      expect(payload.containsKey('_id'), isFalse);
      expect(payload.containsKey('syncStatus'), isFalse);
      expect(payload['title'], 'test');
      expect(payload['amount'], 200.0);
    });
  });
}
