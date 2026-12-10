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

http.Response response(dynamic data) => http.Response(
  jsonEncode({
    'data': data,
    'meta': {'last_page': 1},
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> patientData() => {
  'public_id': 'health-owner',
  'name': 'أحمد سالم',
  'phone_verified_at': '2026-11-24',
  'personal_information': {
    'town': 'نابلس',
    'alternative_phone': '+970599123456',
  },
  'health_information': {
    'blood_group': '',
    'allergies': '',
    'medications': '',
    'family_history': '',
    'emergency_contact': '',
  },
};

Future<void> openHealth(WidgetTester tester, PatientApi api) async {
  await pumpPatientApp(tester, api);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('navigation_2')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('account_health')));
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String value) async {
  final field = find.byKey(ValueKey(key));
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, value);
}

Future<void> save(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('health_save'));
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
  tearDown(TheraFeedback.dismiss);

  testWidgets(
    'health save changes only health data and uses the shared success card after returning to account',
    (tester) async {
      var patient = patientData();
      Map<String, dynamic>? payload;
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/me')) {
            return response({'patient': patient, 'user': {}});
          }
          if (request.method == 'PUT') {
            expect(request.url.path, endsWith('/patient/profile'));
            payload = jsonDecode(request.body) as Map<String, dynamic>;
            patient = {...patient, ...payload!};
            return response({'patient': patient});
          }
          return response([]);
        }),
      );
      await openHealth(tester, api);
      await capturePatientScreen(tester, 'health-information');
      await tester.tap(find.byKey(const ValueKey('health_blood_group')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('B−').last);
      await tester.pumpAndSettle();
      await enter(tester, 'health_allergies', 'حساسية مسجلة للتجربة');
      await enter(tester, 'health_medications', 'أدوية شخصية مسجلة');
      await enter(tester, 'health_family_history', 'تاريخ عائلي مسجل');
      await enter(tester, 'health_emergency_contact', '+970599000001');
      await save(tester);
      expect(payload!.keys, ['health_information']);
      expect(payload?['health_information'], {
        'blood_group': 'B-',
        'allergies': 'حساسية مسجلة للتجربة',
        'medications': 'أدوية شخصية مسجلة',
        'family_history': 'تاريخ عائلي مسجل',
        'emergency_contact': '+970599000001',
      });
      expect(patient['personal_information'], {
        'town': 'نابلس',
        'alternative_phone': '+970599123456',
      });
      expect(find.byKey(const ValueKey('health_save')), findsNothing);
      expect(find.byType(TheraSuccessCard), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('تم حفظ البيانات'), findsOneWidget);
      await capturePatientScreen(tester, 'health-save-success');
      await tester.tap(find.byKey(const ValueKey('dismiss_success')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account_health')));
      await tester.pumpAndSettle();
      expect(find.text('B−'), findsOneWidget);
      expect(find.text('حساسية مسجلة للتجربة'), findsOneWidget);
    },
  );

  testWidgets('too long health information never reaches the server', (
    tester,
  ) async {
    var writes = 0;
    final api = PatientApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('auth/me')) {
          return response({'patient': patientData(), 'user': {}});
        }
        if (request.method == 'PUT') writes++;
        return response([]);
      }),
    );
    await openHealth(tester, api);
    await enter(tester, 'health_allergies', 'ا' * 2001);
    await save(tester);
    expect(writes, 0);
    expect(find.text('هذا الحقل يجب ألا يتجاوز 2000 حرف'), findsOneWidget);
    expect(find.byType(TheraSuccessCard), findsNothing);
  });

  testWidgets(
    'server failure keeps health edits and never displays a success card',
    (tester) async {
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/me')) {
            return response({'patient': patientData(), 'user': {}});
          }
          if (request.method == 'PUT') {
            return http.Response(
              jsonEncode({'message': 'تعذر حفظ المعلومات'}),
              503,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return response([]);
        }),
      );
      await openHealth(tester, api);
      await enter(tester, 'health_allergies', 'قيمة جديدة');
      await save(tester);
      expect(find.text('قيمة جديدة'), findsOneWidget);
      expect(find.text('تعذر حفظ المعلومات'), findsOneWidget);
      expect(find.byType(TheraSuccessCard), findsNothing);
    },
  );
}
