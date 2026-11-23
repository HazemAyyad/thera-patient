import '../../../../../core/services/patient_session.dart';
import '../../../../patient_account/account_forms.dart';
import '../../../../patient_account/settings.dart';
import '../../../../../core/localization/patient_strings.dart';
import 'package:dr_hakeem/core/routing/page_router.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart' show SvgPicture;

import '../../../../../core/shared_widgets/custom_no_colored_button.dart';
import '../../../../../core/shared_widgets/custom_text_form_feild.dart';
import '../../../../../core/theming/colors.dart';
import '../../../../../core/shared_widgets/dropDownButton.dart';
import '../../../../../core/theming/styles.dart';
import 'cubit.dart';
import 'state.dart';

class HealthInformationPage extends StatelessWidget {
  const HealthInformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<PatientSession>();
    return BlocProvider(
      create: (BuildContext context) =>
          HealthInformationCubit()
            ..restore(session.patient['health_information'] as Map? ?? {}),
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<HealthInformationCubit, HealthInformationState>(
            builder: (context, state) {
              final cubit = BlocProvider.of<HealthInformationCubit>(context);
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
                        "المعلومات الصحية",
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
                  Text(
                    "زمرة الدم",
                    textAlign: TextAlign.end,
                    style: TextStyles.font15Weight400FourthBlack,
                  ),
                  SizedBox(height: 8.h),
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
                  SizedBox(height: 32.h),
                  CustomNoColoredButton(
                    iconImage: "assets/svgs/humbleicons_fingerprint.svg",
                    hasImage: true,
                    text: "بصمة الأصبع",
                    onPressed: () {
                      MagicRouter.navigateTo(
                        PatientSettingsPage(api: session.api),
                      );
                    },
                  ),
                  SizedBox(height: 32.h),
                  CustomNoColoredButton(
                    iconImage: "assets/svgs/tabler_face-id.svg",
                    hasImage: true,
                    text: "بصمة الوجه",
                    onPressed: () async {
                      MagicRouter.navigateTo(
                        PatientSettingsPage(api: session.api),
                      );
                    },
                  ),
                  SizedBox(height: 32.h),
                  for (final field in <(String, TextEditingController)>[
                    ('الحساسيات التي أدخلتها بنفسك', cubit.allergies),
                    ('الأدوية الشخصية', cubit.medications),
                    ('التاريخ العائلي', cubit.familyHistory),
                    ('جهة اتصال الطوارئ', cubit.emergency),
                  ]) ...[
                    CustomTextFormFeild(
                      controller: field.$2,
                      upperText: field.$1.tr(context),
                      radius: 8,
                      fillColor: AppColors.babyBlueColor,
                    ),
                    SizedBox(height: 16.h),
                  ],
                  CustomButton(
                    text: "حفظ التعديلات",
                    onPressed: session.state.busy
                        ? null
                        : () => savePatientProfile(context, {
                            'health_information': {
                              ...(session.patient['health_information']
                                      as Map? ??
                                  {}),
                              'blood_group':
                                  cubit.selectedGenderBloodGroups ?? '',
                              'allergies': cubit.allergies.text.trim(),
                              'medications': cubit.medications.text.trim(),
                              'family_history': cubit.familyHistory.text.trim(),
                              'emergency_contact': cubit.emergency.text.trim(),
                            },
                          }),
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
