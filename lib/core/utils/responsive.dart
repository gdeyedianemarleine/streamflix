import 'package:flutter/widgets.dart';

class Responsive {
  Responsive._();

  static const double mobileMax = 600;
  static const double tabletMax = 1024;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static double height(BuildContext context) => MediaQuery.sizeOf(context).height;

  static bool isMobile(BuildContext context) => width(context) < mobileMax;
  static bool isTablet(BuildContext context) =>
      width(context) >= mobileMax && width(context) < tabletMax;
  static bool isDesktop(BuildContext context) => width(context) >= tabletMax;

  static double horizontalPadding(BuildContext context) {
    final w = width(context);
    if (w >= tabletMax) return 40;
    if (w >= mobileMax) return 24;
    return 16;
  }

  static int gridCrossAxisCount(BuildContext context) {
    final w = width(context);
    if (w >= 1300) return 6;
    if (w >= tabletMax) return 5;
    if (w >= 760) return 4;
    if (w >= mobileMax) return 3;
    return 2;
  }

  static double posterCardWidth(BuildContext context) {
    final w = width(context);
    if (w >= tabletMax) return 172;
    if (w >= mobileMax) return 148;
    return 124;
  }

  static double heroHeight(BuildContext context) {
    final h = height(context);
    if (isDesktop(context)) return (h * 0.68).clamp(440.0, 620.0);
    if (isTablet(context)) return (h * 0.58).clamp(380.0, 540.0);
    return (h * 0.60).clamp(400.0, 520.0);
  }
}
