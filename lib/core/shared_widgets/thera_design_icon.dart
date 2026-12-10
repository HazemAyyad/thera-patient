import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class TheraDesignIcon extends StatelessWidget {
  const TheraDesignIcon(
    this.name, {
    super.key,
    this.size = 20,
    this.color = const Color(0xff2354bd),
  });

  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/svgs/thera-design-$name.svg',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}
