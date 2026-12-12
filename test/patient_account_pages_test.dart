import 'dart:convert';
import 'package:dr_hakeem/features/patient_account/engagement.dart';
import 'package:file_picker/file_picker.dart';
import 'support/test_file_picker.dart';
import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:dr_hakeem/features/patient_account/records.dart';
import 'package:dr_hakeem/core/shared_widgets/thera_success.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'patient_profile_test.dart'
    show openAccount, tapVisible, demoPatient, jsonResponse;
import 'support/patient_app_fixture.dart';

http.Response failure() => http.Response(
  jsonEncode({'message': 'تعذّر الاتصال، حاول مجددًا'}),
  503,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton).last);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final target = find.byKey(ValueKey(key));
  await tester.ensureVisible(target);
  await tester.enterText(target, text);
  await tester.pump();
}

Map<String, dynamic> service(int id) => {
  'id': id,
  'name': 'استشارة طب الأسرة',
  'doctor': {'id': id, 'name': 'د. سارة خليل'},
  'facility': {'name': 'مركز الحياة'},
};
Map<String, dynamic> appointment(int id, String status, DateTime date) => {
  'id': id,
  'status': status,
  'doctor': {'name': 'د. سارة خليل'},
  'facility': {'name': 'مركز الحياة'},
  'service_name': 'استشارة طب الأسرة',
  'starts_at': date.toIso8601String(),
  'payment_status': 'paid',
  'queue_state': 'closed',
  'price_minor': 3000,
  'required_minor': 0,
  'paid_minor': 3000,
  'remaining_minor': 0,
  'currency': 'ILS',
  'is_test': false,
};
PatientApi apiFor(
  Future<http.Response?> Function(http.Request) respond, {
  Map<String, dynamic>? patient,
}) => PatientApi(
  client: MockClient((request) async {
    if (request.url.path.endsWith('auth/me')) {
      return jsonResponse({'patient': patient ?? demoPatient(), 'user': {}});
    }
    return await respond(request) ?? jsonResponse([]);
  }),
);

void main() {
  testWidgets('daily medication log updates a single personal reminder', (
    tester,
  ) async {
    String? status;
    final api = apiFor((request) async {
      if (!request.url.path.contains('/reminders')) return null;
      if (request.method == 'PUT') {
        expect(request.url.path, endsWith('/reminders/7/dose'));
        final data = jsonDecode(request.body);
        expect(data['date'], '2026-12-12');
        status = data['status'];
      }
      return jsonResponse([
        {
          'id': 7,
          'enabled': true,
          'title': 'QA',
          'time': '09:00',
          'timezone': 'Asia/Hebron',
          'today': '2026-12-12',
          'dose_status': status,
        },
      ]);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: PatientRemindersPage(api: api, patient: demoPatient()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('أخذتها'));
    await tester.pumpAndSettle();
    expect(status, 'taken');
    await tester.tap(find.text('فاتتني'));
    await tester.pumpAndSettle();
    expect(status, 'missed');
  });
  const biometrics = MethodChannel('plugins.flutter.io/local_auth');
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'thera_token': '1|test-session',
    });
    PatientLanguage.locale.value = const Locale('ar');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(biometrics, (_) async => <String>[]);
  });
  tearDown(TheraFeedback.dismiss);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(biometrics, null),
  );

  testWidgets(
    'language selection is persisted and all settings stay navigable in English',
    (tester) async {
      final api = apiFor((_) async => null);
      await openAccount(tester, api);
      await tapVisible(tester, 'account_settings');
      await tester.tap(find.byKey(const ValueKey('settings_language_ar')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(PatientLanguage.locale.value.languageCode, 'en');
      expect(await api.storage.read(key: 'thera_locale'), 'en');
      expect(find.text('Settings & security'), findsOneWidget);
      expect(find.text('Terms & privacy'), findsOneWidget);
      expect(find.text('Help'), findsOneWidget);
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      await capturePatientScreen(tester, 'account-settings-english');
      await tapVisible(tester, 'settings_sessions');
      expect(find.text('Devices & sessions'), findsOneWidget);
    },
  );

  testWidgets(
    'failed account list load offers retry without showing an empty or success state',
    (tester) async {
      var fail = true;
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/consents')) {
          return fail ? failure() : jsonResponse([]);
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_consents');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.text('لا توجد مشاركات للسجل'), findsNothing);
      expect(find.byType(TheraSuccessCard), findsNothing);
      fail = false;
      await tapText(tester, 'إعادة المحاولة');
      expect(find.byKey(const ValueKey('thera_error_card')), findsNothing);
      expect(find.text('لا توجد مشاركات للسجل'), findsOneWidget);
    },
  );

  testWidgets(
    'social save preserves alternative phone and unrelated patient fields; failure retains edits',
    (tester) async {
      var fail = true;
      Map<String, dynamic>? saved;
      final patient = {
        ...demoPatient(),
        'personal_information': {
          'governorate': 'نابلس',
          'town': '',
          'marital_status': 'أرمل',
          'alternative_phone': '+970599123456',
        },
      };
      final api = apiFor((request) async {
        if (request.method == 'PUT') {
          if (fail) return failure();
          saved = jsonDecode(request.body) as Map<String, dynamic>;
          patient.addAll(saved!);
          return jsonResponse(patient);
        }
        return null;
      }, patient: patient);
      await openAccount(tester, api);
      await tapVisible(tester, 'account_social');
      expect(find.text('أرمل'), findsOneWidget);
      await capturePatientScreen(tester, 'account-social');
      await enter(tester, 'social_town', 'بيتا');
      await tapVisible(tester, 'social_save');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.byType(TheraSuccessCard), findsNothing);
      expect(find.text('بيتا'), findsOneWidget);
      await capturePatientScreen(tester, 'account-error');
      fail = false;
      await tapVisible(tester, 'social_save');
      expect(saved!.keys, ['personal_information']);
      expect(
        saved!['personal_information']['alternative_phone'],
        '+970599123456',
      );
      expect(saved!['personal_information']['town'], 'بيتا');
      expect(find.byType(TheraSuccessCard), findsOneWidget);
    },
  );

  testWidgets(
    'family request validates required fields and submits adult request without granting access',
    (tester) async {
      Map<String, dynamic>? submitted;
      final api = apiFor((request) async {
        if (request.method == 'POST' &&
            request.url.path.endsWith('family/delegations')) {
          submitted = jsonDecode(request.body);
          return jsonResponse({'id': 7, 'status': 'pending'});
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_family');
      await capturePatientScreen(tester, 'account-family-empty');
      await tapVisible(tester, 'family_add');
      await capturePatientScreen(tester, 'account-family-request');
      await tapVisible(tester, 'family_submit');
      expect(submitted, isNull);
      await tester.tap(find.byKey(const ValueKey('family_kind')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تفويض بالغ').last);
      await tester.pumpAndSettle();
      await enter(tester, 'family_reference', 'TH-adult-demo');
      await enter(tester, 'family_relationship', 'أخ');
      await tapVisible(tester, 'family_submit');
      expect(submitted, {
        'kind': 'adult',
        'target_public_id': 'TH-adult-demo',
        'relationship': 'أخ',
      });
      expect(find.byType(TheraSuccessCard), findsOneWidget);
      expect(find.text('تم إرسال طلب التفويض'), findsOneWidget);
    },
  );

  testWidgets(
    'delegation revocation requires confirmation and refreshes status',
    (tester) async {
      var revoked = false;
      final grant = {
        'id': 9,
        'kind': 'guardian',
        'status': 'approved',
        'relationship': 'ابنة',
        'patient_name': 'ليان سالم',
        'requester_name': 'أحمد سالم',
        'can_approve': false,
      };
      final api = apiFor((request) async {
        if (request.method == 'PATCH') {
          revoked = true;
          grant['status'] = 'revoked';
          return jsonResponse({'id': 9, 'status': 'revoked'});
        }
        if (request.url.path.endsWith('family/delegations')) {
          return jsonResponse([grant]);
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_family');
      await capturePatientScreen(tester, 'account-family');
      await tapText(tester, 'عرض التفويض');
      await capturePatientScreen(tester, 'account-delegation');
      await tapVisible(tester, 'delegation_revoke');
      await tapText(tester, 'إلغاء');
      expect(revoked, isFalse);
      await tapVisible(tester, 'delegation_revoke');
      await tapText(tester, 'تأكيد');
      expect(revoked, isTrue);
      expect(find.text('مسحوب'), findsOneWidget);
      expect(find.byKey(const ValueKey('delegation_revoke')), findsNothing);
    },
  );

  testWidgets(
    'record access grants only selected doctor after scope confirmation and revokes',
    (tester) async {
      final consents = <Map<String, dynamic>>[];
      final actions = <Map>[];
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/consents')) {
          if (request.method == 'POST') {
            final action = jsonDecode(request.body) as Map;
            actions.add(action);
            consents.clear();
            consents.add({
              'id': 1,
              'doctor_id': action['doctor_id'],
              'doctor_name': 'د. سارة خليل',
              'expires_at': DateTime.now()
                  .add(const Duration(days: 30))
                  .toIso8601String(),
              'revoked_at': action['action'] == 'revoke'
                  ? DateTime.now().toIso8601String()
                  : null,
            });
          }
          return jsonResponse(consents);
        }
        if (request.url.path.endsWith('/doctors')) {
          return jsonResponse([service(4)]);
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_consents');
      await tapVisible(tester, 'consent_grant');
      await tapVisible(tester, 'consent_doctor_4');
      expect(actions, isEmpty);
      await tapText(tester, 'منح الموافقة');
      expect(actions.single, {'doctor_id': 4, 'action': 'grant'});
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      await capturePatientScreen(tester, 'account-consents');
      await tapVisible(tester, 'consent_revoke_4');
      await tapText(tester, 'سحب الموافقة');
      expect(actions.last['action'], 'revoke');
      expect(find.text('الموافقة مسحوبة'), findsOneWidget);
    },
  );

  testWidgets('failed consent keeps access state and displays unified error', (
    tester,
  ) async {
    final api = apiFor((request) async {
      if (request.method == 'POST') return failure();
      if (request.url.path.endsWith('/consents')) {
        return jsonResponse([
          {
            'id': 1,
            'doctor_id': 4,
            'doctor_name': 'د. سارة خليل',
            'expires_at': DateTime.now()
                .add(const Duration(days: 30))
                .toIso8601String(),
            'revoked_at': null,
          },
        ]);
      }
      return null;
    });
    await openAccount(tester, api);
    await tapVisible(tester, 'account_consents');
    await tapVisible(tester, 'consent_revoke_4');
    await tapText(tester, 'سحب الموافقة');
    expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
    expect(find.byType(TheraSuccessCard), findsNothing);
    expect(find.text('مشاركة مفعّلة'), findsOneWidget);
  });

  testWidgets(
    'visit links to the approved follow-up and preview without booking',
    (tester) async {
      final visit = {
        'type': 'visit',
        'id': 5,
        'visit_id': 5,
        'title': 'ملخص الزيارة',
        'version': 1,
        'date': '2026-12-11T09:00:00Z',
        'doctor_name': 'سارة',
      };
      final followup = {
        ...visit,
        'type': 'referral',
        'id': 8,
        'title': 'خطة متابعة',
        'kind': 'followup',
        'target_doctor_id': 4,
        'display_text': 'متابعة بعد النتيجة',
      };
      final calls = <String>[];
      final api = apiFor((request) async {
        calls.add(request.method);
        final path = request.url.path;
        if (path.endsWith('/records')) return jsonResponse([visit]);
        if (path.endsWith('/records/visit/5')) {
          return jsonResponse({
            ...visit,
            'related': [followup],
          });
        }
        if (path.endsWith('/records/referral/8')) return jsonResponse(followup);
        return null;
      });
      await openAccount(tester, api);
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  PatientRecordsPage(api: api, patient: demoPatient()),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      await tapText(tester, 'ملخص الزيارة');
      await tapText(tester, 'خطة متابعة');
      expect(find.text('حجز موعد متابعة'), findsOneWidget);
      await tapText(tester, 'معاينة المستند');
      expect(find.text('متابعة بعد النتيجة'), findsOneWidget);
      expect(find.text('حجز موعد متابعة'), findsNothing);
      expect(find.text('تنزيل المستند'), findsOneWidget);
      expect(calls, isNot(contains('POST')));
    },
  );

  testWidgets('records clear private cached content when access is revoked', (
    tester,
  ) async {
    var revoked = false;
    final api = apiFor((request) async {
      if (request.url.path.endsWith('/records')) {
        if (revoked) {
          return http.Response(
            jsonEncode({'message': 'لم يعد الوصول إلى هذا الملف متاحًا'}),
            404,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return jsonResponse([
          {
            'type': 'visit',
            'id': 7,
            'title': 'ملخص الزيارة',
            'doctor_name': 'د. سارة خليل',
            'date': '2026-12-03T09:00:00Z',
            'version': 1,
            'display_text': 'محتوى طبي خاص لا يبقى بعد سحب الوصول',
          },
        ]);
      }
      return null;
    });
    await openAccount(tester, api);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) =>
                PatientRecordsPage(api: api, patient: demoPatient()),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('محتوى طبي خاص لا يبقى بعد سحب الوصول'), findsOneWidget);
    revoked = true;
    final refresh = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await refresh.onRefresh();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
    expect(find.text('محتوى طبي خاص لا يبقى بعد سحب الوصول'), findsNothing);
    expect(find.text('تنزيل المستند'), findsNothing);
  });

  testWidgets(
    'approved record downloads save only successful PDF bytes for the selected patient',
    (tester) async {
      final previousPicker = FilePickerPlatform.instance;
      final picker = DocumentSavePicker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = previousPicker);
      var fail = true;
      const pdf = '%PDF-1.4\nAPPROVED TEST DOCUMENT\n%%EOF';
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/records')) {
          return jsonResponse([
            {
              'type': 'prescription',
              'id': 7,
              'title': 'وصفة طبية',
              'doctor_name': 'د. سارة خليل',
              'date': '2026-12-03T09:00:00Z',
              'version': 2,
              'display_text': 'ملاحظات: مستند اختبار معتمد',
            },
          ]);
        }
        if (request.url.path.endsWith('/pdf')) {
          expect(
            request.url.path,
            endsWith(
              '/patients/${demoPatient()['public_id']}/records/prescription/7/pdf',
            ),
          );
          if (fail) return failure();
          return http.Response(
            pdf,
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        return null;
      });
      await openAccount(tester, api);
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  PatientRecordsPage(api: api, patient: demoPatient()),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      await tapText(tester, 'تنزيل المستند');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(picker.saveCalls, 0);
      fail = false;
      await tapText(tester, 'تنزيل المستند');
      expect(picker.saveCalls, 1);
      expect(picker.savedName, 'THERA-prescription-7.pdf');
      expect(picker.savedMimeType, 'application/pdf');
      expect(picker.savedBytes, utf8.encode(pdf));
      expect(find.byKey(const ValueKey('thera_error_card')), findsNothing);
      await capturePatientScreen(tester, 'patient-approved-records');
    },
  );

  testWidgets(
    'appointments classify all pages and open the correct appointment',
    (tester) async {
      final upcoming = appointment(
        11,
        'confirmed',
        DateTime.now().add(const Duration(days: 7)),
      );
      final past = appointment(
        12,
        'completed',
        DateTime.now().subtract(const Duration(days: 7)),
      );
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/appointments/11')) {
          return jsonResponse(upcoming);
        }
        if (request.url.path.endsWith('/appointments')) {
          return http.Response(
            jsonEncode({
              'data': request.url.queryParameters['page'] == '2'
                  ? [upcoming]
                  : [past],
              'meta': {'last_page': 2},
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_appointments');
      expect(find.byKey(const ValueKey('appointment_11')), findsOneWidget);
      expect(find.byKey(const ValueKey('appointment_12')), findsNothing);
      await capturePatientScreen(tester, 'account-appointments');
      await tapVisible(tester, 'appointment_11');
      await capturePatientScreen(tester, 'account-appointment-detail');
      expect(find.text('مركز الحياة'), findsOneWidget);
      await back(tester);
      await tapText(tester, 'السابقة');
      expect(find.byKey(const ValueKey('appointment_12')), findsOneWidget);
      expect(find.byKey(const ValueKey('appointment_11')), findsNothing);
    },
  );

  testWidgets(
    'favorites remove only after success and retain the card on failure',
    (tester) async {
      var fail = true, removed = false;
      final api = apiFor((request) async {
        if (request.method == 'DELETE') {
          if (fail) return failure();
          removed = true;
          return jsonResponse({});
        }
        if (request.url.path.endsWith('/doctors')) {
          expect(request.url.queryParameters['favorite_only'], '1');
          return jsonResponse(removed ? [] : [service(4)]);
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_favorites');
      await capturePatientScreen(tester, 'account-favorites');
      await tapVisible(tester, 'favorite_remove_4');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.text('د. سارة خليل'), findsOneWidget);
      fail = false;
      await tapVisible(tester, 'favorite_remove_4');
      expect(removed, isTrue);
      expect(find.text('ما في عناصر بالمفضلة'), findsOneWidget);
    },
  );

  testWidgets(
    'settings opens every child and session revocation excludes the current device',
    (tester) async {
      var removed = false;
      final api = apiFor((request) async {
        if (request.method == 'DELETE') {
          expect(request.url.path, endsWith('/auth/sessions/2'));
          removed = true;
          return jsonResponse({});
        }
        if (request.url.path.endsWith('auth/sessions')) {
          return jsonResponse([
            {'id': 1, 'name': 'THERA mobile'},
            if (!removed)
              {
                'id': 2,
                'name': 'جهاز آخر',
                'last_used_at': '2026-11-25T10:00:00Z',
              },
          ]);
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_settings');
      await capturePatientScreen(tester, 'account-settings');
      await tapVisible(tester, 'settings_sessions');
      expect(find.text('الجلسة الحالية'), findsOneWidget);
      expect(find.byKey(const ValueKey('revoke_session_1')), findsNothing);
      await capturePatientScreen(tester, 'account-sessions');
      await tapVisible(tester, 'revoke_session_2');
      await tapText(tester, 'إنهاء الجلسة');
      expect(removed, isTrue);
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      await back(tester);
      await tapVisible(tester, 'settings_privacy');
      await capturePatientScreen(tester, 'account-privacy');
      expect(find.text('إدارة موافقاتي'), findsOneWidget);
      await back(tester);
      await tapVisible(tester, 'settings_help');
      await capturePatientScreen(tester, 'account-help');
      expect(
        find.text('تظهر بيانات التواصل مع الدعم بعد اعتماد القناة.'),
        findsOneWidget,
      );
      await back(tester);
      await tapVisible(tester, 'settings_notifications');
      await capturePatientScreen(tester, 'account-notifications');
      expect(find.text('لا توجد إشعارات بعد'), findsOneWidget);
      await back(tester);
      await tapVisible(tester, 'settings_biometric');
      expect(find.text('الفتح بالبصمة'), findsOneWidget);
      await capturePatientScreen(tester, 'account-biometrics');
    },
  );

  testWidgets(
    'change password validates, retains failed input, and reports success after the server',
    (tester) async {
      var fail = true, updates = 0;
      final api = apiFor((request) async {
        if (request.url.path.endsWith('auth/password')) {
          updates++;
          if (fail) return failure();
          expect(
            jsonDecode(request.body)['current_password'],
            'CurrentPass2026!',
          );
          return jsonResponse({});
        }
        return null;
      });
      await openAccount(tester, api);
      await tapVisible(tester, 'account_settings');
      await tapVisible(tester, 'settings_password');
      await capturePatientScreen(tester, 'account-password');
      await tapVisible(tester, 'password_submit');
      expect(updates, 0);
      await enter(tester, 'current_password', 'CurrentPass2026!');
      await enter(tester, 'new_password', 'NewPassword2026!');
      await enter(tester, 'confirm_new_password', 'NewPassword2026!');
      await tapVisible(tester, 'password_submit');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.byType(TheraSuccessCard), findsNothing);
      fail = false;
      await tapVisible(tester, 'password_submit');
      expect(updates, 2);
      expect(find.byType(TheraSuccessCard), findsOneWidget);
    },
  );
}
