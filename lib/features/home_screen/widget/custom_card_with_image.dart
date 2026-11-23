import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theming/styles.dart' show TextStyles;

class CustomCardWithImage extends StatelessWidget {
  const CustomCardWithImage({super.key, this.appointment});
  final Map<String, dynamic>? appointment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 20.w),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            "assets/images/Subtract (2).png",
            width: 440.w,
            fit: BoxFit.fill,
          ),
          Positioned(
            top: 10,
            right: 15,
            child: SvgPicture.asset(
              "assets/svgs/Group 10.svg",
              width: 30,
              height: 30,
            ),
          ),
          Positioned(
            top: 20,
            right: 30,
            left: 30.w,
            child: appointment == null
                ? Text(
                    'لا توجد مواعيد قادمة',
                    style: TextStyles.font14Weight400White,
                  )
                : Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${appointment!['doctor']['name']}',
                          style: TextStyles.font14Weight400White,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 25.w),
                      Flexible(
                        child: Text(
                          DateTime.parse(
                            appointment!['starts_at'] as String,
                          ).toLocal().toString().split(' ').first,
                          style: TextStyles.font14Weight400White,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 25.w),
                      Flexible(
                        child: Text(
                          '${appointment!['service_name']}',
                          style: TextStyles.font14Weight400White,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
          Positioned(
            bottom: 25.h,
            right: 75.w,
            left: 45.w,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  appointment == null
                      ? 'مواعيدي'
                      : DateTime.parse(
                          appointment!['starts_at'] as String,
                        ).toLocal().toString().substring(11, 16),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                SizedBox(height: 4),
                Text(
                  appointment?['facility']?['name'] as String? ??
                      'اضغط للاطلاع على المواعيد والحجز',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
