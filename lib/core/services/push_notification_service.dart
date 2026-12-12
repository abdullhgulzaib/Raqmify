import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:open_filex/open_filex.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';
import '../network/api_client.dart';

const String kRaqmifyAlertChannelId = 'raqmify_alerts';
const String kRaqmifyAlertChannelName = 'SplitVault & Payment Alerts';
const String kRaqmifyAlertChannelDesc =
    'Important updates for shared splits, payment proofs, and balance reminders.';
const String kRaqmifyDownloadChannelId = 'raqmify_downloads';
const String kRaqmifyDownloadChannelName = 'Downloads';
const String kRaqmifyDownloadChannelDesc =
    'Notifications when exported PDF statements finish saving.';
const String _kPushEnabledPrefKey = 'push_notifications_enabled';
const String _kLastFcmTokenPrefKey = 'last_fcm_device_token';

/// Top-level handler required by Firebase Messaging for background/terminated messages.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[PushNotificationService] Background init error: $e');
    }
  }
}

/// Manages Firebase Cloud Messaging (FCM) tokens, foreground local banners,
/// notification tap routing, and user opt-in preferences.
class PushNotificationService {
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final ApiClient _apiClient = ApiClient();
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _localInitialized = false;
  bool _firebaseAvailable = false;
  String? _currentToken;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  /// Pending tap payload captured if the app was launched from a terminated state
  /// before [MainNavigationScreen] attached its tap handler.
  Map<String, dynamic>? _pendingTapPayload;

  VoidCallback? _onForegroundMessage;
  void Function(Map<String, dynamic> data)? _onNotificationTap;

  bool get isFirebaseAvailable => _firebaseAvailable;

  /// Initialize Firebase + local notifications safely. Never throws so startup
  /// and widget tests without native plugins remain unaffected.
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseAvailable = true;

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await _initLocalNotifications();

      // Foreground message handler: show an OS banner + refresh in-app state
      _onMessageSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        await _showForegroundBanner(message);
        _onForegroundMessage?.call();
      });

      // Background -> foreground tap handler
      _onMessageOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _dispatchNotificationTap(message.data);
      });

      // Terminated -> launch tap handler
      final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        _pendingTapPayload = Map<String, dynamic>.from(initialMessage.data);
      }

      // Keep backend updated whenever FCM registers or rotates the device token
      _onTokenRefreshSub = FirebaseMessaging.instance.onRegistered.listen((String newToken) {
        _currentToken = newToken;
        unawaited(_cacheToken(newToken));
        unawaited(_registerTokenIfAllowed(newToken));
      });
    } catch (e) {
      _firebaseAvailable = false;
      if (kDebugMode) {
        debugPrint('[PushNotificationService.initialize] Skipped/unavailable: $e');
      }
    }
  }

  Future<void> _initLocalNotifications() async {
    if (_localInitialized || kIsWeb) return;
    _localInitialized = true;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        Map<String, dynamic> data = {};
        if (response.payload != null && response.payload!.isNotEmpty) {
          try {
            final decoded = jsonDecode(response.payload!);
            if (decoded is Map<String, dynamic>) {
              data = decoded;
            }
          } catch (_) {}
        }
        _dispatchNotificationTap(data);
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        kRaqmifyAlertChannelId,
        kRaqmifyAlertChannelName,
        description: kRaqmifyAlertChannelDesc,
        importance: Importance.high,
        playSound: true,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        kRaqmifyDownloadChannelId,
        kRaqmifyDownloadChannelName,
        description: kRaqmifyDownloadChannelDesc,
        importance: Importance.defaultImportance,
        playSound: false,
      ),
    );
  }

  /// Displays a local notification when a PDF statement finishes saving.
  /// Independent of the user's push notification opt-in toggle.
  Future<bool> showDownloadNotification({
    required String displayName,
    required String filePath,
  }) async {
    if (kIsWeb) return false;
    try {
      await _initLocalNotifications();

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final enabled = await androidPlugin.areNotificationsEnabled();
        if (enabled == false) {
          final granted = await androidPlugin.requestNotificationsPermission();
          if (granted != true) {
            return false;
          }
        }
      }

      const androidDetails = AndroidNotificationDetails(
        kRaqmifyDownloadChannelId,
        kRaqmifyDownloadChannelName,
        channelDescription: kRaqmifyDownloadChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: false,
        color: Color(0xFF00C896),
        icon: '@mipmap/ic_launcher',
      );

      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: 'Statement downloaded',
        body: '$displayName saved in Downloads',
        notificationDetails: const NotificationDetails(android: androidDetails),
        payload: jsonEncode({
          'type': 'pdf',
          'path': filePath,
        }),
      );
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[PushNotificationService.showDownloadNotification] $e');
      }
      return false;
    }
  }

  Future<void> _showForegroundBanner(RemoteMessage message) async {
    final enabled = await isPushEnabled();
    if (!enabled) return;

    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'Raqmify';
    final body = message.notification?.body ??
        message.data['body']?.toString() ??
        '';

    if (title.isEmpty && body.isEmpty) return;

    const androidDetails = AndroidNotificationDetails(
      kRaqmifyAlertChannelId,
      kRaqmifyAlertChannelName,
      channelDescription: kRaqmifyAlertChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFF00C896),
      icon: '@mipmap/ic_launcher',
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: androidDetails),
      payload: jsonEncode(message.data),
    );
  }

  void _dispatchNotificationTap(Map<String, dynamic> data) {
    if (data['type'] == 'pdf') {
      final path = data['path']?.toString() ?? '';
      if (path.isNotEmpty) {
        unawaited(OpenFilex.open(path, type: 'application/pdf'));
      }
      return;
    }
    if (_onNotificationTap != null) {
      _onNotificationTap!.call(data);
    } else {
      _pendingTapPayload = data;
    }
  }

  /// Attach UI handlers from [MainNavigationScreen] once the user is inside the app.
  void attachUiHandlers({
    required VoidCallback onForegroundMessage,
    required void Function(Map<String, dynamic> data) onNotificationTap,
  }) {
    _onForegroundMessage = onForegroundMessage;
    _onNotificationTap = onNotificationTap;

    if (_pendingTapPayload != null) {
      final payload = _pendingTapPayload!;
      _pendingTapPayload = null;
      scheduleMicrotask(() => _onNotificationTap?.call(payload));
    }
  }

  void detachUiHandlers() {
    _onForegroundMessage = null;
    _onNotificationTap = null;
  }

  Future<bool> isPushEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPushEnabledPrefKey) ?? true;
  }

  /// Request permission (Android 13+) and register the device token with the backend
  /// after the user is authenticated.
  Future<void> syncOnAuthenticated() async {
    if (!_firebaseAvailable) return;
    final enabled = await isPushEnabled();
    if (!enabled) return;

    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      await FirebaseMessaging.instance.register();
      final token = _currentToken ?? await _getCachedToken();
      if (token != null && token.isNotEmpty) {
        await _registerTokenOnServer(token);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[PushNotificationService.syncOnAuthenticated] $e');
      }
    }
  }

  Future<void> _cacheToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastFcmTokenPrefKey, token);
    } catch (_) {}
  }

  Future<String?> _getCachedToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kLastFcmTokenPrefKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> _registerTokenIfAllowed(String token) async {
    final enabled = await isPushEnabled();
    if (!enabled) return;
    await _registerTokenOnServer(token);
  }

  Future<void> _registerTokenOnServer(String token) async {
    try {
      await _apiClient.post(
        ApiConstants.deviceToken,
        data: {'token': token},
        options: Options(receiveTimeout: const Duration(seconds: 8)),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[PushNotificationService._registerTokenOnServer] $e');
      }
    }
  }

  Future<void> _unregisterTokenOnServer(String token) async {
    try {
      await _apiClient.delete(
        ApiConstants.deviceToken,
        data: {'token': token},
        options: Options(receiveTimeout: const Duration(seconds: 4)),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[PushNotificationService._unregisterTokenOnServer] $e');
      }
    }
  }

  /// Toggle push notifications from Settings. Persists locally, syncs backend
  /// preference, and registers/unregisters the current device token.
  Future<bool> setPushEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPushEnabledPrefKey, enabled);

    try {
      await _apiClient.put(
        ApiConstants.notificationPreferences,
        data: {'pushEnabled': enabled},
        options: Options(receiveTimeout: const Duration(seconds: 8)),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[PushNotificationService.setPushEnabled] prefs sync error: $e');
      }
    }

    if (!_firebaseAvailable) return enabled;

    if (enabled) {
      await syncOnAuthenticated();
    } else {
      final token = _currentToken ?? await _getCachedToken();
      if (token != null && token.isNotEmpty) {
        await _unregisterTokenOnServer(token);
      }
    }
    return enabled;
  }

  /// Remove this device's FCM token from the user's account before clearing auth on logout.
  Future<void> unregisterOnLogout() async {
    if (!_firebaseAvailable) return;
    final token = _currentToken ?? await _getCachedToken();
    if (token != null && token.isNotEmpty) {
      await _unregisterTokenOnServer(token);
    }
  }

  Future<void> dispose() async {
    await _onMessageSub?.cancel();
    await _onMessageOpenedSub?.cancel();
    await _onTokenRefreshSub?.cancel();
  }
}
