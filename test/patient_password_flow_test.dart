import 'dart:convert';

import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:dr_hakeem/core/services/patient_session.dart';
import 'package:dr_hakeem/core/theming/app_theme.dart';
import 'package:dr_hakeem/features/patient_account/biometric_page.dart';
import 'package:dr_hakeem/features/patient_account/password_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<void> pumpPage(WidgetTester tester, PatientApi api, Widget page) async {
  final session = PatientSession(api);
  addTearDown(session.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: session,
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.light,
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('password_submit'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final field = find.byKey(ValueKey(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
}

void main() {
  const biometricChannel = MethodChannel('plugins.flutter.io/local_auth');
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(biometricChannel, (_) async => <String>[]);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(biometricChannel, null);
  });

  test(
    'saved biometric sessions load no patient data until device confirmation',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'thera_token': 'saved-token',
        'thera_biometric': 'true',
      });
      bool confirmed = false;
      int calls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(biometricChannel, (_) async => confirmed);
      final api = PatientApi(
        client: MockClient((request) async {
          calls++;
          expect(request.headers['Authorization'], 'Bearer saved-token');
          return http.Response(
            jsonEncode({
              'data': {
                'patient': {'name': 'patient'},
              },
            }),
            200,
          );
        }),
      );
      final session = PatientSession(api);
      addTearDown(session.close);
      await session.restore();
      expect(session.state.locked, isTrue);
      expect(session.state.data, isNull);
      expect(calls, 0);
      expect(await session.unlockSavedSession(), isFalse);
      expect(session.state.locked, isTrue);
      expect(calls, 0);
      confirmed = true;
      expect(await session.unlockSavedSession(), isTrue);
      expect(session.state.locked, isFalse);
      expect(session.patient['name'], 'patient');
      expect(calls, 1);
    },
  );

  test(
    'password fallback removes access to the saved token in memory',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'thera_token': 'saved-token',
        'thera_biometric': 'true',
      });
      final session = PatientSession(PatientApi());
      addTearDown(session.close);
      await session.restore();
      session.usePassword();
      expect(session.api.token, isNull);
      expect(session.state.data, isNull);
      expect(session.state.locked, isFalse);
    },
  );

  testWidgets(
    'recovery requests a code and resets only with matching valid passwords',
    (tester) async {
      final requests = <http.Request>[];
      final api = PatientApi(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'data': {'development_code': '123456'},
            }),
            200,
          );
        }),
      );
      await pumpPage(
        tester,
        api,
        const PatientPasswordPage(email: 'patient@example.test'),
      );
      await submit(tester);
      expect(requests.single.url.path, endsWith('auth/forgot-password'));
      expect(jsonDecode(requests.single.body)['email'], 'patient@example.test');
      expect(find.text('كلمة مرور جديدة'), findsOneWidget);

      await enter(tester, 'recovery_code', '123456');
      await enter(tester, 'new_password', 'secure-password');
      await enter(tester, 'confirm_new_password', 'different-password');
      await submit(tester);
      expect(requests, hasLength(1));
      expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
      await enter(tester, 'confirm_new_password', 'secure-password');
      await submit(tester);
      expect(requests, hasLength(2));
      expect(requests.last.method, 'POST');
      expect(requests.last.url.path, endsWith('auth/reset-password'));
      expect(jsonDecode(requests.last.body), {
        'email': 'patient@example.test',
        'code': '123456',
        'password': 'secure-password',
        'password_confirmation': 'secure-password',
      });
      expect(find.text('تم تغيير كلمة المرور'), findsOneWidget);
    },
  );

  testWidgets('failed recovery delivery stays on the request screen', (
    tester,
  ) async {
    final api = PatientApi(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'لم يتم تفعيل قناة استعادة الحساب للإنتاج.'}),
          503,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    await pumpPage(
      tester,
      api,
      const PatientPasswordPage(email: 'patient@example.test'),
    );
    await submit(tester);
    expect(
      find.text('لم يتم تفعيل قناة استعادة الحساب للإنتاج.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('recovery_code')), findsNothing);
    expect(find.text('تم تغيير كلمة المرور'), findsNothing);
  });

  testWidgets(
    'password change preserves the form when the current password is rejected',
    (tester) async {
      Map<String, dynamic>? payload;
      final api = PatientApi(
        client: MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, endsWith('auth/password'));
          payload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({'message': 'كلمة المرور الحالية غير صحيحة'}),
            422,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      await pumpPage(
        tester,
        api,
        const PatientPasswordPage(flow: PasswordFlow.change),
      );
      await enter(tester, 'current_password', 'wrong-password');
      await enter(tester, 'new_password', 'new-password-123');
      await enter(tester, 'confirm_new_password', 'new-password-123');
      await submit(tester);
      expect(payload?['current_password'], 'wrong-password');
      expect(find.text('تم تغيير كلمة المرور'), findsNothing);
      expect(find.text('كلمة المرور الحالية غير صحيحة'), findsOneWidget);
      final input = tester.widget<TextFormField>(
        find.byKey(const ValueKey('new_password')),
      );
      expect(input.controller?.text, 'new-password-123');
    },
  );

  testWidgets('unavailable biometrics never enable secure storage', (
    tester,
  ) async {
    final api = PatientApi();
    await pumpPage(tester, api, PatientBiometricPage(api: api));
    expect(
      find.text(
        'لا توجد بصمة جاهزة على هذا الجهاز. أضف بصمة من إعدادات الجهاز ثم حاول مجددًا.',
      ),
      findsOneWidget,
    );
    final button = find.widgetWithText(FilledButton, 'تفعيل البصمة');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(await api.storage.read(key: 'thera_biometric'), isNull);
  });

  testWidgets(
    'biometrics are saved only after device confirmation and can be disabled',
    (tester) async {
      bool confirmed = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(biometricChannel, (call) async {
            if (call.method == 'getAvailableBiometrics') return ['fingerprint'];
            if (call.method == 'authenticate') {
              expect((call.arguments as Map)['biometricOnly'], true);
              return confirmed;
            }
            return false;
          });
      final api = PatientApi();
      await pumpPage(tester, api, PatientBiometricPage(api: api));
      await tester.tap(find.widgetWithText(FilledButton, 'تفعيل البصمة'));
      await tester.pumpAndSettle();
      expect(await api.storage.read(key: 'thera_biometric'), isNull);
      confirmed = true;
      await tester.tap(find.widgetWithText(FilledButton, 'تفعيل البصمة'));
      await tester.pumpAndSettle();
      expect(await api.storage.read(key: 'thera_biometric'), 'true');
      await tester.tap(
        find.widgetWithText(FilledButton, 'إيقاف الفتح بالبصمة'),
      );
      await tester.pumpAndSettle();
      expect(await api.storage.read(key: 'thera_biometric'), 'false');
    },
  );
}
