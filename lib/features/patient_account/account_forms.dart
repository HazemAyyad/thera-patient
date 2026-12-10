import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/custom_button.dart';
import '../../core/shared_widgets/custom_text_form_feild.dart';
import '../../core/theming/colors.dart';
import '../../core/theming/styles.dart';
import '../../core/shared_widgets/thera_success.dart';
import '../../core/shared_widgets/thera_states.dart';
import 'password_flow.dart';

Future<void> showPatientRecovery(BuildContext context, String email) =>
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PatientPasswordPage(email: email)),
    );

Future<void> savePatientProfile(
  BuildContext context,
  Map<String, dynamic> data,
) async {
  final session = context.read<PatientSession>();
  if (session.state.busy) return;
  final ok = await session.run(() async {
    await session.api.request('PUT', 'patient/profile', data);
    await session.load();
  });
  if (ok && context.mounted) {
    TheraFeedback.success(context, message: 'تم حفظ البيانات'.tr(context));
    Navigator.pop(context);
  }
}

class PatientAccountFormPage extends StatefulWidget {
  const PatientAccountFormPage({super.key, this.recoveryEmail});
  final String? recoveryEmail;
  @override
  State<PatientAccountFormPage> createState() => _PatientAccountFormPageState();
}

class _PatientAccountFormPageState extends State<PatientAccountFormPage> {
  late final email = TextEditingController(text: widget.recoveryEmail);
  final code = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool busy = false;
  String? error, developmentCode;
  bool get recovery => widget.recoveryEmail != null;
  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    for (final c in [email, code, password, confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<PatientSession>();
    return Scaffold(
      appBar: AppBar(
        title: PatientText(recovery ? 'استعادة الدخول' : 'توثيق الهاتف'),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(24.w),
          children: [
            Image.asset('assets/images/thera-logo.png', height: 82.h),
            SizedBox(height: 24.h),
            if (busy) const LinearProgressIndicator(),
            if (error != null) TheraMessage(message: error!),
            if (recovery)
              CustomTextFormFeild(
                controller: email,
                upperText: 'البريد الإلكتروني'.tr(context),
                keyboardType: TextInputType.emailAddress,
                fillColor: AppColors.babyBlueColor,
                radius: 8,
                textDirection: TextDirection.ltr,
              )
            else
              Text(
                '${session.patient['name']}\n${session.patient['phone']}',
                style: TextStyles.font16Weight400Black,
                textAlign: TextAlign.end,
              ),
            SizedBox(height: 24.h),
            CustomButton(
              text: 'طلب رمز التحقق'.tr(context),
              onPressed: busy
                  ? null
                  : () => run(() async {
                      final response = await session.api.request(
                        'POST',
                        recovery ? 'auth/forgot-password' : 'auth/phone/code',
                        recovery ? {'email': email.text.trim()} : null,
                      );
                      if (mounted) {
                        setState(
                          () => developmentCode =
                              response['data']['development_code'] as String?,
                        );
                      }
                    }),
            ),
            if (developmentCode != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SelectableText(
                  'رمز التطوير: $developmentCode'.tr(context),
                ),
              ),
            CustomTextFormFeild(
              controller: code,
              upperText: 'رمز التحقق'.tr(context),
              keyboardType: TextInputType.number,
              maxLength: 6,
              fillColor: AppColors.babyBlueColor,
              radius: 8,
              textDirection: TextDirection.ltr,
            ),
            if (recovery) ...[
              CustomTextFormFeild(
                controller: password,
                upperText: 'كلمة المرور الجديدة'.tr(context),
                secure: true,
                fillColor: AppColors.babyBlueColor,
                radius: 8,
              ),
              CustomTextFormFeild(
                controller: confirm,
                upperText: 'تأكيد كلمة المرور الجديدة'.tr(context),
                secure: true,
                fillColor: AppColors.babyBlueColor,
                radius: 8,
              ),
            ],
            SizedBox(height: 24.h),
            CustomButton(
              text: (recovery ? 'تغيير كلمة المرور' : 'توثيق الهاتف').tr(
                context,
              ),
              onPressed: busy
                  ? null
                  : () => run(() async {
                      await session.api.request(
                        'POST',
                        recovery ? 'auth/reset-password' : 'auth/phone/verify',
                        {
                          'code': code.text.trim(),
                          if (recovery) ...{
                            'email': email.text.trim(),
                            'password': password.text,
                            'password_confirmation': confirm.text,
                          },
                        },
                      );
                      if (!recovery) await session.load();
                      if (context.mounted) {
                        TheraFeedback.success(
                          context,
                          message:
                              (recovery
                                      ? 'تم تغيير كلمة المرور'
                                      : 'تم توثيق رقم الهاتف')
                                  .tr(context),
                        );
                        Navigator.pop(context);
                      }
                    }),
            ),
          ],
        ),
      ),
    );
  }
}
