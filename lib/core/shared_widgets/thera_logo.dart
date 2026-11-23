import 'package:flutter/material.dart';

/// Displays the original Laravel symbol without the surrounding transparent canvas.
class TheraLogo extends StatelessWidget {
  const TheraLogo({super.key, this.width, this.height});
  final double? width, height;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 465,
        height: 386,
        child: ClipRect(
          child: OverflowBox(
            alignment: const Alignment(0.013, -0.21),
            minWidth: 1672,
            maxWidth: 1672,
            minHeight: 941,
            maxHeight: 941,
            child: Image.asset(
              'assets/images/thera-logo.png',
              width: 1672,
              height: 941,
              fit: BoxFit.fill,
            ),
          ),
        ),
      ),
    ),
  );
}
