import '../../../../../core/services/patient_session.dart';
import '../../../../patient_account/account_forms.dart';
import '../../../../../core/localization/patient_strings.dart';
import 'package:birth_picker/birth_picker.dart';
import 'package:dr_hakeem/core/shared_widgets/dropDownButton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/routing/page_router.dart' show MagicRouter;
import '../../../../../core/shared_widgets/custom_button.dart';
import '../../../../../core/shared_widgets/custom_text_form_feild.dart'
    show CustomTextFormFeild;
import '../../../../../core/theming/colors.dart';
import '../../../../../core/theming/styles.dart' show TextStyles;
import 'cubit.dart';
import 'state.dart';

class SocialInformationPage extends StatelessWidget {
  const SocialInformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<PatientSession>();
    return BlocProvider(
      create: (BuildContext context) =>
          SocialInformationCubit()..restore(session.patient),
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<SocialInformationCubit, SocialInformationState>(
            builder: (context, state) {
              final cubit = BlocProvider.of<SocialInformationCubit>(context);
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
                        "المعلومات الأجتماعية",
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
                    textAlign: TextAlign.end,
                    "تاريخ الميلاد",
                    style: TextStyles.font15Weight400FourthBlack,
                  ),
                  SizedBox(height: 8.h),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.babyBlueColor,
                        border: Border.all(color: AppColors.babyBlueColor),
                      ),
                      child: BirthPicker(
                        textStyle: TextStyles.font15Weight400LightenGrey,
                        initialDate: cubit.birthDate,
                        icon: SvgPicture.asset("assets/svgs/uil_calender.svg"),
                        onChanged: (dateTime) {
                          cubit.birthDate = dateTime;
                        },
                      ),
                    ),
                  ),

                  SizedBox(height: 16.h),
                  Text(
                    textAlign: TextAlign.end,
                    "الجنس",
                    style: TextStyles.font15Weight400FourthBlack,
                  ),
                  SizedBox(height: 8.h),
                  DropdownButtonWidget(
                    selectedGender: cubit.selectedGender,
                    onChanged: cubit.onChanged,
                    hint: "أنثي",
                    items: <String>["أنثي", "ذكر"].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: 16.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        "البلدة/المنطقة",
                        style: TextStyles.font15Weight400FourthBlack,
                      ),
                      SizedBox(width: 120.w),
                      Text(
                        "المحافظة",
                        style: TextStyles.font15Weight400FourthBlack,
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextFormFeild(
                          controller: cubit.town,
                          radius: 8.sp,
                          fillColor: AppColors.babyBlueColor,

                          hint: "مثال: نابلس",
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: DropdownButtonWidget(
                          width: 165.w,
                          height: 48.h,
                          selectedGender: cubit.selectedGenderGovernorate,
                          onChanged: cubit.onChangedGovernorate,
                          hint: "نابلس",
                          items: <String>["نابلس", "غزة", "رفح"].map((
                            String value,
                          ) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),

                  CustomTextFormFeild(
                    controller: cubit.address,
                    upperText: "العنوان",
                    radius: 8.sp,
                    fillColor: AppColors.babyBlueColor,
                    starText: "",

                    hint: "مثال: نابلس..",
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    textAlign: TextAlign.end,
                    "الحالة الاجتماعية",
                    style: TextStyles.font15Weight400FourthBlack,
                  ),
                  SizedBox(height: 5.h),
                  DropdownButtonWidget(
                    // dropdownColor: AppColors.babyBlueColor,
                    onChanged: cubit.onChangedSocialState,
                    hint: "أعزب",
                    selectedGender: cubit.selectedGenderSocialState,

                    items: <String>["أعزب", "متزوج", "أرمل"].map((
                      String value,
                    ) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                  CustomTextFormFeild(
                    controller: cubit.phone,
                    isReadOnly: true,
                    starText: "",
                    upperText: "رقم هاتف محمول",
                    radius: 8.sp,
                    fillColor: AppColors.babyBlueColor,

                    hint: "مثال: 12457895102 966+",
                  ),
                  CustomTextFormFeild(
                    controller: cubit.alternativePhone,
                    starText: "",
                    upperText: "رقم هاتف بديل",
                    radius: 8.sp,
                    fillColor: AppColors.babyBlueColor,

                    hint: "مثال: 1236547890 966+",
                  ),
                  SizedBox(height: 20.h),
                  CustomButton(
                    text: "حفظ التعديلات",
                    onPressed: session.state.busy
                        ? null
                        : () => savePatientProfile(context, {
                            'birth_date': cubit.birthDate
                                ?.toIso8601String()
                                .split('T')
                                .first,
                            'gender': cubit.selectedGender == 'ذكر'
                                ? 'male'
                                : cubit.selectedGender == null
                                ? 'unspecified'
                                : 'female',
                            'address': cubit.address.text.trim(),
                            'personal_information': {
                              'governorate': cubit.selectedGenderGovernorate,
                              'town': cubit.town.text.trim(),
                              'marital_status': cubit.selectedGenderSocialState,
                              'alternative_phone': cubit.alternativePhone.text
                                  .trim(),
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
