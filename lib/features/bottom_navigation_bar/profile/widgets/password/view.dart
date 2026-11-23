import '../../../../../core/services/patient_session.dart';
import '../../../../../core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_button.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_text_form_feild.dart';
import 'package:dr_hakeem/core/theming/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart' show SvgPicture;

import '../../../../../core/routing/page_router.dart' show MagicRouter;
import '../../../../../core/theming/styles.dart';
import 'cubit.dart';
import 'state.dart';

class PasswordPage extends StatelessWidget {
  const PasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<PatientSession>();
    return BlocProvider(
      create: (BuildContext context) => PasswordCubit(),
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<PasswordCubit, PasswordState>(
            builder: (context, state) {
              final cubit = BlocProvider.of<PasswordCubit>(context);
              return ListView(
                padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 24.w),
                children: [
                  if (session.state.busy) const LinearProgressIndicator(),
                  if (session.state.error != null)
                    PatientText(
                      session.state.error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        "كلمة المرور",
                        style: TextStyles.font19Weight700Black,
                      ),
                      SizedBox(width: 8.w),
                      InkWell(
                        onTap: () {
                          MagicRouter.pop();
                        },
                        child: SvgPicture.asset(
                          "assets/svgs/weui_arrow-filled (1).svg",
                          width: 13.5.w,
                          fit: BoxFit.contain,
                          height: 27.h,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 32.h),
                  CustomTextFormFeild(
                    controller: cubit.current,
                    secure: true,
                    upperText: 'كلمة المرور الحالية'.tr(context),
                    radius: 8.sp,
                    fillColor: AppColors.babyBlueColor,
                    starText: '',
                    textDirection: TextDirection.ltr,
                  ),
                  SizedBox(height: 17.h),
                  CustomTextFormFeild(
                    controller: cubit.password,
                    secure: true,
                    radius: 8.sp,
                    hint: "**********",
                    upperText: "كلمة المرور الجديدة",
                    fillColor: AppColors.babyBlueColor,
                    starText: "",
                    textDirection: TextDirection.ltr,
                  ),
                  SizedBox(height: 17.h),
                  CustomTextFormFeild(
                    controller: cubit.confirmation,
                    secure: true,
                    radius: 8.sp,
                    hint: "**********",
                    upperText: "تأكيد كلمة المرور الجديدة",
                    fillColor: AppColors.babyBlueColor,
                    starText: "",
                    textDirection: TextDirection.ltr,
                  ),
                  SizedBox(height: 32.h),
                  CustomButton(
                    text: "حفظ التعديلات",
                    onPressed: session.state.busy
                        ? null
                        : () async {
                            final ok = await session.run(() async {
                              await session.api
                                  .request('PUT', 'auth/password', {
                                    'current_password': cubit.current.text,
                                    'password': cubit.password.text,
                                    'password_confirmation':
                                        cubit.confirmation.text,
                                  });
                            });
                            if (ok && context.mounted) Navigator.pop(context);
                          },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
