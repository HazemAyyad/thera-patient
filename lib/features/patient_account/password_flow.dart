import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/config/app_environment.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/thera_button.dart';
import '../../core/shared_widgets/thera_scaffold.dart';
import '../../core/shared_widgets/thera_states.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_account_page.dart';
import '../../core/shared_widgets/thera_profile_form.dart';
import '../../core/shared_widgets/thera_text_field.dart';
import '../../core/theming/app_tokens.dart';
import '../../core/theming/colors.dart';

enum PasswordFlow { recovery, reset, change }

class PatientPasswordPage extends StatefulWidget {
  const PatientPasswordPage({
    super.key,
    this.email = '',
    this.flow = PasswordFlow.recovery,
  });

  final String email;
  final PasswordFlow flow;

  @override
  State<PatientPasswordPage> createState() => _PatientPasswordPageState();
}

class _PatientPasswordPageState extends State<PatientPasswordPage> {
  final formKey = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.email);
  final code = TextEditingController();
  final current = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  late PasswordFlow flow = widget.flow;
  bool busy = false;
  bool complete = false;
  String? error;
  String? developmentCode;
  final visiblePasswords = <String>{};
  bool get recovery => flow == PasswordFlow.recovery;
  bool get change => flow == PasswordFlow.change;

  Future<void> sendCode() async {
    final response = await context.read<PatientSession>().api.request(
      'POST',
      'auth/forgot-password',
      {'email': email.text.trim()},
    );
    if (!mounted) return;
    setState(() {
      developmentCode =
          AppConfig.environment == AppEnvironment.development &&
              response['data'] is Map
          ? (response['data'] as Map)['development_code']?.toString()
          : null;
      flow = PasswordFlow.reset;
    });
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (exception) {
      if (mounted) {
        setState(
          () => error = exception.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    await run(() async {
      if (recovery) {
        await sendCode();
        return;
      }
      await context.read<PatientSession>().api.request(
        change ? 'PUT' : 'POST',
        change ? 'auth/password' : 'auth/reset-password',
        {
          if (change) 'current_password': current.text,
          if (!change) ...{
            'email': email.text.trim(),
            'code': code.text.trim(),
          },
          'password': password.text,
          'password_confirmation': confirm.text,
        },
      );
      TheraFeedback.dismiss();
      password.clear();
      confirm.clear();
      current.clear();
      code.clear();
      if (mounted) setState(() => complete = true);
    });
  }

  @override
  void dispose() {
    for (final controller in [email, code, current, password, confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (change) {
      if (complete) {
        return TheraAccountPage(
          title: 'تغيير كلمة المرور',
          children: [
            TheraSuccessCard(
              message: 'تم تغيير كلمة المرور وإغلاق الجلسات الأخرى.'.tr(
                context,
              ),
            ),
            AccountButton(
              label: 'العودة للإعدادات',
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        );
      }
      return TheraProfileForm(
        title: 'تغيير كلمة المرور',
        formKey: formKey,
        busy: busy,
        error: error,
        saveKey: const ValueKey('password_submit'),
        saveLabel: 'تغيير كلمة المرور',
        onSave: submit,
        children: [
          for (final field in [
            ('كلمة المرور الحالية', current, 'current_password'),
            ('كلمة المرور الجديدة', password, 'new_password'),
            ('تأكيد كلمة المرور', confirm, 'confirm_new_password'),
          ])
            TheraFieldLabel(
              label: field.$1,
              child: TextFormField(
                key: ValueKey(field.$3),
                controller: field.$2,
                style: TheraProfileForm.inputStyle,
                obscureText: !visiblePasswords.contains(field.$3),
                enableSuggestions: false,
                autocorrect: false,
                autofillHints: [
                  field.$3 == 'current_password'
                      ? AutofillHints.password
                      : AutofillHints.newPassword,
                ],
                decoration: InputDecoration(
                  suffixIcon: IconButton(
                    tooltip:
                        (visiblePasswords.contains(field.$3)
                                ? 'إخفاء كلمة المرور'
                                : 'إظهار كلمة المرور')
                            .tr(context),
                    onPressed: () => setState(() {
                      if (!visiblePasswords.remove(field.$3)) {
                        visiblePasswords.add(field.$3);
                      }
                    }),
                    icon: Icon(
                      visiblePasswords.contains(field.$3)
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                  ),
                ),
                validator: (value) {
                  if (field.$3 == 'current_password') {
                    return value == null || value.isEmpty
                        ? 'أدخل كلمة المرور الحالية'.tr(context)
                        : null;
                  }
                  if (field.$3 == 'new_password') {
                    return (value?.length ?? 0) < 10
                        ? 'كلمة المرور يجب أن تكون 10 أحرف على الأقل'.tr(
                            context,
                          )
                        : null;
                  }
                  return value != password.text || (value?.isEmpty ?? true)
                      ? 'كلمتا المرور غير متطابقتين'.tr(context)
                      : null;
                },
              ),
            ),
          const AccountNote('ستُغلق جلسات أجهزتك الأخرى بعد التغيير.'),
        ],
      );
    }
    final title = complete
        ? 'تم تغيير كلمة المرور'
        : recovery
        ? 'نسيت كلمة المرور؟'
        : change
        ? 'تغيير كلمة المرور'
        : 'كلمة مرور جديدة';
    return TheraScaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: busy ? null : () => Navigator.pop(context, complete),
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const SizedBox(height: AppSpacing.xl),
            if (!complete)
              Icon(Icons.key_rounded, size: 56, color: AppColors.cobalt),
            const SizedBox(height: AppSpacing.xl),
            if (complete)
              TheraSuccessCard(message: title.tr(context))
            else
              Text(
                title.tr(context),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              (complete
                      ? change
                            ? 'تم تغيير كلمة المرور وإغلاق الجلسات الأخرى.'
                            : 'بعد التغيير، سجّل الدخول مجددًا على أجهزتك.'
                      : recovery
                      ? 'سنرسل تعليمات الاستعادة إذا كان البريد مسجّلًا.'
                      : change
                      ? 'ستُغلق جلسات أجهزتك الأخرى بعد التغيير.'
                      : 'أدخل رمز الاستعادة وكلمة المرور الجديدة.')
                  .tr(context),
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (complete)
              TheraButton(
                label: (change ? 'العودة للإعدادات' : 'العودة للدخول').tr(
                  context,
                ),
                onPressed: () => Navigator.pop(context, true),
              )
            else ...[
              if (error != null) ...[
                TheraMessage(message: error!),
                const SizedBox(height: AppSpacing.md),
              ],
              if (developmentCode != null) ...[
                TheraMessage(
                  message: '${'رمز التطوير'.tr(context)}: $developmentCode',
                  icon: Icons.developer_mode,
                  color: AppColors.warning,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (!change) ...[
                TheraTextField(
                  key: const ValueKey('recovery_email'),
                  controller: email,
                  label: 'البريد الإلكتروني'.tr(context),
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  autofillHints: const [AutofillHints.email],
                  validator: (value) =>
                      RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      ).hasMatch(value?.trim() ?? '')
                      ? null
                      : 'البريد الإلكتروني غير صالح'.tr(context),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (!recovery) ...[
                if (!change)
                  TheraTextField(
                    key: const ValueKey('recovery_code'),
                    controller: code,
                    label: 'رمز الاستعادة'.tr(context),
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    validator: (value) =>
                        RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
                        ? null
                        : 'أدخل رمز تحقق مكوّنًا من 6 أرقام'.tr(context),
                  )
                else
                  TheraTextField(
                    key: const ValueKey('current_password'),
                    controller: current,
                    label: 'كلمة المرور الحالية'.tr(context),
                    obscureText: true,
                    validator: (value) => value == null || value.isEmpty
                        ? 'أدخل كلمة المرور الحالية'.tr(context)
                        : null,
                  ),
                const SizedBox(height: AppSpacing.md),
                TheraTextField(
                  key: const ValueKey('new_password'),
                  controller: password,
                  label: 'كلمة المرور الجديدة'.tr(context),
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (value) => (value?.length ?? 0) < 10
                      ? 'كلمة المرور يجب أن تكون 10 أحرف على الأقل'.tr(context)
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TheraTextField(
                  key: const ValueKey('confirm_new_password'),
                  controller: confirm,
                  label: 'تأكيد كلمة المرور'.tr(context),
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      value != password.text || (value?.isEmpty ?? true)
                      ? 'كلمتا المرور غير متطابقتين'.tr(context)
                      : null,
                  onSubmitted: (_) {
                    if (!busy) submit();
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
              TheraButton(
                key: const ValueKey('password_submit'),
                label:
                    (recovery
                            ? 'إرسال تعليمات الاستعادة'
                            : change
                            ? 'تغيير كلمة المرور'
                            : 'حفظ كلمة المرور')
                        .tr(context),
                busy: busy,
                onPressed: submit,
              ),
              const SizedBox(height: AppSpacing.sm),
              if (flow == PasswordFlow.reset)
                TextButton(
                  onPressed: busy
                      ? null
                      : () {
                          setState(() {
                            flow = PasswordFlow.recovery;
                            developmentCode = null;
                            error = null;
                            code.clear();
                          });
                        },
                  child: Text('إعادة طلب رمز الاستعادة'.tr(context)),
                ),
              if (!change)
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: Text('العودة للدخول'.tr(context)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
