import 'dart:convert';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    PatientLanguage.locale.value = const Locale('ar');
  });

  test('authentication stores bearer token and logout clears it', () async {
    final api = PatientApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('login')) {
          expect(jsonDecode(request.body)['device_name'], 'THERA mobile');
          return http.Response(
            jsonEncode({
              'data': {'token': 'test-token'},
            }),
            200,
          );
        }
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(jsonEncode({'data': {}}), 200);
      }),
    );
    await api.authenticate('login', {
      'email': 'patient@example.test',
      'password': 'secret',
    });
    expect(api.token, 'test-token');
    await api.request('GET', 'auth/me');
    await api.clear();
    expect(api.token, isNull);
    expect(await api.storage.read(key: 'thera_token'), isNull);
  });

  test('validation errors surface and expired tokens are removed', () async {
    final api = PatientApi(
      client: MockClient(
        (_) async =>
            http.Response(jsonEncode({'message': 'Unauthenticated.'}), 401),
      ),
    );
    api.token = 'expired';
    await expectLater(api.request('GET', 'auth/me'), throwsException);
    expect(api.token, isNull);
  });

  testWidgets(
    'expired session closes the clinical page and hides patient information',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({'thera_token': 'session'});
      const patient = {
        'public_id': 'patient-reference',
        'name': 'مريض الاختبار',
        'phone': '+970599000001',
        'phone_verified_at': '2026-11-03',
        'booking_enabled': true,
        'is_owner': true,
      };
      var expired = false;
      final api = PatientApi(
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer session');
          if (expired) {
            return http.Response(
              jsonEncode({'message': 'Unauthenticated.'}),
              401,
            );
          }
          final path = request.url.path;
          final dynamic data;
          if (path.endsWith('auth/me')) {
            data = {
              'user': {'email': 'patient@example.test'},
              'patient': patient,
            };
          } else if (path.endsWith('/patients')) {
            data = [patient];
          } else {
            data = <dynamic>[];
          }
          return http.Response(
            jsonEncode({
              'data': data,
              'meta': {'last_page': 1},
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      await tester.pumpWidget(MyApp(api: api));
      await tester.pumpAndSettle();
      expect(find.textContaining('مرحبًا'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ملفي والأسرة والسجل الصحي'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('ملفي والأسرة والسجل الصحي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مريض الاختبار'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('السجل الصحي والمستندات'));
      await tester.pumpAndSettle();
      expect(find.text('سجل مريض الاختبار'), findsOneWidget);
      expired = true;
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(api.token, isNull);
      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(find.text('سجل مريض الاختبار'), findsNothing);
      expect(find.text('مرحبًا مريض الاختبار'), findsNothing);
    },
  );

  testWidgets(
    'language switch preserves the form and updates layout direction',
    (tester) async {
      PatientLanguage.locale.value = const Locale('ar');
      await tester.pumpWidget(MyApp(api: PatientApi()));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'patient@example.test',
      );
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('patient@example.test'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('Sign in').first)),
        TextDirection.ltr,
      );
      expect(
        await const FlutterSecureStorage().read(key: 'thera_locale'),
        'en',
      );
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('تسجيل الدخول'))),
        TextDirection.rtl,
      );
    },
  );

  testWidgets(
    'account starts on login and offers registration without fake authentication',
    (tester) async {
      await tester.pumpWidget(MyApp(api: PatientApi()));
      await tester.pumpAndSettle();
      expect(find.text('تسجيل الدخول'), findsOneWidget);
      await tester.tap(find.text('إنشاء حساب جديد'));
      await tester.pumpAndSettle();
      expect(find.text('إنشاء حساب المريض'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('إنشاء الحساب'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    },
  );
}
