import 'dart:async';
import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/shared_widgets/thera_appointment_tile.dart';
import 'package:dr_hakeem/features/patient_account/bookings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'patient_account_pages_test.dart' show apiFor, appointment, failure;
import 'patient_profile_test.dart' show openAccount, tapVisible, jsonResponse;
import 'support/patient_app_fixture.dart';

Map<String, dynamic> owner() => {
  'public_id': 'owner',
  'name': 'أحمد سالم',
  'booking_enabled': true,
};
Map<String, dynamic> child() => {
  'public_id': 'child',
  'name': 'ليان سالم',
  'booking_enabled': true,
};
Map<String, dynamic> designAppointment(
  int id,
  int day,
  String facility,
  String source, {
  bool rescheduled = false,
}) => {
  ...appointment(
    id,
    'confirmed',
    DateTime(DateTime.now().year + 1, 11, day, id == 1 ? 10 : 15, 30),
  ),
  'doctor': {'name': 'د. سارة خليل'},
  'facility': {'name': facility},
  'source': source,
  if (rescheduled) 'change': {'kind': 'rescheduled'},
};

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'thera_token': 'test-token'});
    PatientLanguage.locale.value = const Locale('ar');
  });

  testWidgets(
    'appointments use the reference tiles, status and booking-source badges',
    (tester) async {
      final rows = [
        designAppointment(
          1,
          16,
          'مركز الحياة الطبي',
          'facility',
          rescheduled: true,
        ),
        designAppointment(2, 17, 'مركز الشفاء الطبي', 'doctor'),
      ];
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/patients')) {
          return jsonResponse([owner(), child()]);
        }
        if (request.url.path.endsWith('/appointments')) {
          return jsonResponse(rows);
        }
        return null;
      }, patient: owner());
      await openAccount(tester, api);
      await tapVisible(tester, 'account_appointments');
      expect(find.byType(TheraAppointmentTile), findsNWidgets(2));
      expect(find.byType(SegmentedButton<bool>), findsNothing);
      expect(find.text('عرض تفاصيل الموعد'), findsNothing);
      expect(find.text('حجزه المركز'), findsOneWidget);
      expect(find.text('حجزه الطبيب'), findsOneWidget);
      expect(find.text('تغيّر الموعد'), findsOneWidget);
      await capturePatientScreen(tester, 'appointments-redesign');
      await tapVisible(tester, 'appointment_1');
      expect(
        tester
            .widget<AppointmentPage>(find.byType(AppointmentPage))
            .initial['id'],
        1,
      );
      expect(
        tester
            .widget<AppointmentPage>(find.byType(AppointmentPage))
            .patient['public_id'],
        'owner',
      );
    },
  );

  testWidgets(
    'switching patient removes old tiles while loading and opens the child appointment',
    (tester) async {
      final delayed = Completer<http.Response>();
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/patients')) {
          return jsonResponse([owner(), child()]);
        }
        if (request.url.path.contains('/child/appointments')) {
          return delayed.future;
        }
        if (request.url.path.endsWith('/appointments')) {
          return jsonResponse([
            designAppointment(1, 16, 'مركز الحياة الطبي', 'facility'),
          ]);
        }
        return null;
      }, patient: owner());
      await openAccount(tester, api);
      await tapVisible(tester, 'account_appointments');
      await tester.tap(find.byKey(const ValueKey('appointments_patient')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ليان سالم').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('appointment_1')), findsNothing);
      delayed.complete(
        jsonResponse([
          {
            ...designAppointment(3, 16, 'مركز الشفاء الطبي', 'doctor'),
            'starts_at': DateTime(
              DateTime.now().year + 1,
              11,
              16,
              14,
              30,
            ).toIso8601String(),
          },
        ]),
      );
      await tester.pumpAndSettle();
      await capturePatientScreen(tester, 'appointments-redesign-family');
      await tapVisible(tester, 'appointment_3');
      expect(
        tester
            .widget<AppointmentPage>(find.byType(AppointmentPage))
            .patient['public_id'],
        'child',
      );
    },
  );

  testWidgets(
    'ongoing appointments stay current and failed reload can retry to an empty list',
    (tester) async {
      var fail = false, empty = false;
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/patients')) {
          return jsonResponse([owner()]);
        }
        if (request.url.path.endsWith('/appointments')) {
          if (fail) return failure();
          return jsonResponse(
            empty
                ? []
                : [
                    {
                      ...appointment(
                        4,
                        'confirmed',
                        DateTime.now().subtract(const Duration(minutes: 10)),
                      ),
                      'ends_at': DateTime.now()
                          .add(const Duration(minutes: 20))
                          .toIso8601String(),
                      'source': 'patient_app',
                    },
                    {
                      ...appointment(
                        5,
                        'cancelled',
                        DateTime.now().add(const Duration(days: 1)),
                      ),
                      'source': 'doctor',
                    },
                  ],
          );
        }
        return null;
      }, patient: owner());
      await openAccount(tester, api);
      await tapVisible(tester, 'account_appointments');
      expect(find.byKey(const ValueKey('appointment_4')), findsOneWidget);
      expect(find.byKey(const ValueKey('appointment_5')), findsNothing);
      await tapVisible(tester, 'appointments_past');
      expect(find.byKey(const ValueKey('appointment_5')), findsOneWidget);
      await capturePatientScreen(tester, 'appointments-redesign-past');
      fail = true;
      await tester.drag(find.byType(ListView).last, const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      fail = false;
      empty = true;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('ما فيه مواعيد بهالقائمة.'), findsOneWidget);
      expect(find.byKey(const ValueKey('thera_error_card')), findsNothing);
    },
  );
}
