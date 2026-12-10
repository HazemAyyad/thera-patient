import 'dart:convert';

import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/patient_app_fixture.dart';

http.Response jsonResponse(dynamic data) => http.Response(
  jsonEncode({
    'data': data,
    'meta': {'last_page': 1},
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> demoPatient({bool verified = true}) => {
  'public_id': 'profile-owner',
  'name': 'أحمد سالم',
  'phone': '+970599000999',
  'phone_verified_at': verified ? '2026-11-24T10:00:00Z' : null,
  'booking_enabled': verified,
  'is_owner': true,
};

Future<void> openAccount(WidgetTester tester, PatientApi api) async {
  await pumpPatientApp(tester, api);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('navigation_2')));
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'thera_token': 'profile-token'});
    PatientLanguage.locale.value = const Locale('ar');
  });

  testWidgets(
    'account opens record access separately and favorites only requests favorite doctors',
    (tester) async {
      final requests = <Uri>[];
      final api = PatientApi(
        client: MockClient((request) async {
          requests.add(request.url);
          if (request.url.path.endsWith('auth/me')) {
            return jsonResponse({
              'patient': demoPatient(),
              'user': {'email': 'patient.demo@thera.test'},
            });
          }
          if (request.url.path.endsWith('doctor-filters')) {
            return jsonResponse({'cities': [], 'specialties': []});
          }
          return jsonResponse([]);
        }),
      );
      await openAccount(tester, api);
      expect(find.text('أحمد سالم'), findsOneWidget);
      expect(find.text('الهاتف موثّق'), findsOneWidget);
      await capturePatientScreen(tester, 'account-redesign');
      await tapVisible(tester, 'account_consents');
      expect(find.text('مشاركة السجل مع طبيب'), findsOneWidget);
      expect(
        requests.any((uri) => uri.path.endsWith('/profile-owner/consents')),
        isTrue,
      );
      expect(requests.any((uri) => uri.path.endsWith('/records')), isFalse);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      final logout = find.byKey(const ValueKey('account_logout'));
      await tester.ensureVisible(logout);
      await capturePatientScreen(tester, 'account-redesign-bottom');
      await tapVisible(tester, 'account_favorites');
      final favorites = requests
          .where((uri) => uri.path.endsWith('/doctors'))
          .single;
      expect(favorites.queryParameters['favorite_only'], '1');
    },
  );

  testWidgets(
    'unverified badge lets the patient verify then returns to account',
    (tester) async {
      var verified = false;
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/me')) {
            return jsonResponse({
              'patient': demoPatient(verified: verified),
              'user': {},
            });
          }
          if (request.url.path.endsWith('auth/phone/code')) {
            return jsonResponse({'development_code': '123456'});
          }
          if (request.url.path.endsWith('auth/phone/verify')) {
            expect(jsonDecode(request.body)['code'], '123456');
            verified = true;
            return jsonResponse({});
          }
          return jsonResponse([]);
        }),
      );
      await openAccount(tester, api);
      await capturePatientScreen(tester, 'account-unverified');
      await tapVisible(tester, 'account_phone_verification');
      final send = find.text('إرسال رمز التحقق');
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();
      final code = find.byKey(const ValueKey('verification_code'));
      await tester.ensureVisible(code);
      await tester.enterText(code, '123456');
      final confirm = find.text('تأكيد الرقم');
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('الهاتف موثّق'), findsOneWidget);
      expect(find.text('كمّل بيانات ملفك'), findsNothing);
    },
  );

  testWidgets('account signs out only after confirmation', (tester) async {
    var loggedOut = false;
    final api = PatientApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('auth/me')) {
          return jsonResponse({'patient': demoPatient(), 'user': {}});
        }
        if (request.url.path.endsWith('auth/logout')) loggedOut = true;
        return jsonResponse([]);
      }),
    );
    await openAccount(tester, api);
    await tapVisible(tester, 'account_logout');
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(loggedOut, isFalse);
    expect(api.token, 'profile-token');
    await tapVisible(tester, 'account_logout');
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(loggedOut, isTrue);
    expect(api.token, isNull);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
  });
}
