import 'package:dr_hakeem/core/theming/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theming/styles.dart' show TextStyles;

class ContainerOfMedicineDetails extends StatelessWidget {
  const ContainerOfMedicineDetails({
    super.key,
    this.title = '',
    this.body = '',
    this.time,
    this.readOnly = false,
    this.onEdit,
    this.onDelete,
  });
  final String title, body;
  final String? time;
  final bool readOnly;
  final VoidCallback? onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.sp),
        color: AppColors.babyBlueColor,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 24.w,
          right: 16.w,
          top: 16.h,
          bottom: 16.h,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (!readOnly)
              Row(
                children: [
                  InkWell(
                    onTap: onEdit,
                    child: SvgPicture.asset(
                      "assets/svgs/tabler_edit.svg",
                      width: 28.w,
                      height: 28.w,
                      fit: BoxFit.contain,
                    ),
                  ),

                  SizedBox(width: 16.w),
                  InkWell(
                    onTap: onDelete,
                    child: SvgPicture.asset(
                      "assets/svgs/fluent_delete-12-regular.svg",
                      width: 28.w,
                      height: 28.w,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    title,
                    style: TextStyles.font14Weight700Black,
                    textAlign: TextAlign.end,
                  ),
                  SizedBox(height: 16.h),

                  Text(body, style: TextStyles.font13Weight400LightenGrey),
                  SizedBox(height: 16.h),
                  if (time != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Text(
                          time!,
                          style: TextStyles.font13Weight400LightenGrey,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          "موعد الدواء",
                          style: TextStyles.font13Weight700Black,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
