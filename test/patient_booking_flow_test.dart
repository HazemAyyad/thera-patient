import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'support/test_file_picker.dart';
import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/shared_widgets/thera_account_page.dart';
import 'package:dr_hakeem/core/shared_widgets/thera_success.dart';
import 'package:dr_hakeem/features/patient_account/booking_flow.dart';
import 'package:dr_hakeem/features/patient_account/appointment_actions.dart';
import 'package:dr_hakeem/features/patient_account/bookings.dart';
import 'package:dr_hakeem/features/patient_account/qr_scan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'patient_account_pages_test.dart'
    show apiFor, appointment, failure, enter;
import 'patient_profile_test.dart' show openAccount, tapVisible, jsonResponse;
import 'support/patient_app_fixture.dart';

final beneficiary = {
  'public_id': 'owner',
  'name': 'أحمد سالم',
  'booking_enabled': true,
};
Map<String, dynamic> consultation({bool paid = false}) => {
  'id': 9,
  'name': 'استشارة طب الأسرة',
  'doctor': {
    'id': 7,
    'name': 'د. سارة خليل',
    'professional_title': 'طب الأسرة',
  },
  'facility': {'id': 5, 'name': 'مركز الحياة', 'city': 'نابلس'},
  'duration_minutes': 30,
  'price_minor': 3000,
  'currency': 'ILS',
  'payment_policy': {
    'type': paid ? 'full' : 'none',
    'remaining_timing': 'before_visit',
    'allow_early_payment': true,
  },
};
Map<String, dynamic> reservation({bool paid = false}) => {
  ...appointment(
    11,
    paid ? 'pending_payment' : 'confirmed',
    DateTime.now().add(const Duration(days: 2)),
  ),
  'doctor_service_id': 9,
  'revision': 3,
  'can_edit': true,
  'source': 'patient_app',
  'required_minor': paid ? 3000 : 0,
  'paid_minor': 0,
  'remaining_minor': 3000,
  'is_test': true,
  'payment_pending': false,
  'bank_account': {
    'available': true,
    'is_demo': true,
    'bank_name': 'بنك تجريبي',
    'account_holder': 'THERA',
    'account_number': 'TEST-THERA-0001',
  },
};

Future<void> pushPage(WidgetTester tester, Widget page) async {
  Navigator.of(
    tester.element(find.byType(Scaffold).last),
  ).push(MaterialPageRoute<void>(builder: (_) => page));
  await tester.pumpAndSettle();
}

Future<void> reviewBooking(WidgetTester tester) async {
  await tapVisible(tester, 'booking_start');
  await capturePatientScreen(tester, 'booking-center');
  await tapVisible(tester, 'booking_center_5');
  await capturePatientScreen(tester, 'booking-service');
  await tapVisible(tester, 'booking_service_9');
  await tapVisible(tester, 'booking_time_09:00');
  await capturePatientScreen(tester, 'booking-datetime');
  await tapVisible(tester, 'booking_review');
  await capturePatientScreen(tester, 'booking-review');
}

void main() {
  late FilePickerPlatform originalPicker;
  setUp(() {
    originalPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = ProofPicker();
    FlutterSecureStorage.setMockInitialValues({'thera_token': 'test-token'});
    PatientLanguage.locale.value = const Locale('ar');
  });
  tearDown(TheraFeedback.dismiss);
  tearDown(() => FilePickerPlatform.instance = originalPicker);

  testWidgets(
    'reference doctor photo and heart toggle only after the favorite request succeeds',
    (tester) async {
      var fail = true;
      final doctor = {
        ...consultation()['doctor'] as Map,
        'is_demo': true,
        'patient_rating': 4.8,
        'published_reviews_count': 24,
      };
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/patients')) {
          return jsonResponse([beneficiary]);
        }
        if (request.url.path.endsWith('/doctors')) {
          return jsonResponse([
            {...consultation(), 'doctor': doctor},
          ]);
        }
        if (request.url.path.endsWith('/doctor-filters')) {
          return jsonResponse({'cities': [], 'specialties': []});
        }
        if (request.url.path.endsWith('/favorites')) {
          return jsonResponse([
            {'doctor_id': 7},
          ]);
        }
        if (request.url.path.endsWith('/favorites/7')) {
          return fail ? failure() : jsonResponse({});
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientBookingFlowPage(api: api, patient: beneficiary),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/reference-doctor.webp',
        ),
        findsOneWidget,
      );
      final heart = find.byKey(const ValueKey('doctor_favorite_7'));
      expect(
        find.descendant(of: heart, matching: find.byIcon(Icons.favorite)),
        findsOneWidget,
      );
      await capturePatientScreen(tester, 'booking-doctor-reference');
      await tapVisible(tester, 'doctor_favorite_7');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(
        find.descendant(of: heart, matching: find.byIcon(Icons.favorite)),
        findsOneWidget,
      );
      fail = false;
      await tapVisible(tester, 'doctor_favorite_7');
      expect(
        find.descendant(of: heart, matching: find.byIcon(Icons.favorite)),
        findsNothing,
      );
      await tapVisible(tester, 'doctor_favorite_7');
      expect(
        find.descendant(of: heart, matching: find.byIcon(Icons.favorite)),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'confirmed detail actions match reference and open receipt, reschedule and cancellation',
    (tester) async {
      var record = {
        ...reservation(),
        'required_minor': 500,
        'paid_minor': 3000,
        'remaining_minor': 0,
      };
      final changes = <Map<String, dynamic>>[];
      var reject = true;
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/appointments/11')) {
          if (request.method == 'PATCH') {
            changes.add(jsonDecode(request.body));
            if (reject) return failure();
            record = {
              ...record,
              'revision': 4,
              if (changes.last['action'] == 'cancel') ...{
                'status': 'cancelled',
                'paid_minor': 0,
                'remaining_minor': 3000,
                'can_edit': false,
              },
            };
          }
          return jsonResponse(record);
        }
        if (request.url.path.endsWith('/availability')) {
          return jsonResponse({
            'slots': ['09:00'],
          });
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        AppointmentPage(api: api, patient: beneficiary, initial: record),
      );
      expect(find.byType(Checkbox), findsNothing);
      expect(find.textContaining('تجربة دفع'), findsNothing);
      expect(find.byKey(const ValueKey('appointment_payment')), findsNothing);
      for (final key in [
        'appointment_reschedule',
        'appointment_cancel',
        'appointment_receipt',
      ]) {
        expect(tester.widget(find.byKey(ValueKey(key))), isA<AccountLink>());
      }
      await tester.ensureVisible(find.byKey(const ValueKey('appointment_all')));
      await capturePatientScreen(tester, 'appointment-actions-reference');
      await tapVisible(tester, 'appointment_receipt');
      expect(find.text('30.00 ILS'), findsOneWidget);
      await capturePatientScreen(tester, 'appointment-receipt');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapVisible(tester, 'appointment_reschedule');
      await tapVisible(tester, 'booking_time_09:00');
      await enter(tester, 'appointment_action_reason', 'تغيير وقت العمل');
      await capturePatientScreen(tester, 'appointment-reschedule');
      await tapVisible(tester, 'appointment_action_submit');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.text('تغيير وقت العمل'), findsOneWidget);
      expect(find.byType(TheraSuccessCard), findsNothing);
      reject = false;
      await tapVisible(tester, 'appointment_action_submit');
      expect(changes.last['revision'], 3);
      expect(changes.last['action'], 'reschedule');
      expect(changes.last['time'], '09:00');
      expect(changes.last['reason'], 'تغيير وقت العمل');
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      await tapVisible(tester, 'appointment_cancel');
      await tapVisible(tester, 'appointment_action_submit');
      expect(find.text('هذا الحقل مطلوب'), findsOneWidget);
      await enter(tester, 'appointment_action_reason', 'تعذر الحضور');
      await capturePatientScreen(tester, 'appointment-cancel');
      await tapVisible(tester, 'appointment_action_submit');
      expect(changes.last['action'], 'cancel');
      expect(changes.last['revision'], 4);
      expect(find.byKey(const ValueKey('appointment_payment')), findsNothing);
      expect(
        find.byKey(const ValueKey('appointment_reschedule')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('appointment_cancel')), findsNothing);
    },
  );

  testWidgets(
    'cancelling an approved transfer retains the receipt and shows a balance for manual review',
    (tester) async {
      var record = {
        ...reservation(),
        'is_test': false,
        'required_minor': 500,
        'paid_minor': 500,
        'remaining_minor': 2500,
        'amount_due_minor': 0,
        'bank_transfer': {
          'id': 4,
          'status': 'approved',
          'amount_minor': 500,
          'reference': 'CANCEL-APPROVED',
        },
      };
      var reject = true;
      var submissions = 0;
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/appointments/11')) {
          if (request.method == 'PATCH') {
            submissions++;
            final payload = jsonDecode(request.body);
            expect(payload['action'], 'cancel');
            expect(payload['revision'], 3);
            expect(payload['reason'], 'تعذر الحضور');
            if (reject) return failure();
            record = {
              ...record,
              'status': 'cancelled',
              'revision': 4,
              'remaining_minor': 0,
              'can_edit': false,
            };
          }
          return jsonResponse(record);
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        AppointmentPage(api: api, patient: beneficiary, initial: record),
      );
      await tapVisible(tester, 'appointment_cancel');
      await enter(tester, 'appointment_action_reason', 'تعذر الحضور');
      await tapVisible(tester, 'appointment_action_submit');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.text('تعذر الحضور'), findsOneWidget);
      reject = false;
      await tapVisible(tester, 'appointment_action_submit');
      expect(submissions, 2);
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      expect(find.text('الرصيد المحفوظ'), findsOneWidget);
      expect(find.text('المتبقي'), findsNothing);
      expect(find.byKey(const ValueKey('appointment_payment')), findsNothing);
      expect(find.byKey(const ValueKey('appointment_cancel')), findsNothing);
      expect(find.byKey(const ValueKey('appointment_check_in')), findsNothing);
      await capturePatientScreen(
        tester,
        'appointment-cancelled-retained-balance',
      );
      await tapVisible(tester, 'appointment_receipt');
      expect(find.textContaining('5.00'), findsWidgets);
    },
  );

  testWidgets(
    'future check-in shows correct day restriction without opening camera',
    (tester) async {
      final record = reservation();
      final api = apiFor(
        (_) async => jsonResponse(record),
        patient: beneficiary,
      );
      await openAccount(tester, api);
      await pushPage(
        tester,
        AppointmentPage(api: api, patient: beneficiary, initial: record),
      );
      await tapVisible(tester, 'appointment_check_in');
      expect(
        tester
            .widget<FacilityQrScanPage>(find.byType(FacilityQrScanPage))
            .canScan,
        isFalse,
      );
      await capturePatientScreen(tester, 'appointment-check-in-future');
    },
  );

  testWidgets(
    'free booking creates once at final confirmation and preserves request on lost response',
    (tester) async {
      final requests = <Map<String, dynamic>>[];
      final api = apiFor((request) async {
        final path = request.url.path;
        if (path.endsWith('/patients')) return jsonResponse([beneficiary]);
        if (path.endsWith('/doctors')) return jsonResponse([consultation()]);
        if (path.endsWith('/availability')) {
          return jsonResponse({
            'slots': ['09:00', '09:30'],
          });
        }
        if (request.method == 'POST' && path.endsWith('/appointments')) {
          expect(path, endsWith('/owner/appointments'));
          requests.add(jsonDecode(request.body));
          return requests.length == 1 ? failure() : jsonResponse(reservation());
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientBookingFlowPage(
          api: api,
          patient: beneficiary,
          initialServices: [consultation()],
        ),
      );
      await reviewBooking(tester);
      expect(requests, isEmpty);
      await tapVisible(tester, 'booking_confirm');
      expect(find.byType(TheraSuccessCard), findsNothing);
      expect(find.text('التحقق من محاولة الحجز السابقة'), findsOneWidget);
      await tapVisible(tester, 'booking_confirm');
      expect(requests, hasLength(2));
      expect(requests.first, requests.last);
      expect(requests.last['doctor_service_id'], 9);
      expect(requests.last['time'], '09:00');
      expect(requests.last['request_key'], isNotEmpty);
      expect(find.byType(TheraSuccessCard), findsOneWidget);
      await capturePatientScreen(tester, 'booking-success');
    },
  );

  testWidgets(
    'manual transfer remains pending until admin approves and rejected proof can be resubmitted',
    (tester) async {
      final service = {
        ...consultation(paid: true),
        'price_minor': 25000,
        'currency': 'JOD',
        'payment_policy': {
          'type': 'percentage',
          'deposit_percent': 20,
          'remaining_timing': 'before_visit',
          'allow_early_payment': true,
        },
      };
      var record = {
        ...reservation(paid: true),
        'price_minor': 25000,
        'currency': 'JOD',
        'required_minor': 5000,
        'remaining_minor': 25000,
        'payment_policy': service['payment_policy'],
      };
      var bookings = 0, submissions = 0;
      final api = apiFor((request) async {
        final path = request.url.path;
        if (path.endsWith('/patients')) return jsonResponse([beneficiary]);
        if (path.endsWith('/doctors')) {
          return jsonResponse([service]);
        }
        if (path.endsWith('/availability')) {
          return jsonResponse({
            'slots': ['09:00'],
          });
        }
        if (request.method == 'POST' && path.endsWith('/appointments')) {
          bookings++;
          return jsonResponse(record);
        }
        if (path.endsWith('/bank-transfers')) {
          submissions++;
          expect(request.body, contains('bank-transfer.pdf'));
          expect(request.body, contains('BANK-123'));
          record = {
            ...record,
            'payment_pending': true,
            'bank_transfer': {'id': submissions, 'status': 'pending'},
          };
          return jsonResponse(record);
        }
        if (path.endsWith('/appointments/11')) return jsonResponse(record);
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientBookingFlowPage(
          api: api,
          patient: beneficiary,
          initialServices: [service],
        ),
      );
      await reviewBooking(tester);
      await tapVisible(tester, 'booking_confirm');
      expect(
        find.byKey(const ValueKey('booking_payment_outcome')),
        findsNothing,
      );
      await tapVisible(tester, 'transfer_submit');
      expect(find.text('أرفق صورة الحوالة أو ملف PDF أولًا'), findsOneWidget);
      await tapVisible(tester, 'transfer_pick');
      await enter(tester, 'transfer_reference', 'BANK-123');
      await capturePatientScreen(tester, 'booking-bank-transfer');
      await tapVisible(tester, 'transfer_submit');
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      expect(find.text('الحوالة بانتظار مراجعة إدارة ثيرا'), findsOneWidget);
      expect(find.text('تم تأكيد موعدك'), findsNothing);
      await tapVisible(tester, 'booking_resolve');
      expect(find.text('تم تأكيد موعدك'), findsNothing);
      record = {
        ...record,
        'payment_pending': false,
        'bank_transfer': {
          'id': 1,
          'status': 'rejected',
          'review_reason': 'المرجع غير واضح',
        },
      };
      await tapVisible(tester, 'booking_resolve');
      await capturePatientScreen(tester, 'booking-transfer-rejected');
      await tapVisible(tester, 'booking_retry_payment');
      await tapVisible(tester, 'transfer_pick');
      await enter(tester, 'transfer_reference', 'BANK-123');
      await tapVisible(tester, 'transfer_submit');
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      record = {
        ...record,
        'status': 'confirmed',
        'paid_minor': 5000,
        'remaining_minor': 20000,
        'amount_due_minor': 0,
        'payment_pending': false,
        'bank_transfer': {'id': 2, 'status': 'approved'},
      };
      await tapVisible(tester, 'booking_resolve');
      expect(find.text('تم تأكيد موعدك'), findsOneWidget);
      expect(bookings, 1);
      expect(submissions, 2);
      await tapVisible(tester, 'booking_success_details');
      await tapVisible(tester, 'appointment_receipt');
      expect(find.text('إيصال الدفعة'), findsOneWidget);
      expect(find.text('5.000 JOD'), findsOneWidget);
      expect(find.text('20.000 JOD'), findsOneWidget);
      expect(
        find.text('إيصال عرض لدفعة تجريبية، وليس إيصال تحصيل مالي حقيقي.'),
        findsOneWidget,
      );
      await capturePatientScreen(tester, 'booking-transfer-receipt');
    },
  );

  testWidgets(
    'lost transfer response retries identical request key and file without claiming payment',
    (tester) async {
      final record = reservation(paid: true);
      final keys = <String>[];
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/bank-transfers')) {
          keys.add(
            RegExp(
              r'name="request_key"\r\n\r\n([^\r]+)',
            ).firstMatch(request.body)!.group(1)!,
          );
          expect(request.body, contains('bank-transfer.pdf'));
          if (keys.length == 1) throw http.ClientException('response lost');
          return jsonResponse({
            ...record,
            'payment_pending': true,
            'bank_transfer': {'status': 'pending'},
          });
        }
        if (request.url.path.endsWith('/appointments/11')) {
          return jsonResponse(record);
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientBookingFlowPage(
          api: api,
          patient: beneficiary,
          initialAppointment: record,
        ),
      );
      await tapVisible(tester, 'transfer_pick');
      await tapVisible(tester, 'transfer_submit');
      expect(find.text('إعادة التحقق من إرسال الحوالة'), findsOneWidget);
      await tapVisible(tester, 'transfer_submit');
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      expect(keys, hasLength(2));
      expect(keys.first, keys.last);
      expect(find.text('تم تأكيد موعدك'), findsNothing);
      expect(find.text('الحوالة بانتظار مراجعة إدارة ثيرا'), findsOneWidget);
    },
  );

  testWidgets(
    'unpaid confirmed appointment requires proof and never offers simulated approval',
    (tester) async {
      final record = {
        ...reservation(paid: true),
        'status': 'confirmed',
        'paid_minor': 500,
      };
      final api = apiFor(
        (request) async => request.url.path.endsWith('/appointments/11')
            ? jsonResponse(record)
            : null,
        patient: beneficiary,
      );
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientBookingFlowPage(
          api: api,
          patient: beneficiary,
          initialAppointment: record,
        ),
      );
      expect(find.text('25.00 ILS'), findsOneWidget);
      await tapVisible(tester, 'transfer_submit');
      expect(find.text('أرفق صورة الحوالة أو ملف PDF أولًا'), findsOneWidget);
      expect(find.text('تم تأكيد موعدك'), findsNothing);
      expect(
        find.byKey(const ValueKey('booking_payment_outcome')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'an unavailable time returns to selection without a second booking until confirmed',
    (tester) async {
      final bodies = <Map<String, dynamic>>[];
      final api = apiFor((request) async {
        final path = request.url.path;
        if (path.endsWith('/patients')) {
          return jsonResponse([beneficiary]);
        }
        if (path.endsWith('/doctors')) {
          return jsonResponse([consultation()]);
        }
        if (path.endsWith('/availability')) {
          return jsonResponse({
            'slots': ['09:00', '09:30'],
          });
        }
        if (request.method == 'POST' && path.endsWith('/appointments')) {
          bodies.add(jsonDecode(request.body));
          if (bodies.length == 1) {
            return http.Response(
              jsonEncode({
                'message': 'لم يعد الوقت متاحًا',
                'errors': {
                  'time': ['لم يعد الوقت متاحًا'],
                },
              }),
              422,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return jsonResponse(reservation());
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientBookingFlowPage(
          api: api,
          patient: beneficiary,
          initialServices: [consultation()],
        ),
      );
      await reviewBooking(tester);
      await tapVisible(tester, 'booking_confirm');
      expect(find.byType(TheraSuccessCard), findsNothing);
      await capturePatientScreen(tester, 'booking-unavailable');
      await tapVisible(tester, 'booking_replace_time');
      expect(bodies, hasLength(1));
      await tapVisible(tester, 'booking_time_09:30');
      await tapVisible(tester, 'booking_review');
      await tapVisible(tester, 'booking_confirm');
      expect(bodies.last['time'], '09:30');
      expect(bodies.last['request_key'], isNot(bodies.first['request_key']));
      expect(find.byType(TheraSuccessCard), findsOneWidget);
    },
  );

  testWidgets(
    'visit review submits selected rating for moderation and queue refreshes real state',
    (tester) async {
      var record = {...reservation(), 'status': 'completed'};
      Map<String, dynamic>? review;
      var statusReads = 0;
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/review')) {
          review = jsonDecode(request.body);
          return jsonResponse({'status': 'pending'});
        }
        if (request.url.path.endsWith('/appointments/11')) {
          statusReads++;
          return jsonResponse(record);
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        AppointmentPage(api: api, patient: beneficiary, initial: record),
      );
      await tapVisible(tester, 'appointment_review');
      await tapVisible(tester, 'review_rating_4');
      await enter(tester, 'appointment_action_reason', 'زيارة منظمة');
      await capturePatientScreen(tester, 'appointment-review');
      await tapVisible(tester, 'appointment_action_submit');
      expect(review, {'rating': 4, 'comment': 'زيارة منظمة'});
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      await tapVisible(tester, 'appointment_facility_review');
      expect(find.text('تقييم المركز'), findsOneWidget);
      await tapVisible(tester, 'review_rating_3');
      await enter(tester, 'appointment_action_reason', 'استقبال جيد');
      await tapVisible(tester, 'appointment_action_submit');
      expect(review, {
        'rating': 3,
        'comment': 'استقبال جيد',
        'target': 'facility',
      });
      TheraFeedback.dismiss();
      record = {
        ...record,
        'status': 'confirmed',
        'queue_state': 'ready',
        'ahead': 3,
      };
      await pushPage(
        tester,
        PatientAppointmentQueuePage(
          api: api,
          patient: beneficiary,
          appointment: record,
        ),
      );
      expect(find.text('3'), findsOneWidget);
      record = {...record, 'queue_state': 'called', 'ahead': 0};
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(find.text('تم استدعاؤك'), findsOneWidget);
      await capturePatientScreen(tester, 'appointment-queue');
      record = {...record, 'queue_state': 'in_visit', 'ahead': 0};
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(find.text('داخل الزيارة'), findsOneWidget);
      expect(find.text('عدد المنتظرين قبلك'), findsNothing);
      await capturePatientScreen(tester, 'appointment-in-visit');
      record = {
        ...record,
        'status': 'completed',
        'queue_state': 'closed',
        'ahead': null,
      };
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(find.text('مكتمل'), findsOneWidget);
      expect(find.text('مغلق'), findsNothing);
      final readsAfterCompletion = statusReads;
      await tester.pump(const Duration(seconds: 40));
      await tester.pumpAndSettle();
      expect(statusReads, readsAfterCompletion);
      await capturePatientScreen(tester, 'appointment-visit-completed');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
