import '../../../core/shared_widgets/thera_logo.dart';
import 'package:dr_hakeem/core/routing/page_router.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_button.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_text_form_feild.dart';
import 'package:dr_hakeem/features/login/view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theming/colors.dart';
import '../../../core/theming/styles.dart';

import '../second_register_screen/view.dart' show SecondRegisterScreenPage;
import 'cubit.dart';
import '../../../core/services/patient_session.dart';
import '../../../core/localization/patient_strings.dart';

class FirstRegisterPage extends StatelessWidget {
  const FirstRegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (BuildContext context) =>
          FirstRegisterCubit()
            ..restore(context.read<PatientSession>().registration),
      child: Builder(
        builder: (context) => Directionality(
          textDirection: TextDirection.ltr,
          child: Scaffold(
            body: SafeArea(
              child: Form(
                key: context.read<FirstRegisterCubit>().formKey,
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    vertical: 20.h,
                    horizontal: 20.w,
                  ),
                  children: [
                    TheraLogo(width: 72.w, height: 82.h),
                    SizedBox(height: 20.h),
                    Text(
                      textAlign: TextAlign.end,
                      "إنشاء حساب جديد",
                      style: TextStyles.font20Weight700Black,
                    ),
                    SizedBox(height: 20.h),
                    Image.asset("assets/images/Group 34273.png"),
                    SizedBox(height: 20.h),
                    CustomTextFormFeild(
                      controller: context.read<FirstRegisterCubit>().name,
                      validator: (value) => (value?.trim().isNotEmpty ?? false)
                          ? null
                          : 'أدخل الاسم'.tr(context),
                      upperText: "الاسم الرباعي",
                      radius: 8.sp,
                      fillColor: AppColors.babyBlueColor,

                      hint: "مثال: زايد محمد زايد محمد",
                    ),
                    SizedBox(height: 10.h),
                    CustomTextFormFeild(
                      controller: context.read<FirstRegisterCubit>().email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      validator: (value) =>
                          RegExp(
                            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                          ).hasMatch(value?.trim() ?? '')
                          ? null
                          : 'أدخل بريدًا صحيحًا'.tr(context),
                      radius: 8.sp,
                      fillColor: AppColors.babyBlueColor,
                      upperText: "البريد الإلكتروني",

                      hint: "مثال: zmohamed@mail.com",
                    ),
                    SizedBox(height: 10.h),
                    CustomTextFormFeild(
                      controller: context.read<FirstRegisterCubit>().password,
                      secure: true,
                      validator: (value) => (value?.length ?? 0) >= 10
                          ? null
                          : 'كلمة المرور 10 أحرف على الأقل'.tr(context),
                      radius: 8.sp,
                      fillColor: AppColors.babyBlueColor,
                      upperText: "كلمة المرور",

                      hint: "**********",
                      textDirection: TextDirection.ltr,
                    ),
                    CustomTextFormFeild(
                      controller: context
                          .read<FirstRegisterCubit>()
                          .confirmation,
                      secure: true,
                      validator: (value) =>
                          value ==
                              context.read<FirstRegisterCubit>().password.text
                          ? null
                          : 'كلمتا المرور غير متطابقتين'.tr(context),
                      radius: 8.sp,
                      fillColor: AppColors.babyBlueColor,
                      upperText: "تأكيد كلمة المرور",

                      hint: "**********",
                      textDirection: TextDirection.ltr,
                    ),
                    SizedBox(height: 30.h),

                    CustomButton(
                      text: "التالي",
                      onPressed: () {
                        final cubit = context.read<FirstRegisterCubit>();
                        if (!cubit.formKey.currentState!.validate()) return;
                        context.read<PatientSession>().registration.addAll({
                          'name': cubit.name.text.trim(),
                          'email': cubit.email.text.trim(),
                          'password': cubit.password.text,
                          'password_confirmation': cubit.confirmation.text,
                        });
                        MagicRouter.navigateTo(SecondRegisterScreenPage());
                      },
                    ),

                    SizedBox(height: 24.h),
                    RichText(
                      textAlign: TextAlign.center, // or TextAlign.end
                      text: TextSpan(
                        style: TextStyles.font16Weight400Black,
                        children: [
                          TextSpan(text: "لديك حساب بالفعل؟ "),
                          TextSpan(
                            text: "تسجيل الدخول",
                            style: TextStyles.font20Weight700BlueColor,
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                MagicRouter.navigateTo(LoginPage());
                              },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
