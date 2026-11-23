import '../../core/shared_widgets/thera_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/localization/patient_strings.dart';
import '../../core/routing/page_router.dart';
import '../../core/services/patient_session.dart';
import '../../core/shared_widgets/custom_button.dart';
import '../../core/shared_widgets/custom_text_form_feild.dart';
import '../../core/theming/colors.dart';
import '../../core/theming/styles.dart';
import '../patient_account/account_forms.dart';
import '../register_pages/first_register_screen/view.dart';
import 'cubit.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoginCubit(),
    child: BlocBuilder<PatientSession, PatientSessionState>(
      builder: (context, state) {
        final form = context.read<LoginCubit>();
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Scaffold(
            body: SafeArea(
              child: ListView(
                padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 20.w),
                children: [
                  SizedBox(
                    height: 82.h,
                    child: Stack(
                      children: [
                        Center(
                          child: TheraLogo(width: 72.w, height: 82.h),
                        ),
                        Align(
                          alignment: Alignment.topLeft,
                          child: TextButton(
                            onPressed: PatientLanguage.toggle,
                            child: Text(
                              Localizations.localeOf(context).languageCode ==
                                      'ar'
                                  ? 'English'
                                  : 'العربية',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20.h),
                  if (state.busy) const LinearProgressIndicator(),
                  if (state.error != null)
                    PatientText(
                      state.error!,
                      style: const TextStyle(color: AppColors.redColor),
                    ),
                  PatientText(
                    'تسجيل الدخول',
                    textAlign: TextAlign.end,
                    style: TextStyles.font20Weight700Black,
                  ),
                  SizedBox(height: 20.h),
                  CustomTextFormFeild(
                    controller: form.email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    radius: 8.sp,
                    fillColor: AppColors.babyBlueColor,
                    upperText: 'البريد الإلكتروني'.tr(context),
                    starText: '',
                    hint: 'مثال: zmohamed@mail.com',
                  ),
                  SizedBox(height: 10.h),
                  CustomTextFormFeild(
                    controller: form.password,
                    secure: true,
                    radius: 8.sp,
                    fillColor: AppColors.babyBlueColor,
                    upperText: 'كلمة المرور'.tr(context),
                    starText: '',
                    hint: '**********',
                    textDirection: TextDirection.ltr,
                  ),
                  SizedBox(height: 40.h),
                  CustomButton(
                    text: 'تسجيل الدخول'.tr(context),
                    onPressed: state.busy
                        ? null
                        : () async {
                            if (await context.read<PatientSession>().login(
                                  form.email.text,
                                  form.password.text,
                                ) &&
                                context.mounted) {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                            }
                          },
                  ),
                  SizedBox(height: 20.h),
                  GestureDetector(
                    key: const ValueKey('register_link'),
                    onTap: state.busy
                        ? null
                        : () =>
                              MagicRouter.navigateTo(const FirstRegisterPage()),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: TextStyles.font16Weight400Black,
                        children: [
                          TextSpan(text: 'ليس لديك حساب؟'.tr(context)),
                          TextSpan(
                            text: 'سجل الآن'.tr(context),
                            style: TextStyles.font20Weight700BlueColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => showPatientRecovery(context, form.email.text),
                    child: const PatientText('نسيت كلمة المرور'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
