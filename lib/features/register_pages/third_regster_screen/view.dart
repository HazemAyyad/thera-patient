import '../../../core/shared_widgets/thera_logo.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/shared_widgets/custom_no_colored_button.dart';
import '../../../core/shared_widgets/dropDownButton.dart'
    show DropdownButtonWidget;
import '../../../core/theming/colors.dart' show AppColors;
import '../../../core/theming/styles.dart';
import 'cubit.dart';
import 'state.dart';
import '../../../core/services/patient_session.dart';
import '../../../core/localization/patient_strings.dart';

class ThirdRegsterScreenPage extends StatelessWidget {
  const ThirdRegsterScreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (BuildContext context) => ThirdRegsterScreenCubit(),
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<ThirdRegsterScreenCubit, ThirdRegsterScreenState>(
            builder: (context, state) {
              final cubit = BlocProvider.of<ThirdRegsterScreenCubit>(context);

              return ListView(
                padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 20.w),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Text(
                          "تخطي",
                          style: TextStyles.font16Weight400Green,
                        ),
                      ),
                      SizedBox(width: 70.w),
                      TheraLogo(width: 140.w, height: 82.h),
                    ],
                  ),

                  Padding(
                    padding: EdgeInsets.only(top: 10.h),
                    child: Text(
                      textAlign: TextAlign.end,
                      "إنشاء حساب جديد",
                      style: TextStyles.font20Weight700Black,
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Image.asset("assets/images/Group 34273 (3).png"),
                  SizedBox(height: 20.h),
                  Text(
                    "زمرة الدم",
                    textAlign: TextAlign.end,
                    style: TextStyles.font15Weight400FourthBlack,
                  ),
                  SizedBox(height: 10.h),
                  DropdownButtonWidget(
                    hint: "مثال: +O",
                    onChanged: cubit.onChangedBloodGroups,
                    items:
                        <String>[
                          "A+",
                          "A-",
                          "B+",
                          "B-",
                          "AB+",
                          "AB-",
                          "O+",
                          "O-",
                        ].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                    selectedGender: cubit.selectedGenderBloodGroups,
                  ),
                  SizedBox(height: 30.h),
                  CustomNoColoredButton(
                    iconImage: "assets/svgs/humbleicons_fingerprint.svg",
                    hasImage: true,
                    text: "بصمة الأصبع",
                    onPressed: () {
                      context
                              .read<PatientSession>()
                              .registration['enable_biometric'] =
                          true;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'سيتم طلب تأكيد البصمة بعد إنشاء الحساب'.tr(
                              context,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 30.h),
                  CustomNoColoredButton(
                    iconImage: "assets/svgs/tabler_face-id.svg",
                    hasImage: true,
                    text: "بصمة الوجه",
                    onPressed: () async {
                      context
                              .read<PatientSession>()
                              .registration['enable_biometric'] =
                          true;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'سيتم طلب تأكيد البصمة بعد إنشاء الحساب'.tr(
                              context,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 200.h),

                  CheckboxListTile(
                    value: cubit.terms,
                    onChanged: (value) => cubit.setTerms(value ?? false),
                    title: const PatientText(
                      'أوافق على إنشاء الحساب ومعالجة بياناتي لتقديم الخدمة الطبية',
                    ),
                  ),
                  BlocBuilder<PatientSession, PatientSessionState>(
                    builder: (context, sessionState) => Column(
                      children: [
                        if (sessionState.busy) const LinearProgressIndicator(),
                        if (sessionState.error != null)
                          PatientText(
                            sessionState.error!,
                            style: const TextStyle(color: AppColors.redColor),
                          ),
                        CustomButton(
                          text: 'إنشاء حساب جديد'.tr(context),
                          onPressed: !cubit.terms || sessionState.busy
                              ? null
                              : () async {
                                  final session = context
                                      .read<PatientSession>();
                                  session.registration.addAll({
                                    'blood_group':
                                        cubit.selectedGenderBloodGroups,
                                    'terms_accepted': cubit.terms,
                                  });
                                  if ((await session.register() ||
                                          session.state.data != null) &&
                                      context.mounted) {
                                    Navigator.of(
                                      context,
                                    ).popUntil((route) => route.isFirst);
                                  }
                                },
                        ),
                      ],
                    ),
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
