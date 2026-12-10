import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/localization/patient_strings.dart';
import '../../core/routing/page_router.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/thera_button.dart';
import '../../core/shared_widgets/thera_logo.dart';
import '../../core/shared_widgets/thera_scaffold.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_text_field.dart';
import '../../core/theming/app_tokens.dart';
import '../../core/theming/colors.dart';
import '../patient_account/account_forms.dart';
import '../patient_account/biometric_page.dart';
import '../register_pages/first_register_screen/view.dart';
import 'cubit.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => LoginCubit(), child: const _LoginView());
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final formKey = GlobalKey<FormState>();

  Future<void> submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }

    final form = context.read<LoginCubit>();
    if (await context.read<PatientSession>().login(
          form.email.text,
          form.password.text,
        ) &&
        mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = context.read<LoginCubit>();

    return BlocBuilder<PatientSession, PatientSessionState>(
      builder: (context, state) {
        return TheraScaffold(
          body: AutofillGroup(
            child: Form(
              key: formKey,
              child: ListView(
                padding: const EdgeInsets.only(
                  top: AppSpacing.lg,
                  bottom: AppSpacing.xxl,
                ),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: state.busy ? null : PatientLanguage.toggle,
                      child: Text(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'English'
                            : 'العربية',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Center(child: TheraLogo(width: 88, height: 96)),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'أهلًا بعودتك'.tr(context),
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'ادخل إلى مساحتك الصحية.'.tr(context),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (state.error != null) ...[
                    TheraMessage(message: state.error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  TheraTextField(
                    controller: form.email,
                    label: 'البريد الإلكتروني'.tr(context),
                    hint: 'name@example.com',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    textDirection: TextDirection.ltr,
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty) {
                        return 'أدخل البريد الإلكتروني'.tr(context);
                      }
                      if (!email.contains('@') || !email.contains('.')) {
                        return 'البريد الإلكتروني غير صالح'.tr(context);
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TheraTextField(
                    controller: form.password,
                    label: 'كلمة المرور'.tr(context),
                    hint: '••••••••••',
                    textInputAction: TextInputAction.done,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    textDirection: TextDirection.ltr,
                    validator: (value) => (value?.length ?? 0) < 10
                        ? 'كلمة المرور يجب أن تكون 10 أحرف على الأقل'.tr(
                            context,
                          )
                        : null,
                    onSubmitted: (_) {
                      if (!state.busy) {
                        submit();
                      }
                    },
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: state.busy
                          ? null
                          : () => showPatientRecovery(context, form.email.text),
                      child: Text('نسيت كلمة المرور؟'.tr(context)),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TheraButton(
                    label: 'تسجيل الدخول'.tr(context),
                    busy: state.busy,
                    onPressed: submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TheraButton(
                    key: const ValueKey('biometric_login'),
                    label: 'الدخول بالبصمة'.tr(context),
                    icon: Icons.fingerprint,
                    secondary: true,
                    onPressed: state.busy
                        ? null
                        : () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const PatientBiometricUnlockPage(),
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('ليس لديك حساب؟'.tr(context)),
                      TextButton(
                        key: const ValueKey('register_link'),
                        onPressed: state.busy
                            ? null
                            : () => MagicRouter.navigateTo(
                                const FirstRegisterPage(),
                              ),
                        child: Text('سجل الآن'.tr(context)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
