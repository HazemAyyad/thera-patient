import 'package:birth_picker/birth_picker.dart';
import 'package:dr_hakeem/core/routing/page_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'core/services/patient_api.dart';
import 'core/services/patient_alerts.dart';
import 'core/localization/patient_strings.dart';
import 'features/patient_account/view.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await PatientLanguage.restore();
  await PatientAlerts.instance.initialize();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.api});
  final PatientApi? api;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final PatientApi api = widget.api ?? PatientApi();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: PatientLanguage.locale,
      builder: (context, locale, _) => ScreenUtilInit(
        designSize: const Size(393, 852),
        minTextAdapt: true,
        child: MaterialApp(
          builder: (context, widget) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(textScaler: TextScaler.linear(1.0)),
              child: widget!,
            );
          },
          debugShowCheckedModeBanner: false,

          title: 'THERA',
          locale: locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          navigatorKey: navigatorKey,

          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xff29ABE2),
            ),
            fontFamily: 'Almarai',
          ),
          home: PatientAccountPage(api: api),
        ),
      ),
    );
  }
}
