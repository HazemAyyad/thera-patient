import 'package:flutter/material.dart';
import '../theming/colors.dart';

/// Uses the same border, corner radius and gradient as Hakeem profile settings.
class PatientPanel extends StatelessWidget {
  const PatientPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 6),
    padding: const EdgeInsets.all(1),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      gradient: const RadialGradient(
        colors: [AppColors.blueColor, AppColors.greenColor],
        radius: 1.5,
      ),
    ),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: child,
    ),
  );
}
