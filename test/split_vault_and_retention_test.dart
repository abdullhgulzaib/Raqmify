import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/network/api_client.dart';
import 'package:raqmify/core/services/retention_service.dart';
import 'package:raqmify/models/expense_model.dart';
import 'package:raqmify/models/group_model.dart';
import 'package:raqmify/models/split_expense_model.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestMockAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> expenses = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    dynamic requestStream,
    dynamic cancelFuture,
  ) async {
    if (options.method == 'POST' && options.path.contains('/proof')) {
      for (var exp in expenses) {
        final splits = exp['splits'] as List<dynamic>? ?? [];
        for (var s in splits) {
          if (s is Map && options.path.contains(s['userId']?.toString() ?? '')) {
            s['status'] = 'UnderReview';
            s['proofTid'] = options.data?['transactionId'] ?? options.data?['proofTid'];
          }
        }
      }
      return ResponseBody.fromString(
        jsonEncode({'message': 'Proof submitted successfully'}),
        200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    }

    if (options.method == 'POST' && options.path.contains('/verify')) {
      final isApprove = options.data?['action'] == 'APPROVE' || options.data?['approve'] == true;
      for (var exp in expenses) {
        final splits = exp['splits'] as List<dynamic>? ?? [];
        for (var s in splits) {
          if (s is Map && options.path.contains(s['userId']?.toString() ?? '')) {
            s['status'] = isApprove ? 'Verified' : 'Unpaid';
          }
        }
      }
      return ResponseBody.fromString(
        jsonEncode({'message': 'Proof verified successfully'}),
        200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    }

    if (options.method == 'POST' && options.path.contains('/splitvault/expenses') && !options.path.contains('/splits/')) {
      final createdExp = {
        '_id': 'exp_test_${DateTime.now().millisecondsSinceEpoch}',
        'title': options.data?['title'] ?? 'Test Expense',
        'totalAmount': options.data?['totalAmount'] ?? 2000.0,
        'category': options.data?['category'] ?? 'Food',
        'paidBy': options.data?['paidBy'] ?? 'user_rana',
        'paidByName': options.data?['paidByName'] ?? 'Rana Abdullah',
        'groupId': options.data?['groupId'] ?? 'grp_1',
        'groupName': options.data?['groupName'] ?? 'Hostel 304',
        'splitType': 'Equal',
        'splits': options.data?['splits'] ?? [],
      };
      expenses.insert(0, createdExp);
      return ResponseBody.fromString(
        jsonEncode({'expense': createdExp}),
        201,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    }

    if (options.method == 'POST' && options.path.contains('/splitvault/groups') && !options.path.contains('/members') && !options.path.contains('/join')) {
      final grp = {
        '_id': 'grp_test_${DateTime.now().millisecondsSinceEpoch}',
        'name': options.data?['name'] ?? 'Test Group',
        'description': options.data?['description'] ?? '',
        'category': options.data?['category'] ?? 'Hostel',
        'inviteCode': 'GRPTEST',
        'members': [],
      };
      return ResponseBody.fromString(
        jsonEncode({'group': grp}),
        201,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    }

    if (options.method == 'GET' && options.path.contains('/splitvault/summary')) {
      return ResponseBody.fromString(
        jsonEncode({'groups': [], 'allExpenses': expenses}),
        200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    }

    return ResponseBody.fromString(
      jsonEncode({'success': true}),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Split Vault Expense & Proof Tests', () {
    late ApiClient apiClient;

    setUp(() {
      apiClient = ApiClient();
      apiClient.dio.httpClientAdapter = TestMockAdapter();
    });

    tearDown(() {
      apiClient.dio.httpClientAdapter = HttpClientAdapter();
    });

    test('createSplitExpense optimistically adds expense and computes net balances', () async {
      final provider = SplitProvider(apiClient: apiClient);
      provider.clearData();

      const currentUserId = 'user_rana';
      const roommateId = 'user_ali';

      final result = await provider.createSplitExpense(
        title: 'Room Dinner',
        totalAmount: 2000.0,
        category: 'Food',
        groupId: 'grp_1',
        groupName: 'Hostel 304',
        splitType: 'Equal',
        paidByUserId: currentUserId,
        paidByName: 'Rana Abdullah',
        notes: 'Biryani split',
        participants: [
          {'userId': currentUserId, 'name': 'Rana Abdullah', 'amount': 1000.0, 'percentage': 50.0},
          {'userId': roommateId, 'name': 'Ali', 'amount': 1000.0, 'percentage': 50.0},
        ],
      );

      expect(result.isSuccess, isTrue);
      expect(provider.groupExpenses.length, equals(1));
      expect(provider.totalSharedSpend, equals(2000.0));

      final owedToRana = provider.getAmountYoureOwed(currentUserId);
      expect(owedToRana, equals(1000.0));

      final debts = provider.calculateNetBalances(currentUserId);
      expect(debts.length, equals(1));
      expect(debts.first.fromUserId, equals(roommateId));
      expect(debts.first.toUserId, equals(currentUserId));
      expect(debts.first.netAmount.inRupees, equals(1000.0));
    });

    test('submitProof and verifyProof update split share status and adjust debt', () async {
      final provider = SplitProvider(apiClient: apiClient);
      provider.clearData();

      const currentUserId = 'user_rana';
      const roommateId = 'user_ali';

      final createRes = await provider.createSplitExpense(
        title: 'Electricity Bill',
        totalAmount: 4000.0,
        category: 'Utilities',
        groupId: 'grp_1',
        groupName: 'Hostel 304',
        splitType: 'Equal',
        paidByUserId: currentUserId,
        paidByName: 'Rana Abdullah',
        notes: 'Monthly bill',
        participants: [
          {'userId': currentUserId, 'name': 'Rana Abdullah', 'amount': 2000.0, 'percentage': 50.0},
          {'userId': roommateId, 'name': 'Ali', 'amount': 2000.0, 'percentage': 50.0},
        ],
      );

      final expId = createRes.dataOrNull!.id;

      // 1. Submit proof
      await provider.submitProof(
        expenseId: expId,
        userId: roommateId,
        transactionId: 'EP-12345678',
        paymentMethod: 'Easypaisa',
      );

      final pendingProofs = provider.getPendingVerificationsForCreditor(currentUserId);
      expect(pendingProofs.length, equals(1));
      expect(pendingProofs.first.share.proofTid, equals('EP-12345678'));
      expect(pendingProofs.first.share.status, equals('UnderReview'));

      // 2. Verify proof (approve)
      await provider.verifyProof(
        expenseId: expId,
        userId: roommateId,
        approve: true,
      );

      final updatedPending = provider.getPendingVerificationsForCreditor(currentUserId);
      expect(updatedPending.isEmpty, isTrue);

      final remainingOwed = provider.getAmountYoureOwed(currentUserId);
      expect(remainingOwed, equals(0.0));
    });

    test('deleteSplitExpense optimistically removes expense immediately', () async {
      final provider = SplitProvider(apiClient: apiClient);
      final createRes = await provider.createSplitExpense(
        title: 'Snacks',
        totalAmount: 1000.0,
        category: 'Food',
        groupId: 'grp_1',
        groupName: 'Hostel 304',
        splitType: 'Equal',
        paidByUserId: 'user_rana',
        paidByName: 'Rana',
        notes: 'Late night snacks',
        participants: [
          {'userId': 'user_rana', 'name': 'Rana', 'amount': 1000.0, 'percentage': 100.0},
        ],
      );

      final expId = createRes.dataOrNull!.id;
      expect(provider.groupExpenses.any((e) => e.id == expId), isTrue);

      // Optimistic delete
      final deleteFuture = provider.deleteSplitExpense(expId);
      // Immediately removed from local state
      expect(provider.groupExpenses.any((e) => e.id == expId), isFalse);

      final res = await deleteFuture;
      expect(res.isSuccess, isTrue);
      expect(provider.groupExpenses.any((e) => e.id == expId), isFalse);
    });

    test('deleteGroup optimistically removes group and its expenses', () async {
      final provider = SplitProvider(apiClient: apiClient);
      final createRes = await provider.createGroup(
        name: 'New Hostel Group',
        description: 'Room 101',
        category: 'Hostel',
        currentUserId: 'user_rana',
        currentUserName: 'Rana',
      );

      final grpId = createRes.dataOrNull!.id;
      expect(grpId.isNotEmpty, isTrue);
      expect(provider.groups.any((g) => g.id == grpId), isTrue);

      final deleteFuture = provider.deleteGroup(grpId);
      // Immediately removed from local state
      expect(provider.groups.any((g) => g.id == grpId), isFalse);

      final res = await deleteFuture;
      expect(res.isSuccess, isTrue);
      expect(provider.groups.any((g) => g.id == grpId), isFalse);
    });

    test('GroupModel.fromJson and SplitExpenseModel.fromJson handle wrapped payload correctly', () {
      final wrappedGroup = {
        'group': {
          '_id': 'grp_wrapped_99',
          'name': 'Wrapped Group',
          'inviteCode': 'CODE99',
        }
      };
      final parsedGroup = GroupModel.fromJson(wrappedGroup);
      expect(parsedGroup.id, equals('grp_wrapped_99'));
      expect(parsedGroup.name, equals('Wrapped Group'));
      expect(parsedGroup.inviteCode, equals('CODE99'));

      final wrappedExpense = {
        'expense': {
          '_id': 'exp_wrapped_88',
          'title': 'Wrapped Pizza',
          'totalAmount': 1500.0,
          'paidBy': 'user_rana',
        }
      };
      final parsedExpense = SplitExpenseModel.fromJson(wrappedExpense);
      expect(parsedExpense.id, equals('exp_wrapped_88'));
      expect(parsedExpense.title, equals('Wrapped Pizza'));
      expect(parsedExpense.totalAmount, equals(1500.0));
    });
  });

  group('Retention Notice Dismissal Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('dismissRetentionNotice marks dismissed and suppresses alert', () async {
      final retentionService = RetentionService();
      expect(await retentionService.isRetentionNoticeDismissed(), isFalse);

      final expenses = [
        ExpenseModel(
          id: 'exp_old',
          title: 'Old Expense',
          amount: 500.0,
          category: 'Food',
          date: DateTime.now().subtract(const Duration(days: 56)),
          paymentMethod: 'Cash',
        ),
      ];

      final statusBefore = await retentionService.checkCleanupStatus(expenses);
      expect(statusBefore, isNotNull);
      expect(statusBefore!.isApproachingPrune, isTrue);

      // Dismiss notice
      await retentionService.dismissRetentionNotice();
      expect(await retentionService.isRetentionNoticeDismissed(), isTrue);

      final statusAfter = await retentionService.checkCleanupStatus(expenses);
      expect(statusAfter, isNull);
    });
  });
}
