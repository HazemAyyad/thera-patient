import 'dart:convert';
import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:dr_hakeem/core/services/patient_session.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_button.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_text_form_feild.dart';
import 'package:dr_hakeem/core/shared_widgets/container_of_doctor_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:table_calendar/table_calendar.dart';
import 'support/patient_app_fixture.dart';

http.Response jsonResponse(dynamic data, {bool paginated = false}) =>
    http.Response(
      jsonEncode({
        'data': data,
        if (paginated) 'meta': {'last_page': 1},
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    PatientLanguage.locale.value = const Locale('ar');
  });

  test('registration never reuses a locked account token', () async {
    bool registered = false;
    final api = PatientApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('auth/register')) {
          registered = true;
          expectSync(request.headers['Authorization'], isNull);
          expectSync(jsonDecode(request.body)['email'], 'new@example.test');
          return jsonResponse({'token': 'new-account-token'});
        }
        expectSync(
          request.headers['Authorization'],
          'Bearer new-account-token',
        );
        if (request.url.path.endsWith('auth/me'))
          return jsonResponse({
            'user': {'email': 'new@example.test'},
            'patient': {'public_id': 'new-account', 'name': 'New patient'},
          });
        return jsonResponse({});
      }),
    );
    api.token = 'locked-previous-account';
    final session = PatientSession(api);
    session.registration.addAll({
      'name': 'New patient',
      'email': 'new@example.test',
      'password': 'TheraPassword123',
      'password_confirmation': 'TheraPassword123',
      'phone': '+970599000001',
      'terms_accepted': true,
    });
    expect(await session.register(), true);
    expect(registered, true);
    expect(session.patient['public_id'], 'new-account');
    await session.close();
  });

  testWidgets(
    'the original three registration screens create an authenticated patient through the API',
    (tester) async {
      Map<String, dynamic>? submitted, profile;
      final patient = {
        'public_id': 'new-patient',
        'name': 'مريض جديد',
        'phone': '+970599123456',
        'phone_verified_at': null,
        'booking_enabled': false,
      };
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/register')) {
            submitted = jsonDecode(request.body) as Map<String, dynamic>;
            return jsonResponse({'token': 'registered-token'});
          }
          expectSync(
            request.headers['Authorization'],
            'Bearer registered-token',
          );
          if (request.url.path.endsWith('patient/profile')) {
            profile = jsonDecode(request.body) as Map<String, dynamic>;
            return jsonResponse({});
          }
          if (request.url.path.endsWith('auth/me'))
            return jsonResponse({
              'user': {'email': 'new@example.test'},
              'patient': patient,
            });
          return jsonResponse([], paginated: true);
        }),
      );
      await pumpPatientApp(tester, api);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('register_link')));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      for (final entry in <(int, String)>[
        (0, 'مريض جديد'),
        (1, 'new@example.test'),
        (2, 'TheraPassword123'),
        (3, 'TheraPassword123'),
      ]) {
        await tester.enterText(fields.at(entry.$1), entry.$2);
      }
      await tester.ensureVisible(find.text('التالي'));
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      final phone = find.byWidgetPredicate(
        (widget) =>
            widget is CustomTextFormFeild &&
            widget.upperText == 'رقم هاتف محمول',
      );
      await tester.scrollUntilVisible(
        phone,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.descendant(of: phone, matching: find.byType(TextFormField)),
        '+970599123456',
      );
      await tester.scrollUntilVisible(
        find.text('التالي'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(CheckboxListTile),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester.widget<CustomButton>(find.byType(CustomButton)).onPressed,
        isNull,
      );
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(CustomButton),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(CustomButton));
      await tester.pumpAndSettle();
      expect(submitted?['email'], 'new@example.test');
      expect(submitted?['terms_accepted'], true);
      expect(submitted?['phone'], '+970599123456');
      expect(profile?['personal_information'], isA<Map>());
      expect(find.textContaining('مرحبًا مريض جديد'), findsOneWidget);
      expect(api.token, 'registered-token');
    },
  );

  testWidgets(
    'the original doctor card and calendar book for the displayed patient',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'thera_token': 'patient-session',
      });
      final patient = {
        'public_id': 'beneficiary',
        'name': 'مريض الاختبار',
        'phone': '+970599000001',
        'phone_verified_at': '2026-11-03',
        'booking_enabled': true,
      };
      final doctor = {
        'id': 7,
        'name': 'د. طبيب الاختبار',
        'professional_title': 'طب عام',
        'years_experience': 12,
        'patient_rating': null,
        'published_reviews_count': 0,
      };
      final facility = {'id': 5, 'name': 'عيادة الاختبار', 'city': 'نابلس'};
      final service = {
        'id': 9,
        'doctor': doctor,
        'facility': facility,
        'name': 'كشف طبي',
        'price_minor': 10000,
        'currency': 'ILS',
        'duration_minutes': 30,
        'payment_policy': {
          'type': 'none',
          'remaining_timing': 'before_visit',
          'allow_early_payment': true,
        },
      };
      Map<String, dynamic>? submitted;
      final api = PatientApi(
        client: MockClient((request) async {
          expectSync(
            request.headers['Authorization'],
            'Bearer patient-session',
          );
          final path = request.url.path;
          if (path.endsWith('auth/me'))
            return jsonResponse({
              'user': {'email': 'patient@example.test'},
              'patient': patient,
            });
          if (path.endsWith('/doctors'))
            return jsonResponse([service], paginated: true);
          if (path.endsWith('/doctor-filters'))
            return jsonResponse({
              'cities': ['نابلس'],
              'specialties': [],
            });
          if (path.endsWith('/availability'))
            return jsonResponse({
              'slots': ['09:00'],
            });
          if (request.method == 'POST' && path.endsWith('/appointments')) {
            expectSync(path, endsWith('/patients/beneficiary/appointments'));
            submitted = jsonDecode(request.body) as Map<String, dynamic>;
            return jsonResponse({
              'id': 11,
              'doctor_service_id': 9,
              'doctor': doctor,
              'facility': facility,
              'service_name': 'كشف طبي',
              'starts_at': DateTime.now()
                  .add(const Duration(days: 1))
                  .toUtc()
                  .toIso8601String(),
              'status': 'confirmed',
              'payment_status': 'unpaid',
              'queue_state': 'not_arrived',
              'price_minor': 10000,
              'currency': 'ILS',
              'required_minor': 0,
              'paid_minor': 0,
              'remaining_minor': 10000,
              'is_test': true,
              'can_edit': true,
              'revision': 1,
            });
          }
          return jsonResponse([], paginated: true);
        }),
      );
      await pumpPatientApp(tester, api);
      await tester.pumpAndSettle();
      final doctors = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/Group 34947 (1).png',
      );
      await tester.tap(doctors);
      await tester.pumpAndSettle();
      await tester.tap(find.text('د. طبيب الاختبار'));
      await tester.pumpAndSettle();
      expect(find.byType(ContainerOfDoctorDetails), findsOneWidget);
      await capturePatientScreen(tester, 'doctor');
      await tester.scrollUntilVisible(
        find.text('حجز موعد'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('حجز موعد'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final calendar = tester.widget<TableCalendar<dynamic>>(
        find.byType(TableCalendar<dynamic>),
      );
      final day = DateTime.now().add(const Duration(days: 1));
      calendar.onDaySelected!(day, day);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text('09:00'),
        findsOneWidget,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((widget) => widget.data)
            .join(' | '),
      );
      await tester.tap(find.text('حجز'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('مريض الاختبار'), findsOneWidget);
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(submitted?['doctor_service_id'], 9);
      expect(submitted?['time'], '09:00');
      expect(submitted?['request_key'], isNotEmpty);
      expect(find.text('تفاصيل الموعد'), findsOneWidget);
    },
  );
}
