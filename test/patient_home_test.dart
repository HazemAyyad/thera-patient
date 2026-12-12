import 'dart:async';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';

import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:dr_hakeem/features/home_screen/cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/patient_app_fixture.dart';
import 'support/test_file_picker.dart';

http.Response response(dynamic data, {int lastPage = 1}) => http.Response(
  jsonEncode({
    'data': data,
    'meta': {'last_page': lastPage},
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> appointment(
  int id,
  String doctor,
  DateTime date, {
  String status = 'confirmed',
}) => {
  'id': id,
  'starts_at': date.toUtc().toIso8601String(),
  'status': status,
  'doctor': {'name': doctor},
  'facility': {'name': 'عيادة الرعاية'},
};

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    PatientLanguage.locale.value = const Locale('ar');
  });

  testWidgets(
    'home opens laboratory and imaging directories and scoped records',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({'thera_token': 'session'});
      const owner = {'public_id': 'owner', 'name': 'أحمد'};
      final departmentQueries = <Map<String, String>>[];
      final kinds = <String>[];
      Map<String, dynamic>? submitted;
      Map<String, dynamic>? completed;
      Map<String, dynamic>? confirmed;
      final previousPicker = FilePickerPlatform.instance;
      final picker = DocumentSavePicker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = previousPicker);
      final trackedRequest = <String, dynamic>{
        'id': 9,
        'reference': 'LAB-9',
        'examination_name': 'تعداد الدم الكامل',
        'department': {'id': 1, 'type': 'laboratory', 'name': 'مختبر الحياة'},
        'status': 'pending',
        'revision': 1,
      };
      const selectedAppointment = {
        'starts_at': '2026-12-11T11:30:00+02:00',
        'date': '2026-12-11',
        'time': '11:30',
      };
      final api = PatientApi(
        client: MockClient((request) async {
          final path = request.url.path;
          final query = request.url.queryParameters;
          if (path.endsWith('auth/me')) {
            return response({'patient': owner, 'user': {}});
          }
          if (path.endsWith('/patients')) return response([owner]);
          if (path.endsWith('/diagnostic-departments')) {
            departmentQueries.add(query);
            final lab = query['type'] == 'laboratory';
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': lab ? 1 : 2,
                    'name': lab ? 'مختبر الحياة' : 'أشعة الحياة',
                    'phone': '092000000',
                    'address': 'شارع الجامعة',
                    'facility': {
                      'id': 12,
                      'name': 'مركز الحياة',
                      'city': 'نابلس',
                    },
                  },
                ],
                'meta': {
                  'current_page': 1,
                  'last_page': 1,
                  'cities': ['نابلس'],
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (path.endsWith('/examinations')) {
            return response([
              {
                'id': 4,
                'name': 'تعداد الدم الكامل',
                'instructions': 'تعليمات تجريبية للقسم',
                'requires_order': false,
              },
            ]);
          }
          if (path.endsWith('/diagnostic-requests') &&
              request.method == 'POST') {
            submitted = jsonDecode(request.body) as Map<String, dynamic>;
            return response(trackedRequest);
          }
          if (path.endsWith('/diagnostic-requests')) {
            return response([trackedRequest]);
          }
          if (path.endsWith('/diagnostic-requests/9/complete')) {
            completed = jsonDecode(request.body) as Map<String, dynamic>;
            trackedRequest.addAll({
              'status': 'pending',
              'revision': 3,
              'response_note': null,
            });
            return response(trackedRequest);
          }
          if (path.endsWith('/diagnostic-requests/9/confirm-appointment')) {
            confirmed = jsonDecode(request.body) as Map<String, dynamic>;
            trackedRequest['appointment'] = <String, dynamic>{
              ...(trackedRequest['appointment'] as Map<String, dynamic>),
              ...selectedAppointment,
              'confirmed_at': '2026-12-10T12:00:00Z',
              'can_confirm': false,
              'options': [],
            };
            trackedRequest['revision'] = 6;
            return response(trackedRequest);
          }
          if (path.endsWith('/owner/diagnostic-requests/9/result')) {
            return http.Response(
              '%PDF-1.4\nTest result\n%%EOF',
              200,
              headers: {'content-type': 'application/pdf'},
            );
          }
          if (path.endsWith('/diagnostic-requests/9')) {
            return response(trackedRequest);
          }
          if (path.endsWith('/owner/records')) {
            final kind = query['diagnostic_kind']!;
            kinds.add(kind);
            return response([
              {
                'id': 1,
                'type': 'order',
                'title': kind == 'lab' ? 'طلب مختبر معتمد' : 'طلب أشعة معتمد',
                'doctor_name': 'د. ليان',
                'date': '2026-11-25T12:00:00Z',
                'version': 1,
              },
            ]);
          }
          return response([]);
        }),
      );
      Future<void> tapKey(String key) async {
        final element = find.byKey(ValueKey(key));
        await tester.ensureVisible(element);
        await tester.tap(element);
        await tester.pumpAndSettle();
      }

      Future<void> back() async {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      await pumpPatientApp(tester, api);
      await tester.pumpAndSettle();
      await tapKey('home_labs');
      expect(find.text('مختبر الحياة'), findsOneWidget);
      expect(departmentQueries.last['type'], 'laboratory');
      await capturePatientScreen(tester, 'diagnostic-laboratories');
      await tapKey('diagnostics_city');
      await tester.tap(find.text('نابلس').last);
      await tester.pumpAndSettle();
      expect(departmentQueries.last['city'], 'نابلس');
      await tapKey('diagnostics_department_1');
      expect(find.text('ملف المختبر'), findsOneWidget);
      expect(find.text('شارع الجامعة'), findsOneWidget);
      await capturePatientScreen(tester, 'diagnostic-lab-profile');
      await tapKey('diagnostics_records');
      expect(find.text('طلب مختبر معتمد'), findsOneWidget);
      expect(kinds, ['lab']);
      await back();
      final exam = find.byKey(const ValueKey('diagnostic_exam_4'));
      await tester.scrollUntilVisible(exam, 150);
      await tapKey('diagnostic_exam_4');
      expect(find.text('تعليمات تجريبية للقسم'), findsOneWidget);
      await tapKey('diagnostic_start_request');
      await capturePatientScreen(tester, 'diagnostic-request-form');
      await tapKey('diagnostic_submit_request');
      expect(submitted?['department_id'], 1);
      expect(submitted?['examination_id'], 4);
      expect(submitted?['source'], 'direct');
      expect(find.text('بانتظار المراجعة'), findsOneWidget);
      trackedRequest.addAll({
        'status': 'needs_information',
        'revision': 2,
        'response_note': 'يرجى إضافة توضيح',
      });
      await tapKey('diagnostic_refresh');
      expect(find.text('يرجى إضافة توضيح'), findsOneWidget);
      await capturePatientScreen(tester, 'diagnostic-request-tracking');
      await tapKey('diagnostic_complete');
      await tester.enterText(
        find.byKey(const ValueKey('diagnostic_notes')),
        'توضيح تجريبي',
      );
      await tapKey('diagnostic_submit_request');
      expect(completed, {'revision': 2, 'notes': 'توضيح تجريبي'});
      expect(find.text('بانتظار المراجعة'), findsOneWidget);
      trackedRequest.addAll({
        'status': 'accepted',
        'revision': 5,
        'appointment': {
          'date': '2026-12-11',
          'time': '10:30',
          'can_confirm': true,
          'preparation': 'تعليمات الموعد التجريبية',
          'price': {'amount_minor': 12125, 'currency': 'JOD'},
          'options': [
            {
              'starts_at': '2026-12-11T10:30:00+02:00',
              'date': '2026-12-11',
              'time': '10:30',
            },
            selectedAppointment,
            {
              'starts_at': '2026-12-11T12:30:00+02:00',
              'date': '2026-12-11',
              'time': '12:30',
            },
          ],
        },
      });
      await tapKey('diagnostic_refresh');
      await tapKey('diagnostic_appointment');
      expect(find.text('تعليمات الموعد التجريبية'), findsOneWidget);
      expect(find.text('12.125 JOD'), findsOneWidget);
      expect(find.text('اختر وقتًا متاحًا'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.byKey(
                  const ValueKey('diagnostic_confirm_appointment'),
                ),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await tapKey('diagnostic_slot_${selectedAppointment['starts_at']}');
      await capturePatientScreen(tester, 'diagnostic-appointment');
      await tapKey('diagnostic_confirm_appointment');
      expect(confirmed, {
        'revision': 5,
        'starts_at': selectedAppointment['starts_at'],
      });
      expect(find.text('موعد مؤكد'), findsOneWidget);
      expect(find.textContaining('11:30'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('diagnostic_confirm_appointment')),
        findsNothing,
      );
      await back();

      trackedRequest.addAll({'status': 'completed', 'result': null});
      await tapKey('diagnostic_refresh');
      expect(
        find.byKey(const ValueKey('diagnostic_download_result')),
        findsNothing,
      );
      trackedRequest['result'] = {
        'title': 'النتيجة التجريبية',
        'published_at': '2026-12-11T10:30:00Z',
      };
      await tapKey('diagnostic_refresh');
      expect(find.text('النتيجة التجريبية'), findsOneWidget);
      await capturePatientScreen(tester, 'diagnostic-published-result');
      await tapKey('diagnostic_download_result');
      expect(picker.savedName, 'THERA-LAB-9.pdf');
      expect(picker.savedMimeType, 'application/pdf');
      expect(utf8.decode(picker.savedBytes!), startsWith('%PDF-1.4'));
      await back();
      await back();
      await back();
      await back();

      await tapKey('home_imaging');
      expect(departmentQueries.last['type'], 'radiology');
      expect(find.text('أشعة الحياة'), findsOneWidget);
      await capturePatientScreen(tester, 'diagnostic-imaging');
      await tapKey('diagnostics_department_2');
      expect(find.text('ملف مركز الأشعة'), findsOneWidget);
      await capturePatientScreen(tester, 'diagnostic-imaging-profile');
      await tapKey('diagnostics_records');
      expect(find.text('طلب أشعة معتمد'), findsOneWidget);
      expect(kinds, ['lab', 'radiology']);
      await back();
      await back();
      await back();
      final myRequests = find.text('طلباتي');
      await tester.scrollUntilVisible(myRequests, 180);
      await tester.tap(myRequests);
      await tester.pumpAndSettle();
      await tapKey('diagnostic_request_9');
      expect(find.text('LAB-9'), findsOneWidget);
    },
  );

  test(
    'next appointment includes later pages and excludes past and cancelled visits',
    () async {
      final now = DateTime.now();
      final requestedPages = <String>[];
      final api = PatientApi(
        client: MockClient((request) async {
          requestedPages.add(request.url.queryParameters['page'] ?? '1');
          if (request.url.queryParameters['page'] == '2') {
            return response([
              appointment(2, 'الطبيب الأقرب', now.add(const Duration(days: 1))),
              appointment(
                3,
                'ملغى',
                now.add(const Duration(hours: 1)),
                status: 'cancelled',
              ),
              appointment(4, 'سابق', now.subtract(const Duration(days: 1))),
            ], lastPage: 2);
          }
          return response([
            appointment(1, 'طبيب آخر', now.add(const Duration(days: 9))),
          ], lastPage: 2);
        }),
      );
      final home = HomeScreenCubit();
      addTearDown(home.close);
      await home.load(api, 'patient-a');
      expect(requestedPages, ['1', '2']);
      expect(home.appointment?['id'], 2);
      expect(home.error, isNull);
    },
  );

  test(
    'failed refresh clears a previous patient appointment and retry clears the error',
    () async {
      bool fail = false;
      final api = PatientApi(
        client: MockClient(
          (_) async => fail
              ? http.Response(jsonEncode({'message': 'connection failed'}), 503)
              : response([
                  appointment(
                    1,
                    'طبيب',
                    DateTime.now().add(const Duration(days: 1)),
                  ),
                ]),
        ),
      );
      final home = HomeScreenCubit();
      addTearDown(home.close);
      await home.load(api, 'patient-a');
      expect(home.appointment, isNotNull);
      fail = true;
      await home.load(api, 'patient-b');
      expect(home.appointment, isNull);
      expect(home.error, 'connection failed');
      fail = false;
      await home.load(api, 'patient-b');
      expect(home.error, isNull);
      expect(home.busy, isFalse);
    },
  );

  testWidgets(
    'specialty tile opens real specialties and applies the selected specialty to doctor search',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({'thera_token': 'session'});
      final doctorQueries = <Map<String, String>>[];
      final api = PatientApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/me')) {
            return response({
              'patient': {'public_id': 'owner', 'name': 'أحمد'},
              'user': {},
            });
          }
          if (request.url.path.endsWith('doctor-filters')) {
            return response({
              'cities': [],
              'specialties': [
                {'id': 3, 'name_ar': 'طب الأطفال', 'name_en': 'Pediatrics'},
              ],
            });
          }
          if (request.url.path.endsWith('/doctors')) {
            doctorQueries.add(request.url.queryParameters);
          }
          return response([]);
        }),
      );
      await pumpPatientApp(tester, api);
      await tester.pumpAndSettle();
      final tile = find.byKey(const ValueKey('home_specialties'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      await tester.tap(find.text('طب الأطفال'));
      await tester.pumpAndSettle();
      expect(doctorQueries.single['specialty_id'], '3');
    },
  );

  testWidgets(
    'home switches patient without showing old appointments and opens that patient records',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({'thera_token': 'session'});
      final childAppointments = Completer<http.Response>();
      const owner = {
        'public_id': 'owner',
        'name': 'أحمد سالم',
        'is_self': true,
      };
      const child = {
        'public_id': 'child',
        'name': 'ليان سالم',
        'is_self': false,
      };
      final requestedPaths = <String>[];
      final api = PatientApi(
        client: MockClient((request) async {
          final path = request.url.path;
          requestedPaths.add(path);
          if (path.endsWith('auth/me')) {
            return response({
              'patient': owner,
              'user': {'email': 'patient@example.test'},
            });
          }
          if (path.endsWith('/patients')) return response([owner, child]);
          if (path.endsWith('/owner/appointments')) {
            return response([
              appointment(
                1,
                'د. طبيب أحمد',
                DateTime.now().add(const Duration(days: 2)),
              ),
            ]);
          }
          if (path.endsWith('/child/appointments')) {
            return childAppointments.future;
          }
          return response([]);
        }),
      );
      await pumpPatientApp(tester, api);
      await tester.pumpAndSettle();
      expect(find.text('د. طبيب أحمد'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_next_appointment')),
        findsOneWidget,
      );
      await capturePatientScreen(tester, 'home-redesign');
      await tester.tap(find.byKey(const ValueKey('home_patient_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('choose_patient_child')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('د. طبيب أحمد'), findsNothing);
      expect(find.text('ما عندك موعد قادم'), findsNothing);
      childAppointments.complete(
        response([
          appointment(
            2,
            'د. طبيبة ليان',
            DateTime.now().add(const Duration(days: 1)),
            status: 'pending_payment',
          ),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('د. طبيبة ليان'), findsOneWidget);
      expect(find.text('بانتظار الدفع'), findsOneWidget);
      expect(find.text('أهلًا، ليان سالم'), findsOneWidget);
      await capturePatientScreen(tester, 'home-child');
      final records = find.byKey(const ValueKey('home_records'));
      await tester.ensureVisible(records);
      await tester.tap(records);
      await tester.pumpAndSettle();
      expect(requestedPaths, contains('/api/v1/patients/child/records'));
      expect(requestedPaths, isNot(contains('/api/v1/patients/owner/records')));
      expect(find.text('السجل الصحي'), findsOneWidget);
      expect(find.text('المستفيد: ليان سالم'), findsOneWidget);
    },
  );
}
