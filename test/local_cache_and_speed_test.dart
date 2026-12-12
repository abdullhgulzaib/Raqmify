import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/network/api_client.dart';
import 'package:raqmify/core/storage/local_cache.dart';
import 'package:raqmify/providers/analytics_provider.dart';
import 'package:raqmify/providers/auth_provider.dart';
import 'package:raqmify/providers/expense_provider.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NetworkMustNotRunAdapter implements HttpClientAdapter {
  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    throw StateError('Unexpected network call during offline init: ${options.path}');
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('raqmify_cache_test_');
    LocalCache.directoryOverride = () async => tempDir;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  tearDown(() async {
    LocalCache.directoryOverride = null;
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('LocalCache (S4)', () {
    test('write, read, and clearUser isolate cached payloads per user', () async {
      await LocalCache.write('user_1', 'expenses', [
        {'id': 'e1', 'title': 'Chai'},
      ]);
      await LocalCache.write('user_2', 'expenses', [
        {'id': 'e2', 'title': 'Paratha'},
      ]);

      final u1 = await LocalCache.read('user_1', 'expenses');
      final u2 = await LocalCache.read('user_2', 'expenses');
      expect(u1, isNotNull);
      expect(u1!['savedAt'], isA<String>());
      expect((u1['data'] as List).single['title'], 'Chai');
      expect((u2!['data'] as List).single['title'], 'Paratha');

      await LocalCache.clearUser('user_1');
      expect(await LocalCache.read('user_1', 'expenses'), isNull);
      expect(await LocalCache.read('user_2', 'expenses'), isNotNull);
    });
  });

  group('Providers stale-while-revalidate cache (S4)', () {
    test('ExpenseProvider.loadFromCache hydrates expenses without blocking loading state', () async {
      await LocalCache.write('u100', 'expenses', [
        {
          '_id': 'exp_1',
          'title': 'Hostel Mess',
          'amount': 4500,
          'category': 'Food',
          'date': '2026-12-10T10:00:00.000Z',
          'paymentMethod': 'Cash',
          'notes': '',
        },
      ]);

      final provider = ExpenseProvider();
      await provider.loadFromCache('u100');

      expect(provider.isLoading, isFalse);
      expect(provider.isFromCache, isTrue);
      expect(provider.lastSyncedAt, isNotNull);
      expect(provider.lastSyncFailed, isFalse);
      expect(provider.expenses.length, 1);
      expect(provider.expenses.first.title, 'Hostel Mess');
    });

    test('SplitProvider.loadFromCache hydrates groups and groupExpenses via shared parser', () async {
      await LocalCache.write('u100', 'summary', {
        'groups': [
          {
            '_id': 'grp_1',
            'name': 'Room 204',
            'category': 'Hostel Roommates',
            'inviteCode': 'ROOM204A',
            'createdBy': 'u100',
            'members': [
              {'user': 'u100', 'name': 'Abdullah', 'email': 'a@test.com', 'role': 'Admin'},
            ],
          },
        ],
        'expenses': [
          {
            '_id': 'sexp_1',
            'title': 'WiFi Bill',
            'totalAmount': 2000,
            'category': 'Bills',
            'groupId': 'grp_1',
            'groupName': 'Room 204',
            'splitType': 'Equal',
            'paidBy': 'u100',
            'paidByName': 'Abdullah',
            'date': '2026-12-10T10:00:00.000Z',
            'splits': [
              {'user': 'u100', 'name': 'Abdullah', 'amount': 2000, 'status': 'Verified'},
            ],
          },
        ],
      });

      final provider = SplitProvider();
      await provider.loadFromCache('u100');

      expect(provider.isLoading, isFalse);
      expect(provider.isFromCache, isTrue);
      expect(provider.lastSyncedAt, isNotNull);
      expect(provider.groups.length, 1);
      expect(provider.groups.first.name, 'Room 204');
      expect(provider.groupExpenses.length, 1);
      expect(provider.groupExpenses.first.title, 'WiFi Bill');
    });
  });

  group('Startup AuthProvider.init() (S1)', () {
    test('completes using local storage only without triggering network requests', () async {
      final adapter = _NetworkMustNotRunAdapter();
      final client = ApiClient();
      final previousAdapter = client.dio.httpClientAdapter;
      client.dio.httpClientAdapter = adapter;

      addTearDown(() {
        client.dio.httpClientAdapter = previousAdapter;
      });

      SharedPreferences.setMockInitialValues({
        'storage_migrated_v2': true,
        'biometric_enabled': true,
        'user_id': 'u_cached',
        'user_name': 'Cached User',
        'user_email': 'cached@raqmify.app',
      });
      FlutterSecureStorage.setMockInitialValues({
        'auth_token': 'cached_jwt_token',
      });

      final auth = AuthProvider();
      await auth.init();

      expect(auth.isInitialized, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.email, 'cached@raqmify.app');
      expect(adapter.callCount, 0);
    });
  });

  group('AnalyticsProvider brightness-aware category colors (D6)', () {
    test('returns distinct high-contrast dark palette vs light palette', () {
      expect(
        AnalyticsProvider.getCategoryColor('Food', dark: false),
        const Color(0xFF0B3D34),
      );
      expect(
        AnalyticsProvider.getCategoryColor('Food', dark: true),
        const Color(0xFF5EE6BE),
      );
      expect(
        AnalyticsProvider.getCategoryColor('Bills & Utilities', dark: true),
        const Color(0xFFD4AF6B),
      );
      expect(
        AnalyticsProvider.getCategoryColor('UnknownCategory', dark: true),
        const Color(0xFFA6B5AE),
      );
    });
  });
}
