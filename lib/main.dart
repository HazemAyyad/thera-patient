import 'package:birth_picker/birth_picker.dart';
import 'package:dr_hakeem/core/routing/page_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'core/services/patient_api.dart';
import 'core/services/patient_alerts.dart';
import 'core/localization/patient_strings.dart';
import 'core/services/patient_session.dart';
import 'core/theming/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  const MyApp({super.key, this.api, this.showIntroduction = true});
  final PatientApi? api;
  final bool showIntroduction;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final PatientApi api = widget.api ?? PatientApi();
  late final PatientSession session = PatientSession(api);

  @override
  void dispose() {
    api.onUnauthorized = null;
    session.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: session,
      child: ValueListenableBuilder<Locale>(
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

            theme: AppTheme.light,
            home: PatientAccountPage(
              api: api,
              showIntroduction: widget.showIntroduction,
            ),
          ),
        ),
      ),
    );
  }
}
