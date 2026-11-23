import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/shared_widgets/custom_button_with_radial_gradiant.dart';
import '../../../core/theming/colors.dart';
import '../../../core/theming/styles.dart';
import '../../../core/localization/patient_strings.dart';

class ChooseSuitableDate extends StatelessWidget {
  const ChooseSuitableDate({super.key, this.date, this.slots = const []});
  final DateTime? date;
  final List<String> slots;
  @override
  Widget build(BuildContext context) => Dialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.sp)),
    insetPadding: EdgeInsets.all(24.sp),
    child: SizedBox(
      width: 345.w,
      height: 337.h,
      child: Padding(
        padding: EdgeInsets.all(24.sp),
        child: Column(
          children: [
            PatientText(
              'أختر الوقت المناسب',
              style: TextStyles.font17Weight700Black,
            ),
            SizedBox(height: 24.h),
            if (slots.isEmpty)
              const PatientText('لا يوجد وقت متاح في هذا اليوم'),
            Expanded(
              child: ListView.separated(
                itemCount: slots.length,
                separatorBuilder: (_, index) => SizedBox(height: 16.h),
                itemBuilder: (context, index) => Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.sp),
                    color: AppColors.babyBlueColor,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(width: 9.w),
                      CustomButtonWithRadialGradiant(
                        text: 'حجز'.tr(context),
                        width: 54.w,
                        height: 32.h,
                        texstStyle: TextStyles.font14Weight400White,
                        radius: 24.sp,
                        onPressed: () => Navigator.pop(context, slots[index]),
                      ),
                      Text(
                        slots[index],
                        style: TextStyles.font12Weight400FourthBlack,
                      ),
                      Text(
                        date?.toIso8601String().split('T').first ?? '',
                        style: TextStyles.font14Weight700Black,
                      ),
                      SizedBox(width: 9.w),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
