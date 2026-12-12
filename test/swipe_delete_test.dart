import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raqmify/core/network/result.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/models/expense_model.dart';
import 'package:raqmify/models/split_expense_model.dart';
import 'package:raqmify/providers/auth_provider.dart';
import 'package:raqmify/providers/expense_provider.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:raqmify/screens/expenses/expenses_tab.dart';
import 'package:raqmify/screens/split_vault/widgets/split_activity_tab_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAuthProvider extends AuthProvider {
  @override
  bool get isPrivacyMasked => false;

  @override
  bool get isDemoUser => true;
}

class _TestExpenseProvider extends ExpenseProvider {
  final List<ExpenseModel> _items;
  final List<String> deletedIds = [];

  _TestExpenseProvider(this._items);

  @override
  List<ExpenseModel> get expenses => _items;

  @override
  List<ExpenseModel> get filteredExpenses => _items;

  @override
  bool get isLoading => false;

  @override
  Future<Result<void>> deleteExpense(String id) async {
    deletedIds.add(id);
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
    return const Success(null);
  }
}

class _TestSplitProvider extends SplitProvider {
  final List<SplitExpenseModel> _items;
  final List<String> deletedIds = [];

  _TestSplitProvider(this._items);

  @override
  List<SplitExpenseModel> get groupExpenses => _items;

  @override
  List<SplitExpenseModel> getExpensesForGroup(String? groupId) => _items;

  @override
  Future<Result<void>> deleteSplitExpense(String id) async {
    deletedIds.add(id);
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
    return const Success(null);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Chunk C4: Two-step swipe delete', () {
    testWidgets('swiping right shows confirm sheet; Cancel keeps row; Delete removes it', (tester) async {
      final provider = _TestExpenseProvider([
        ExpenseModel(
          id: 'exp_1',
          title: 'Campus Coffee',
          amount: 350,
          category: 'Food',
          date: DateTime(2026, 12, 12),
          paymentMethod: 'Cash',
        ),
      ]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => _TestAuthProvider()),
            ChangeNotifierProvider<ExpenseProvider>(create: (_) => provider),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ExpensesTab(
                verifyDeletionOverride: (_) async => true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // One-time hint appears
      expect(find.text('Swipe a row to the right to delete'), findsOneWidget);

      // Step 1: swipe left-to-right -> confirmation sheet appears
      await tester.drag(find.text('Campus Coffee'), const Offset(500, 0));
      await tester.pumpAndSettle();

      expect(find.text('Delete "Campus Coffee"?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tap Cancel -> row stays
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Campus Coffee'), findsOneWidget);
      expect(provider.deletedIds, isEmpty);

      // Swipe right again -> tap Delete -> mocked verification passes -> row removed
      await tester.drag(find.text('Campus Coffee'), const Offset(500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(provider.deletedIds, ['exp_1']);
      expect(find.text('Campus Coffee'), findsNothing);
    });

    testWidgets('SplitVault Activity allows swipe only on creator unpaid rows', (tester) async {
      final creatorUnpaid = SplitExpenseModel(
        id: 'sp_own',
        title: 'Chai Round',
        totalAmount: 200,
        paidByUserId: 'u_me',
        paidByName: 'Me',
        date: DateTime(2026, 12, 12),
        splits: [
          SplitMemberShare(userId: 'u_me', name: 'Me', amount: 100, status: 'Verified'),
          SplitMemberShare(userId: 'u_other', name: 'Ali', amount: 100, status: 'Unpaid'),
        ],
      );
      final othersExpense = SplitExpenseModel(
        id: 'sp_other',
        title: 'Pizza Night',
        totalAmount: 1500,
        paidByUserId: 'u_other',
        paidByName: 'Ali',
        date: DateTime(2026, 12, 12),
        splits: [
          SplitMemberShare(userId: 'u_other', name: 'Ali', amount: 750, status: 'Verified'),
          SplitMemberShare(userId: 'u_me', name: 'Me', amount: 750, status: 'Unpaid'),
        ],
      );

      final provider = _TestSplitProvider([creatorUnpaid, othersExpense]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SplitActivityTabView(
              splitProvider: provider,
              currentUserId: 'u_me',
              isMasked: false,
              onCreateExpense: () {},
              verifyDeletionOverride: (_) async => true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Only 1 Dismissible (for creatorUnpaid; not for othersExpense)
      expect(find.byType(Dismissible), findsOneWidget);

      await tester.drag(find.text('Chai Round'), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Delete "Chai Round"?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(provider.deletedIds, ['sp_own']);
    });
  });
}
