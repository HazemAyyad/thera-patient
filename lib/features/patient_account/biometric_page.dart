import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_api.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/thera_button.dart';
import '../../core/shared_widgets/thera_scaffold.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/theming/app_tokens.dart';
import '../../core/theming/colors.dart';

class PatientBiometricUnlockPage extends StatelessWidget {
  const PatientBiometricUnlockPage({super.key});

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PatientSession, PatientSessionState>(
    builder: (context, state) => TheraScaffold(
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.section),
        children: [
          const Icon(
            Icons.fingerprint_rounded,
            size: 80,
            color: AppColors.cobalt,
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'دخول أسهل، لك أنت'.tr(context),
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'استخدم بصمة جهازك لفتح حسابك.'.tr(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxl),
          if (state.error != null) ...[
            TheraMessage(message: state.error!),
            const SizedBox(height: AppSpacing.md),
          ],
          TheraButton(
            label: 'فتح الحساب'.tr(context),
            icon: Icons.fingerprint,
            busy: state.busy,
            onPressed: kIsWeb || !state.locked
                ? null
                : () => context.read<PatientSession>().unlockSavedSession(),
          ),
          const SizedBox(height: AppSpacing.sm),
          TheraButton(
            label: 'استخدام كلمة المرور'.tr(context),
            secondary: true,
            onPressed: state.busy
                ? null
                : () {
                    final navigator = Navigator.of(context);
                    context.read<PatientSession>().usePassword();
                    if (navigator.canPop()) navigator.pop();
                  },
          ),
          if (!state.locked)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: TheraMessage(
                message:
                    'سجّل الدخول بكلمة المرور ثم فعّل البصمة من أمان الحساب على جهازك.'
                        .tr(context),
                icon: Icons.info_outline,
                color: AppColors.muted,
              ),
            ),
          if (kIsWeb)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(
                'البصمة غير متاحة على نسخة المتصفح. استخدم التطبيق على جهاز يدعم البصمة.'
                    .tr(context),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          Text('إضافة أفراد الأسرة تحتاج تفويضًا مستقلًا.'.tr(context)),
        ],
      ),
    ),
  );
}

class PatientBiometricPage extends StatefulWidget {
  const PatientBiometricPage({
    super.key,
    required this.api,
    this.onboarding = false,
  });

  final PatientApi api;
  final bool onboarding;

  @override
  State<PatientBiometricPage> createState() => _PatientBiometricPageState();
}

class _PatientBiometricPageState extends State<PatientBiometricPage> {
  final auth = LocalAuthentication();
  bool loading = true;
  bool busy = false;
  bool supported = false;
  bool enabled = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final saved =
          await widget.api.storage.read(key: 'thera_biometric') == 'true';
      final available =
          !kIsWeb &&
          await auth.canCheckBiometrics &&
          (await auth.getAvailableBiometrics()).isNotEmpty;
      if (mounted) {
        setState(() {
          supported = available;
          enabled = saved;
        });
      }
    } catch (_) {
      if (mounted) setState(() => supported = false);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void finish() {
    if (widget.onboarding) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> toggle() async {
    if (busy || loading) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final next = !enabled;
      if (next) {
        if (!supported) return;
        final verified = await auth.authenticate(
          localizedReason: 'تأكيد تفعيل فتح THERA على هذا الجهاز'.tr(context),
          options: const AuthenticationOptions(
            biometricOnly: true,
            stickyAuth: true,
          ),
        );
        if (!verified) {
          if (mounted) {
            setState(
              () => error =
                  'لم يتم تأكيد البصمة. يمكنك المحاولة مجددًا أو استخدام كلمة المرور.'
                      .tr(context),
            );
          }
          return;
        }
      }
      await widget.api.storage.write(
        key: 'thera_biometric',
        value: next.toString(),
      );
      if (!mounted) return;
      setState(() => enabled = next);
      TheraFeedback.success(
        context,
        message: (next ? 'تم تفعيل الفتح بالبصمة' : 'تم إيقاف الفتح بالبصمة')
            .tr(context),
      );
      if (widget.onboarding) finish();
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'تعذّر استخدام البصمة. تأكد من إعدادها على الجهاز وحاول مجددًا.'
                  .tr(context),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => !widget.onboarding
      ? TheraAccountPage(
          title: 'الفتح بالبصمة',
          busy: busy || loading,
          error: error,
          children: [
            const Icon(
              Icons.fingerprint_rounded,
              size: 80,
              color: AppColors.cobalt,
            ),
            Text(
              'دخول أسهل، لك أنت'.tr(context),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const AccountNote('استخدم بصمة جهازك لفتح حسابك.'),
            if (enabled)
              const AccountBadge('الفتح بالبصمة مفعّل على هذا الجهاز'),
            if (!supported && !loading)
              AccountNote(
                kIsWeb
                    ? 'البصمة غير متاحة على نسخة المتصفح. استخدم التطبيق على جهاز يدعم البصمة.'
                    : 'لا توجد بصمة جاهزة على هذا الجهاز. أضف بصمة من إعدادات الجهاز ثم حاول مجددًا.',
              ),
            AccountButton(
              label: enabled ? 'إيقاف الفتح بالبصمة' : 'تفعيل البصمة',
              busy: busy,
              onPressed: loading || (!supported && !enabled) ? null : toggle,
            ),
            if (!kIsWeb && !supported)
              AccountButton(
                label: 'تحقق مجددًا',
                secondary: true,
                onPressed: busy ? null : load,
              ),
            AccountButton(
              label: 'العودة للإعدادات',
              secondary: true,
              onPressed: busy ? null : finish,
            ),
          ],
        )
      : TheraScaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !widget.onboarding,
            title: Text('الفتح بالبصمة'.tr(context)),
          ),
          body: ListView(
            padding: const EdgeInsets.only(
              top: AppSpacing.section,
              bottom: AppSpacing.xxl,
            ),
            children: [
              const Icon(
                Icons.fingerprint_rounded,
                size: 80,
                color: AppColors.cobalt,
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                'دخول أسهل، لك أنت'.tr(context),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'استخدم بصمة جهازك لفتح حسابك.'.tr(context),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (loading)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (error != null) ...[
                  TheraMessage(message: error!),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (enabled) ...[
                  TheraMessage(
                    message: 'الفتح بالبصمة مفعّل على هذا الجهاز'.tr(context),
                    icon: Icons.check_circle_outline,
                    color: AppColors.cobalt,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (!supported) ...[
                  TheraMessage(
                    message:
                        (kIsWeb
                                ? 'البصمة غير متاحة على نسخة المتصفح. استخدم التطبيق على جهاز يدعم البصمة.'
                                : 'لا توجد بصمة جاهزة على هذا الجهاز. أضف بصمة من إعدادات الجهاز ثم حاول مجددًا.')
                            .tr(context),
                    icon: Icons.info_outline,
                    color: AppColors.muted,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (!kIsWeb)
                    TextButton(
                      onPressed: busy ? null : load,
                      child: Text('تحقق مجددًا'.tr(context)),
                    ),
                ],
                TheraButton(
                  label: (enabled ? 'إيقاف الفتح بالبصمة' : 'تفعيل البصمة').tr(
                    context,
                  ),
                  icon: Icons.fingerprint,
                  busy: busy,
                  onPressed: supported || enabled ? toggle : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TheraButton(
                  label:
                      (widget.onboarding ? 'إكمال لاحقًا' : 'العودة للإعدادات')
                          .tr(context),
                  secondary: true,
                  onPressed: busy ? null : finish,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text(
                'إضافة أفراد الأسرة تحتاج تفويضًا مستقلًا.'.tr(context),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        );
}
