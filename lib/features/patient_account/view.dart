import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/routing/page_router.dart';
import '../../core/services/patient_alerts.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_session.dart';
import '../bottom_navigation_bar/view.dart';
import '../login/view.dart';
import '../onboarding_screen/view.dart';
import '../splash/view.dart';
import 'engagement.dart';
import 'biometric_page.dart';

class PatientAccountPage extends StatefulWidget {
  const PatientAccountPage({
    super.key,
    required this.api,
    this.showIntroduction = true,
  });
  final PatientApi api;
  final bool showIntroduction;
  @override
  State<PatientAccountPage> createState() => _PatientAccountPageState();
}

class _PatientAccountPageState extends State<PatientAccountPage>
    with WidgetsBindingObserver {
  bool splashDone = false, introDone = false;
  late PatientSession session;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    splashDone = !widget.showIntroduction;
    introDone = !widget.showIntroduction;
    session = context.read<PatientSession>();
    session.onExpired = () =>
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
    session.onAuthenticated = () {
      PatientAlerts.instance.openNotification = (id) async {
        final current = navigatorKey.currentContext;
        if (mounted &&
            current != null &&
            widget.api.token != null &&
            session.state.data != null) {
          try {
            await openPatientNotification(current, widget.api, id);
          } catch (_) {
            if (current.mounted) {
              ScaffoldMessenger.maybeOf(current)?.showSnackBar(
                const SnackBar(
                  content: Text('تعذر فتح الإشعار. راجع مركز الإشعارات.'),
                ),
              );
            }
          }
        }
      };
    };
    widget.api.storage.read(key: 'thera_intro_seen').then((seen) {
      if (mounted && seen == 'true') setState(() => introDone = true);
    });
    session.restore();
  }

  @override
  void dispose() {
    session.onAuthenticated = null;
    session.onExpired = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = context.read<PatientSession>();
    if (state == AppLifecycleState.resumed &&
        !session.state.locked &&
        session.api.token != null &&
        !session.state.busy) {
      session.run(session.load);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PatientSession, PatientSessionState>(
    builder: (context, state) {
      if (!splashDone) {
        return SplashPage(onComplete: () => setState(() => splashDone = true));
      }
      if (state.data != null) {
        return const BottomNavigationBarPage();
      }
      if (state.locked) return const PatientBiometricUnlockPage();
      if (!introDone) {
        return OnBoardingScreensPage(
          onComplete: () {
            widget.api.storage.write(key: 'thera_intro_seen', value: 'true');
            setState(() => introDone = true);
          },
        );
      }
      return const LoginPage();
    },
  );
}
