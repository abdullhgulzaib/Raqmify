import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raqmify/core/constants/api_constants.dart';
import 'package:raqmify/core/network/api_client.dart';
import 'package:raqmify/core/network/result.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/providers/auth_provider.dart';
import 'package:raqmify/screens/auth/forgot_password_screen.dart';
import 'package:raqmify/screens/auth/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  ApiClient buildMockApi({
    int forgotStatus = 200,
    int resetStatus = 200,
    int changeStatus = 200,
    void Function(String path, Map<String, dynamic> body)? onCall,
  }) {
    final dio = Dio(BaseOptions(baseUrl: 'https://test.local'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final body = options.data is Map
              ? Map<String, dynamic>.from(options.data as Map)
              : <String, dynamic>{};
          onCall?.call(options.path, body);

          int code = 200;
          Map<String, dynamic> payload = {'message': 'OK'};
          if (options.path.contains(ApiConstants.forgotPassword)) {
            code = forgotStatus;
            payload = code == 200
                ? {'message': 'Code sent'}
                : {'error': 'No account found with this email address.'};
          } else if (options.path.contains(ApiConstants.resetPassword)) {
            code = resetStatus;
            payload = code == 200
                ? {'message': 'Password reset successful'}
                : {'error': 'Incorrect verification code.'};
          } else if (options.path.contains(ApiConstants.changePassword)) {
            code = changeStatus;
            payload = code == 200
                ? {'message': 'Password updated successfully.'}
                : {'error': 'Current password is incorrect.'};
          }

          if (code >= 400) {
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                response: Response(
                  requestOptions: options,
                  statusCode: code,
                  data: payload,
                ),
              ),
            );
          }
          return handler.resolve(
            Response(
              requestOptions: options,
              statusCode: code,
              data: payload,
            ),
          );
        },
      ),
    );
    return ApiClient(dio: dio);
  }

  group('Forgot Password & Change Password Flows', () {
    testWidgets('LoginScreen opens ForgotPasswordScreen and completes 2-step OTP reset', (tester) async {
      final calls = <String>[];
      final auth = AuthProvider(
        apiClient: buildMockApi(
          onCall: (path, _) => calls.add(path),
        ),
        autoInit: false,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const LoginScreen(),
          ),
        ),
      );

      final forgotBtn = find.byKey(const Key('forgot_password_button'));
      await tester.ensureVisible(forgotBtn);
      await tester.tap(forgotBtn);
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(find.text('Send Verification Code'), findsOneWidget);

      // Step 1: enter email and request OTP
      await tester.enterText(
        find.byKey(const Key('forgot_email_field')),
        'friend@hostel.edu.pk',
      );
      final sendBtn = find.byKey(const Key('send_otp_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(calls.any((p) => p.contains(ApiConstants.forgotPassword)), isTrue);
      expect(find.text('Reset Password'), findsOneWidget);

      // Step 2: validate mismatch first
      await tester.enterText(find.byKey(const Key('forgot_otp_field')), '654321');
      await tester.enterText(
        find.byKey(const Key('forgot_new_password_field')),
        'newSecret123',
      );
      await tester.enterText(
        find.byKey(const Key('forgot_confirm_password_field')),
        'different123',
      );
      final resetBtn = find.byKey(const Key('reset_submit_button'));
      await tester.ensureVisible(resetBtn);
      await tester.pump();
      await tester.tap(resetBtn);
      await tester.pump();
      expect(find.text('Passwords do not match.'), findsOneWidget);

      // Fix confirmation and submit
      await tester.enterText(
        find.byKey(const Key('forgot_confirm_password_field')),
        'newSecret123',
      );
      await tester.ensureVisible(resetBtn);
      await tester.pump();
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();

      expect(calls.any((p) => p.contains(ApiConstants.resetPassword)), isTrue);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    test('AuthProvider.changePassword returns Failure on 401 without session logout', () async {
      bool sessionExpiredCalled = false;
      final api = buildMockApi(changeStatus: 401);
      final auth = AuthProvider(apiClient: api, autoInit: false);
      api.onSessionExpired = () => sessionExpiredCalled = true;

      final failRes = await auth.changePassword(
        currentPassword: 'wrong',
        newPassword: 'newPassword123',
      );
      expect(failRes, isA<Failure<String>>());
      expect(sessionExpiredCalled, isFalse);

      final okAuth = AuthProvider(
        apiClient: buildMockApi(changeStatus: 200),
        autoInit: false,
      );
      final okRes = await okAuth.changePassword(
        currentPassword: 'correctOldPassword',
        newPassword: 'newPassword123',
      );
      expect(okRes, isA<Success<String>>());
    });
  });
}
