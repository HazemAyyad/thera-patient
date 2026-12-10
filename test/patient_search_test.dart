import 'dart:convert';

import 'package:dr_hakeem/core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/patient_app_fixture.dart';

http.Response searchResponse(dynamic data) => http.Response(
  jsonEncode({
    'data': data,
    'meta': {'last_page': 1},
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  const photoUrl =
      'https://example.test/storage/facility-photos/3/building.png';
  final buildingImage = find.byWidgetPredicate(
    (widget) => widget is Image && widget.image == const NetworkImage(photoUrl),
  );
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'thera_token': 'session'});
    PatientLanguage.locale.value = const Locale('ar');
  });

  testWidgets(
    'search applies text and city filters and preserves results after opening a doctor',
    (tester) async {
      final doctorQueries = <Map<String, String>>[];
      final api = PatientApi(
        client: MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('auth/me')) {
            return searchResponse({
              'patient': {'public_id': 'owner', 'name': 'أحمد'},
              'user': {},
            });
          }
          if (path.endsWith('doctor-filters')) {
            return searchResponse({
              'cities': ['نابلس', 'رام الله'],
              'specialties': [],
            });
          }
          if (path.endsWith('/doctors')) {
            doctorQueries.add(request.url.queryParameters);
            return searchResponse([
              {
                'id': 8,
                'name': 'استشارة طب الأسرة',
                'currency': 'ILS',
                'price_minor': 3000,
                'duration_minutes': 30,
                'facility': {
                  'id': 3,
                  'name': 'مركز الحياة',
                  'city': 'نابلس',
                  'address': 'شارع الجامعة',
                  'phone': '092000000',
                  'photo_url': photoUrl,
                  'patient_rating': '3.0',
                  'published_reviews_count': 1,
                },
                'doctor': {
                  'id': 5,
                  'name': 'د. ليان أحمد',
                  'professional_title': 'طب الأسرة',
                  'is_demo': true,
                  'patient_rating': 4.8,
                  'published_reviews_count': 12,
                },
              },
            ]);
          }
          if (path.endsWith('/availability')) {
            return searchResponse({
              'slots': ['10:00'],
            });
          }
          return searchResponse([]);
        }),
      );

      await pumpPatientApp(tester, api);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('navigation_1')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('patient_search_screen')),
        findsOneWidget,
      );
      expect(find.text('تصفّح حسب الجهة'), findsOneWidget);
      expect(doctorQueries, isEmpty);
      await capturePatientScreen(tester, 'global-search');

      await tester.enterText(
        find.byKey(const ValueKey('patient_search_input')),
        'ليان',
      );
      await tester.tap(find.byKey(const ValueKey('patient_search_submit')));
      await tester.pumpAndSettle();
      expect(doctorQueries.last['q'], 'ليان');
      expect(find.text('د. ليان أحمد'), findsOneWidget);
      await tester.tap(find.text('منشآت'));
      await tester.pumpAndSettle();
      expect(find.text('مركز الحياة'), findsOneWidget);
      expect(find.text('3.0 / 5 · 1 مراجعة'), findsOneWidget);
      expect(buildingImage, findsOneWidget);
      await tester.tap(find.text('عرض الملف والخدمات'));
      await tester.pumpAndSettle();
      expect(doctorQueries.last['facility_id'], '3');
      expect(find.text('ملف المركز'), findsOneWidget);
      expect(find.text('د. ليان أحمد'), findsOneWidget);
      expect(find.text('شارع الجامعة'), findsOneWidget);
      expect(find.text('092000000'), findsOneWidget);
      expect(find.text('3.0 / 5 · 1 مراجعة'), findsOneWidget);
      expect(buildingImage, findsOneWidget);
      await capturePatientScreen(tester, 'facility-profile');
      final book = find.text('احجز في هذا المركز');
      await tester.scrollUntilVisible(book, 180);
      await tester.tap(book);
      await tester.pumpAndSettle();
      expect(doctorQueries.last['facility_id'], '3');
      await tester.tap(find.byKey(const ValueKey('booking_service_8')));
      await tester.pumpAndSettle();
      expect(find.text('اختيار الموعد'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('ملف المركز'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('مركز الحياة'), findsOneWidget);
      await tester.tap(find.text('أطباء'));
      await tester.pumpAndSettle();

      final city = find.byKey(const ValueKey('patient_search_city'));
      await tester.tap(find.text('تصفية'));
      await tester.pumpAndSettle();
      await tester.tap(city);
      await tester.pumpAndSettle();
      await tester.tap(find.text('نابلس').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();
      expect(doctorQueries.last, {
        'q': 'ليان',
        'city': 'نابلس',
        'include_facilities': '1',
      });

      await capturePatientScreen(tester, 'search-redesign');

      await tester.tap(find.byKey(const ValueKey('search_doctor_5')));
      await tester.pumpAndSettle();
      expect(find.text('ملف الطبيب'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('ليان · نابلس'), findsOneWidget);
      expect(find.byKey(const ValueKey('search_doctor_5')), findsOneWidget);

      await tester.tap(find.text('تصفية'));
      await tester.pumpAndSettle();
      await tester.tap(city);
      await tester.pumpAndSettle();
      await tester.tap(find.text('كل المدن').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();
      expect(doctorQueries.last, {'q': 'ليان', 'include_facilities': '1'});
    },
  );
}
