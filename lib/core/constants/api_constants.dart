class ApiConstants {
  // Configurable API Base URL passed via --dart-define=API_BASE_URL
  static const String _defaultUrl = 'https://expense-tracker-pro-navy.vercel.app';
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultUrl,
  );

  // Auth Endpoints
  static const String warmup = '/api/warmup';
  static const String register = '/api/auth/register';
  static const String login = '/api/auth/login';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';
  static const String changePassword = '/api/auth/change-password';
  static const String me = '/api/auth/me';

  // Expense Endpoints
  static const String expenses = '/api/expenses';

  // Analytics Endpoints
  static const String analyticsSummary = '/api/analytics/summary';

  // SplitVault Endpoints
  static const String splitVaultSummary = '/api/splitvault/summary';
  static const String groups = '/api/splitvault/groups';
  static const String createGroup = '/api/splitvault/groups';
  static const String joinGroup = '/api/splitvault/groups/join';
  static const String groupExpenses = '/api/splitvault/expenses';
  static const String settlements = '/api/splitvault/settlements';
  static const String nudge = '/api/splitvault/nudge';

  // Notifications
  static const String notifications = '/api/notifications';
  static const String deviceToken = '/api/notifications/device-token';
  static const String notificationPreferences = '/api/notifications/preferences';

  // Cleanup & Retention
  static const String cleanupStatus = '/api/cleanup/status';
}
