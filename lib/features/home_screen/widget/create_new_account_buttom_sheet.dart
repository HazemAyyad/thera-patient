import 'package:dr_hakeem/core/routing/page_router.dart';
import 'package:dr_hakeem/core/shared_widgets/custom_button.dart';
import 'package:dr_hakeem/core/theming/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/services/patient_session.dart';
import '../../patient_account/family.dart';

class CreateNewAccountButtomSheet extends StatelessWidget {
  const CreateNewAccountButtomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      width: 393.w,
      height: 176.h,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(10.sp),
      ),
      child: CustomButton(
        text: "إنشاء حساب جديد تابع",

        onPressed: () {
          final session = context.read<PatientSession>();
          Navigator.pop(context);
          MagicRouter.navigateTo(
            PatientFamilyPage(api: session.api),
            legacyLayout: false,
          );
        },
      ),
    );
  }
}
