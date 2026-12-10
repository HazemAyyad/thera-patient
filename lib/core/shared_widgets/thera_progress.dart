import 'package:flutter/material.dart';

import '../theming/app_tokens.dart';
import '../theming/colors.dart';

class TheraStepProgress extends StatelessWidget {
  const TheraStepProgress({
    super.key,
    required this.completedSteps,
    this.totalSteps = 3,
  });

  final int completedSteps;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (index) {
        return Expanded(
          child: Container(
            height: 5,
            margin: EdgeInsetsDirectional.only(
              end: index == totalSteps - 1 ? 0 : AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: index < completedSteps ? AppColors.cobalt : AppColors.line,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
        );
      }),
    );
  }
}
