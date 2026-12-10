import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/patient_strings.dart';
import '../../../core/services/patient_session.dart';
import '../../../core/shared_widgets/thera_button.dart';
import '../../../core/shared_widgets/thera_logo.dart';
import '../../../core/shared_widgets/thera_scaffold.dart';
import '../../../core/shared_widgets/thera_states.dart';
import '../../../core/shared_widgets/thera_success.dart';
import '../../../core/shared_widgets/thera_text_field.dart';
import '../../../core/theming/app_tokens.dart';
import '../../../core/theming/colors.dart';
import '../../login/view.dart';
import '../phone_verification/view.dart';
import 'cubit.dart';
import 'state.dart';

class FirstRegisterPage extends StatelessWidget {
  const FirstRegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          FirstRegisterCubit()
            ..restore(context.read<PatientSession>().registration),
      child: const _RegisterView(),
    );
  }
}

class _RegisterView extends StatelessWidget {
  const _RegisterView();

  Future<void> submit(BuildContext context) async {
    final form = context.read<FirstRegisterCubit>();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(form.formKey.currentState?.validate() ?? false) ||
        !form.termsAccepted) {
      return;
    }

    final session = context.read<PatientSession>();
    session.registration.addAll({
      'name': form.name.text.trim(),
      'email': form.email.text.trim(),
      'phone': form.phone.text.trim(),
      'password': form.password.text,
      'password_confirmation': form.confirmation.text,
      'terms_accepted': form.termsAccepted,
    });

    if (await session.register() && context.mounted) {
      TheraFeedback.success(context, message: 'تم إنشاء الحساب'.tr(context));
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const PhoneVerificationPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = context.read<FirstRegisterCubit>();

    return BlocBuilder<FirstRegisterCubit, FirstRegisterState>(
      builder: (context, _) {
        return BlocBuilder<PatientSession, PatientSessionState>(
          builder: (context, sessionState) {
            return TheraScaffold(
              appBar: AppBar(
                leading: const BackButton(),
                actions: [
                  TextButton(
                    onPressed: sessionState.busy
                        ? null
                        : PatientLanguage.toggle,
                    child: Text(
                      Localizations.localeOf(context).languageCode == 'ar'
                          ? 'English'
                          : 'العربية',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
              body: AutofillGroup(
                child: Form(
                  key: form.formKey,
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                    children: [
                      const Center(child: TheraLogo(width: 72, height: 78)),
                      const SizedBox(height: AppSpacing.lg),
                      const _RegistrationProgress(step: 1, total: 3),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'لنبدأ ببياناتك'.tr(context),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'تستطيع إكمال بياناتك الصحية لاحقًا.'.tr(context),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (sessionState.error != null) ...[
                        TheraMessage(message: sessionState.error!),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      TheraTextField(
                        key: const ValueKey('registration_name'),
                        controller: form.name,
                        label: 'الاسم الكامل'.tr(context),
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? 'أدخل الاسم'.tr(context)
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TheraTextField(
                        key: const ValueKey('registration_email'),
                        controller: form.email,
                        label: 'البريد الإلكتروني'.tr(context),
                        hint: 'name@example.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.email],
                        validator: (value) =>
                            RegExp(
                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                            ).hasMatch(value?.trim() ?? '')
                            ? null
                            : 'أدخل بريدًا صحيحًا'.tr(context),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TheraTextField(
                        key: const ValueKey('registration_phone'),
                        controller: form.phone,
                        label: 'رقم الهاتف مع رمز الدولة'.tr(context),
                        hint: '+970 …',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        validator: (value) =>
                            RegExp(
                              r'^\+[1-9][0-9]{7,14}$',
                            ).hasMatch(value?.trim() ?? '')
                            ? null
                            : 'أدخل الهاتف بصيغته الدولية +970...'.tr(context),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TheraTextField(
                        key: const ValueKey('registration_password'),
                        controller: form.password,
                        label: 'كلمة المرور · 10 أحرف على الأقل'.tr(context),
                        obscureText: true,
                        textInputAction: TextInputAction.next,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (value) => (value?.length ?? 0) < 10
                            ? 'كلمة المرور 10 أحرف على الأقل'.tr(context)
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TheraTextField(
                        key: const ValueKey('registration_confirmation'),
                        controller: form.confirmation,
                        label: 'تأكيد كلمة المرور'.tr(context),
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (value) => value != form.password.text
                            ? 'كلمتا المرور غير متطابقتين'.tr(context)
                            : null,
                        onSubmitted: (_) {
                          if (!sessionState.busy) {
                            submit(context);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      CheckboxListTile(
                        key: const ValueKey('registration_terms'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: form.termsAccepted,
                        onChanged: sessionState.busy
                            ? null
                            : (value) => form.setTermsAccepted(value ?? false),
                        title: Text(
                          'أوافق على شروط الاستخدام والخصوصية'.tr(context),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            showDragHandle: true,
                            builder: (context) => SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'الشروط والخصوصية'.tr(context),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(
                                      'يظهر هنا النص القانوني المعتمد ورقم نسخته وتاريخ سريانه.'
                                          .tr(context),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          child: Text('قراءة الشروط والخصوصية'.tr(context)),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TheraButton(
                        key: const ValueKey('create_account_button'),
                        label: 'إنشاء الحساب'.tr(context),
                        busy: sessionState.busy,
                        onPressed: form.termsAccepted
                            ? () => submit(context)
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('لديك حساب بالفعل؟'.tr(context)),
                          TextButton(
                            onPressed: sessionState.busy
                                ? null
                                : () => Navigator.of(context).pushReplacement(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const LoginPage(),
                                    ),
                                  ),
                            child: Text('تسجيل الدخول'.tr(context)),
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
      },
    );
  }
}

class _RegistrationProgress extends StatelessWidget {
  const _RegistrationProgress({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(total, (index) {
        return Expanded(
          child: Container(
            height: 5,
            margin: EdgeInsetsDirectional.only(
              end: index == total - 1 ? 0 : AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: index < step ? AppColors.cobalt : AppColors.line,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
        );
      }),
    );
  }
}
