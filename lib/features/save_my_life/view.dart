import 'package:dr_hakeem/features/save_my_life/widgets/container_of_save_my_life.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

import '../../core/routing/page_router.dart' show MagicRouter;
import '../../core/theming/styles.dart';
import 'cubit.dart';
import '../../core/services/patient_session.dart';

class SaveMyLifePage extends StatelessWidget {
  const SaveMyLifePage({super.key, this.patient});
  final Map<String, dynamic>? patient;

  @override
  Widget build(BuildContext context) {
    final patient = this.patient ?? context.watch<PatientSession>().patient;
    final health = patient['health_information'] as Map? ?? {};
    final birth = DateTime.tryParse(patient['birth_date'] as String? ?? '');
    final today = DateTime.now();
    final age = birth == null
        ? null
        : today.year -
              birth.year -
              ((today.month < birth.month ||
                      (today.month == birth.month && today.day < birth.day))
                  ? 1
                  : 0);
    return BlocProvider(
      create: (BuildContext context) => SaveMyLifeCubit(),
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 24.w),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text("أنقذ حياتي", style: TextStyles.font18Weight700Black),
                  SizedBox(width: 8.w),
                  InkWell(
                    onTap: () {
                      MagicRouter.pop();
                    },
                    child: SvgPicture.asset(
                      "assets/svgs/weui_arrow-filled (1).svg",
                      width: 13.5.w,
                      height: 27.h,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24.h),
              Text(
                textAlign: TextAlign.end,
                patient['name'] as String? ?? '',
                style: TextStyles.font17Weight700Blue,
              ),
              SizedBox(height: 17.h),
              Text(
                textAlign: TextAlign.end,
                age == null ? 'العمر غير مسجل' : 'العمر: $age سنة',
                style: TextStyles.font13Weight700LightenGrey,
              ),
              SizedBox(height: 16.h),
              RichText(
                textAlign: TextAlign.end,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: health['blood_group'] as String? ?? 'غير مسجلة',
                      style: TextStyles.font13Weight700Red,
                    ),
                    TextSpan(
                      text: " :زمرة الدم",
                      style: TextStyles.font13Weight700LightenGrey,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              ContainerOfSaveMyLife(
                firstText: "امراض مزمنة",
                secondText: "لا توجد بيانات مدخلة",
                thirdText: "",
                hasThird: false,
              ),
              SizedBox(height: 16.h),
              ContainerOfSaveMyLife(
                firstText: "الأدوية الحالية",
                secondText: health['medications'] as String? ?? 'غير مسجلة',
                thirdText: "",
                hasThird: false,
              ),
              SizedBox(height: 16.h),
              ContainerOfSaveMyLife(
                firstText: "الحساسية",
                secondText: health['allergies'] as String? ?? 'غير مسجلة',
                thirdText: "",
                hasThird: false,
              ),
              SizedBox(height: 24.h),
              Text(
                textAlign: TextAlign.end,
                "جهات الاتصال في حالة الطوارئ",
                style: TextStyles.font17Weight700Blue,
              ),
              SizedBox(height: 16.h),
              ContainerOfSaveMyLife(
                firstText: "جهة اتصال الطوارئ",
                secondText:
                    health['emergency_contact'] as String? ?? 'غير مسجلة',
                thirdText: "",
                hasThird: false,
              ),
              SizedBox(height: 16.h),
              ContainerOfSaveMyLife(
                firstText: "إسم الشخص الثاني",
                secondText: "غير مسجلة",
                thirdText: "",
                hasThird: false,
              ),
              const Text(
                'بيانات أدخلها المريض وتحتاج تأكيدًا طبيًا. هذه الشاشة لا ترسل بلاغ إسعاف.',
                textAlign: TextAlign.end,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
