import 'dart:convert';

import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:dr_hakeem/core/shared_widgets/thera_success.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/patient_app_fixture.dart';

Map<String, dynamic> patientData() => {
  'public_id': 'personal-owner',
  'name': 'أحمد سالم',
  'phone': '+970599000999',
  'phone_verified_at': '2026-11-24T10:00:00Z',
  'birth_date': '1993-04-12T00:00:00.000Z',
  'gender': 'male',
  'address': 'نابلس',
  'personal_information': {
    'governorate': 'نابلس',
    'town': 'رفيديا',
    'marital_status': 'single',
    'alternative_phone': '+970599123456',
  },
  'health_information': {'blood_group': 'A+'},
};

http.Response jsonResponse(dynamic data, {int status = 200}) => http.Response(
  jsonEncode({
    'data': data,
    'meta': {'last_page': 1},
  }),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<void> openPersonal(WidgetTester tester, PatientApi api) async {
  await pumpPatientApp(tester, api);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('navigation_2')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('account_personal')));
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String value) async {
  final field = find.byKey(ValueKey(key));
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, value);
}

Future<void> save(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('personal_save'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'thera_token': 'session'});
    PatientLanguage.locale.value = const Locale('ar');
  });

  testWidgets(
    'saving personal details preserves social information and refreshes the account',
    (tester) async {
      var patient = patientData();
      Map<String, dynamic>? saved;
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/me')) {
            return jsonResponse({
              'patient': patient,
              'user': {'email': 'patient.demo@thera.test'},
            });
          }
          if (request.url.path.endsWith('patient/profile')) {
            expect(request.method, 'PUT');
            saved = jsonDecode(request.body) as Map<String, dynamic>;
            patient = {...patient, ...saved!};
            return jsonResponse({'patient': patient});
          }
          return jsonResponse([]);
        }),
      );
      await openPersonal(tester, api);
      expect(find.text('1993-04-12'), findsOneWidget);
      await capturePatientScreen(tester, 'personal-information');
      await tester.tap(find.byKey(const ValueKey('personal_date_picker')));
      await tester.pumpAndSettle();
      final calendar = find.byType(CalendarDatePicker);
      expect(calendar, findsOneWidget);
      final formats = MaterialLocalizations.of(tester.element(calendar));
      await tester.tap(find.text(formats.formatDecimal(13)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(formats.okButtonLabel));
      await tester.pumpAndSettle();
      expect(find.text('1993-04-13'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('personal_gender')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('أنثى').last);
      await tester.pumpAndSettle();
      await enter(tester, 'personal_name', 'أحمد سالم الجديد');
      await enter(tester, 'personal_birth_date', '1994-06-15');
      await enter(tester, 'personal_address', 'نابلس - شارع الجامعة');
      await enter(tester, 'personal_alternative_phone', '');
      await save(tester);

      expect(saved?['personal_information'], {
        'governorate': 'نابلس',
        'town': 'رفيديا',
        'marital_status': 'single',
        'alternative_phone': null,
      });
      expect(saved?['birth_date'], '1994-06-15');
      expect(saved?['gender'], 'female');
      expect(saved?['address'], 'نابلس - شارع الجامعة');
      expect(saved!.containsKey('health_information'), isFalse);
      expect(find.byKey(const ValueKey('personal_save')), findsNothing);
      expect(find.text('أحمد سالم الجديد'), findsOneWidget);
      expect(find.text('تم حفظ البيانات'), findsOneWidget);
      expect(find.byType(TheraSuccessCard), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await capturePatientScreen(tester, 'personal-save-success');
    },
  );

  testWidgets(
    'invalid dates and phone numbers do not reach the profile endpoint',
    (tester) async {
      var writes = 0;
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.method == 'PUT') writes++;
          if (request.url.path.endsWith('auth/me')) {
            return jsonResponse({'patient': patientData(), 'user': {}});
          }
          return jsonResponse([]);
        }),
      );
      await openPersonal(tester, api);
      await enter(tester, 'personal_name', ' ');
      await enter(tester, 'personal_birth_date', '2025-02-30');
      await enter(tester, 'personal_alternative_phone', '0599123456');
      await save(tester);
      expect(find.text('أدخل الاسم'), findsOneWidget);
      expect(find.text('أدخل تاريخًا صالحًا بصيغة YYYY-MM-DD'), findsOneWidget);
      expect(
        find.text('أدخل رقم الهاتف مع رمز الدولة، مثل +970599123456'),
        findsOneWidget,
      );
      expect(writes, 0);
      final future = DateTime.now().add(const Duration(days: 2));
      final futureDate =
          '${future.year}-${future.month.toString().padLeft(2, '0')}-${future.day.toString().padLeft(2, '0')}';
      await enter(tester, 'personal_birth_date', futureDate);
      await save(tester);
      expect(
        find.text('تاريخ الميلاد لا يمكن أن يكون في المستقبل'),
        findsOneWidget,
      );
      expect(writes, 0);
    },
  );

  testWidgets(
    'server errors keep the edited personal details available for retry',
    (tester) async {
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/me')) {
            return jsonResponse({'patient': patientData(), 'user': {}});
          }
          if (request.method == 'PUT') {
            return http.Response(
              jsonEncode({'message': 'تعذر حفظ البيانات الآن'}),
              503,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return jsonResponse([]);
        }),
      );
      await openPersonal(tester, api);
      await enter(tester, 'personal_name', 'اسم جديد');
      await save(tester);
      expect(find.text('تعذر حفظ البيانات الآن'), findsOneWidget);
      expect(find.text('اسم جديد'), findsOneWidget);
      expect(find.byKey(const ValueKey('personal_save')), findsOneWidget);
      expect(find.text('تم حفظ البيانات'), findsNothing);
    },
  );
}
