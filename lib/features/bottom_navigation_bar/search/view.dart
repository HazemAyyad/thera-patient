import '../../../core/services/patient_session.dart';
import '../../doctor_details/view.dart';
import 'package:dr_hakeem/core/routing/page_router.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_text_form_feild.dart';
import 'package:dr_hakeem/features/bottom_navigation_bar/search/widgets/name_and_image_of_doctor.dart';
import 'package:dr_hakeem/features/doctor/view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/shared_widgets/custom_button_with_radial_gradiant.dart';
import '../../../core/shared_widgets/custom_no_color_with_icon_in_end.dart';
import '../../../core/shared_widgets/dropDownButton.dart';
import '../../../core/theming/colors.dart' show AppColors;
import '../../../core/theming/styles.dart';
import 'cubit.dart';
import 'state.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.read<PatientSession>();
    return BlocProvider(
      create: (BuildContext context) => SearchCubit()..load(session.api),
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<SearchCubit, SearchState>(
            builder: (context, state) {
              final cubit = BlocProvider.of<SearchCubit>(context);
              Widget doctorCard(int index) {
                if (index >= cubit.services.length) {
                  return SizedBox(width: 164.w, height: 184.h);
                }
                final service = cubit.services[index] as Map;
                final doctor = service['doctor'] as Map;
                final group = cubit.services
                    .where((row) => row['doctor']['id'] == doctor['id'])
                    .map((row) => Map<String, dynamic>.from(row as Map))
                    .toList();
                return InkWell(
                  onTap: () => MagicRouter.navigateTo(
                    DoctorDetailsPage(services: group),
                  ),
                  child: NameAndImageOfDoctor(
                    textName: doctor['name'] as String,
                    textSpecialty:
                        doctor['professional_title'] as String? ?? '',
                    portrait: Container(
                      width: 164.w,
                      height: 184.h,
                      color: AppColors.babyBlueColor,
                      child: const Icon(
                        Icons.person_outline,
                        size: 64,
                        color: AppColors.blueColor,
                      ),
                    ),
                  ),
                );
              }

              return ListView(
                padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 20.w),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 108.w,
                        height: 32.h,
                        child: DropdownButtonWidget(
                          //   dropdownColor: AppColors.babyBlueColor,
                          radius: 24.sp,
                          hint: "كل المدن",
                          items: cubit.cities.map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: cubit.onChanged,
                          selectedGender: cubit.selectedGender,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Text(
                        "تبحث في",
                        style: TextStyles.font13Weight400LightenGrey,
                      ),
                    ],
                  ),
                  if (cubit.busy) const LinearProgressIndicator(),
                  if (cubit.error != null)
                    Text(
                      cubit.error!,
                      style: const TextStyle(color: AppColors.redColor),
                    ),
                  SizedBox(height: 15.h),
                  CustomTextFormFeild(
                    controller: cubit.search,
                    onFieldSubmitted: (_) => cubit.load(session.api),
                    // width: 345.w,
                    // height:48.h ,
                    hint: "أبحث عن الخدمة المناسبة لك",
                    fillColor: AppColors.whiteColor,
                    suffixIcon: Padding(
                      padding: EdgeInsets.all(8.0.sp),
                      child: SvgPicture.asset("assets/svgs/Group 34955.svg"),
                    ),
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(8.0.sp),
                      child: SvgPicture.asset(
                        "assets/svgs/maki_doctor.svg",
                        width: 24,
                        height: 24,
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      CustomNoColorWithIconInEnd(
                        text: "طبيب",
                        onPressed: () {},
                        hasImage: true,

                        iconImage: "assets/svgs/Group 00.svg",
                      ),
                      SizedBox(width: 20.w),
                      CustomButtonWithRadialGradiant(
                        text: "الكل",
                        onPressed: () {},
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      CustomNoColorWithIconInEnd(
                        text: "مختبر طبي",
                        onPressed: () {},
                        hasImage: true,
                        iconImage: "assets/svgs/Group 34957.svg",
                      ),
                      SizedBox(width: 20),
                      CustomNoColorWithIconInEnd(
                        text: "صيدلية",
                        onPressed: () {},
                        hasImage: true,
                        iconImage: "assets/svgs/Group 34957 (1).svg",
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      InkWell(
                        onTap: () {
                          MagicRouter.navigateTo(DoctorPage());
                        },
                        child: Text(
                          "عرض الكل",
                          style: TextStyles.font11Weight400LightenGrey,
                        ),
                      ),
                      Text(
                        "أفضل الأطباء",
                        style: TextStyles.font15Weight700Black,
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      Expanded(child: doctorCard(0)),
                      SizedBox(width: 20.w),
                      Expanded(child: doctorCard(1)),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'خدمات الصيدليات غير مفعّلة حاليًا',
                              ),
                            ),
                          );
                        },
                        child: Text(
                          "عرض الكل",
                          style: TextStyles.font11Weight400LightenGrey,
                        ),
                      ),
                      Text(
                        "أفضل الصيدليات",
                        style: TextStyles.font15Weight700Black,
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  SizedBox(
                    height: 80.h,
                    child: Center(
                      child: Text(
                        'خدمات الصيدليات غير مفعّلة حاليًا',
                        style: TextStyles.font13Weight400LightenGrey,
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'خدمات المختبرات غير مفعّلة حاليًا',
                              ),
                            ),
                          );
                        },
                        child: Text(
                          "عرض الكل",
                          style: TextStyles.font11Weight400LightenGrey,
                        ),
                      ),
                      Text(
                        "أفضل المختبرات",
                        style: TextStyles.font15Weight700Black,
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  SizedBox(
                    height: 80.h,
                    child: Center(
                      child: Text(
                        'خدمات المختبرات غير مفعّلة حاليًا',
                        style: TextStyles.font13Weight400LightenGrey,
                      ),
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
