import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 40;
}

abstract final class AppRadii {
  static const double small = 10;
  static const double medium = 14;
  static const double large = 19;
  static const double pill = 999;
}

abstract final class AppShadows {
  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x12243B72), blurRadius: 24, offset: Offset(0, 8)),
  ];
}
