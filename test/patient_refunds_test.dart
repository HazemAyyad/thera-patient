import 'dart:convert';
import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/shared_widgets/thera_success.dart';
import 'package:dr_hakeem/features/patient_account/refunds.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'patient_account_pages_test.dart' show apiFor, failure;
import 'patient_booking_flow_test.dart' show reservation, beneficiary, pushPage;
import 'patient_profile_test.dart' show openAccount, tapVisible;
import 'support/patient_app_fixture.dart';
import 'support/test_file_picker.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'thera_token': '1|test-session',
    });
    PatientLanguage.locale.value = const Locale('ar');
  });
  tearDown(TheraFeedback.dismiss);

  testWidgets(
    'refund request retries keep the same payload and approval never exposes evidence before completion',
    (tester) async {
      final originalPicker = FilePickerPlatform.instance;
      final picker = DocumentSavePicker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = originalPicker);
      final appointment = {
        ...reservation(),
        'status': 'cancelled',
        'is_test': false,
      };
      var status = 'none';
      var failRequest = true, failProof = true;
      final submissions = <Map<String, dynamic>>[];
      const proof = '%PDF-1.4\nTEST REFUND\n%%EOF';
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/proof')) {
          if (failProof) return failure();
          return http.Response(
            proof,
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        if (request.url.path.endsWith('/refunds')) {
          if (request.method == 'POST') {
            submissions.add(jsonDecode(request.body));
            if (failRequest) return failure();
            status = 'pending';
          }
          return http.Response(
            jsonEncode({
              'data': [
                if (status != 'none')
                  {
                    'id': 7,
                    'transfer_id': 4,
                    'status': status,
                    'amount_minor': 500,
                    'currency': 'ILS',
                    'reason': 'تعذر الحضور',
                    if (status == 'rejected')
                      'review_reason': 'يلزم تأكيد الحساب',
                    if (status == 'completed') ...{
                      'reference': 'REFUND-001',
                      'proof_path':
                          'patients/owner/appointments/11/refunds/7/proof',
                      'proof_mime': 'application/pdf',
                      'completed_at': '2026-12-04T10:00:00Z',
                    },
                  },
              ],
              'transfers': [
                {
                  'id': 4,
                  'currency': 'ILS',
                  'available_minor': status == 'completed' ? 0 : 500,
                  'can_request': status == 'none',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientRefundsPage(
          api: api,
          patient: beneficiary,
          appointment: appointment,
        ),
      );
      await tapVisible(tester, 'refund_request_4');
      expect(find.text('هذا الحقل مطلوب'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('refund_reason')),
        'تعذر الحضور',
      );
      await tapVisible(tester, 'refund_request_4');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      expect(find.byType(TheraSuccessCard), findsNothing);
      failRequest = false;
      await tapVisible(tester, 'refund_request_4');
      expect(submissions, hasLength(2));
      expect(submissions[0], submissions[1]);
      expect(submissions[0]['transfer_id'], 4);
      expect(find.text('قيد المراجعة'), findsOneWidget);
      expect(find.byKey(const ValueKey('refund_proof_7')), findsNothing);
      TheraFeedback.dismiss();
      await tester.pumpAndSettle();
      status = 'approved';
      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();
      expect(find.text('معتمد بانتظار التحويل'), findsOneWidget);
      expect(find.byKey(const ValueKey('refund_proof_7')), findsNothing);
      await capturePatientScreen(tester, 'patient-refund-approved');
      status = 'completed';
      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();
      expect(find.text('تم الاسترداد'), findsOneWidget);
      await tapVisible(tester, 'refund_proof_7');
      expect(picker.saveCalls, 0);
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      failProof = false;
      await tapVisible(tester, 'refund_proof_7');
      expect(picker.saveCalls, 1);
      expect(picker.savedName, 'THERA-refund-7.pdf');
      expect(picker.savedBytes, utf8.encode(proof));
      await capturePatientScreen(tester, 'patient-refund-completed');
    },
  );

  testWidgets(
    'refund history and evidence are removed when access is revoked',
    (tester) async {
      var revoked = false;
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/refunds')) {
          if (revoked) {
            return http.Response(
              jsonEncode({'message': 'لم يعد الوصول متاحًا'}),
              404,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 8,
                  'transfer_id': 4,
                  'status': 'completed',
                  'amount_minor': 500,
                  'currency': 'ILS',
                  'reason': 'سبب خاص بالمريض',
                  'proof_path': 'proof',
                  'proof_mime': 'application/pdf',
                },
              ],
              'transfers': [],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await pushPage(
        tester,
        PatientRefundsPage(
          api: api,
          patient: beneficiary,
          appointment: {
            ...reservation(),
            'status': 'cancelled',
            'is_test': false,
          },
        ),
      );
      expect(find.text('سبب خاص بالمريض'), findsOneWidget);
      revoked = true;
      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();
      expect(find.text('سبب خاص بالمريض'), findsNothing);
      expect(find.byKey(const ValueKey('refund_proof_8')), findsNothing);
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
    },
  );
  testWidgets(
    'rejected refunds show their reason in English and validation failures allow a corrected request',
    (tester) async {
      var pending = false;
      final submissions = <Map<String, dynamic>>[];
      final api = apiFor((request) async {
        if (request.url.path.endsWith('/refunds')) {
          if (request.method == 'POST') {
            submissions.add(jsonDecode(request.body));
            if (submissions.length == 1) {
              return http.Response(
                jsonEncode({'message': 'Provide a different reason'}),
                422,
                headers: {'content-type': 'application/json'},
              );
            }
            pending = true;
          }
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 9,
                  'transfer_id': 4,
                  'status': pending ? 'pending' : 'rejected',
                  'amount_minor': 500,
                  'currency': 'ILS',
                  'reason': 'تعذر الحضور',
                  if (!pending) 'review_reason': 'يلزم تأكيد المستفيد',
                },
              ],
              'transfers': [
                {
                  'id': 4,
                  'currency': 'ILS',
                  'available_minor': 500,
                  'can_request': !pending,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return null;
      }, patient: beneficiary);
      await openAccount(tester, api);
      await PatientLanguage.select('en');
      await tester.pumpAndSettle();
      await pushPage(
        tester,
        PatientRefundsPage(
          api: api,
          patient: beneficiary,
          appointment: {
            ...reservation(),
            'status': 'cancelled',
            'is_test': false,
          },
        ),
      );
      expect(find.text('Track refund'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('المبلغ'), findsNothing);
      expect(find.text('يلزم تأكيد المستفيد'), findsOneWidget);
      await capturePatientScreen(tester, 'patient-refund-rejected-english');
      await tester.enterText(
        find.byKey(const ValueKey('refund_reason')),
        'سبب أول',
      );
      await tapVisible(tester, 'refund_request_4');
      expect(find.byKey(const ValueKey('thera_error_card')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('refund_reason')),
        'تأكيد بيانات المستفيد',
      );
      await tapVisible(tester, 'refund_request_4');
      expect(submissions[1]['reason'], 'تأكيد بيانات المستفيد');
      expect(
        submissions[0]['request_key'],
        isNot(submissions[1]['request_key']),
      );
      expect(find.text('Under review'), findsOneWidget);
    },
  );
}
