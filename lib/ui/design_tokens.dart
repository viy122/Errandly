import 'package:flutter/material.dart';

/// Existing Login/Home palette, shared by every Errandly surface.
abstract final class AppColors {
  static const primary = Color(0xFF2D5A49);
  static const ink = Color(0xFF18362C);
  static const muted = Color(0xFF626B66);
  static const background = Color(0xFFFAF9F5);
  static const surface = Colors.white;
  static const sage = Color(0xFFE9F0E9);
  static const border = Color(0xFFDDE3DD);
  static const accent = Color(0xFFD8EF8C);
  static const honey = Color(0xFFFFEBC2);
  static const ochre = Color(0xFF794900);
  static const danger = Color(0xFFA0372D);
  static const amber = Color(0xFFF2B544);
}

abstract final class AppSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0;
}

abstract final class AppSize {
  static const radiusSmall = 8.0, radiusMedium = 12.0, radius = 16.0;
  static const iconSmall = 18.0, icon = 24.0, touchTarget = 48.0;
  static const onboardingWidth = 480.0;
  static const motion = Duration(milliseconds: 180);
}

abstract final class AppText {
  static const font = 'Poppins';
  static const heading = TextStyle(
    fontSize: 24,
    letterSpacing: -.55,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  static const title = TextStyle(
    fontSize: 18,
    letterSpacing: -.35,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  static const section = TextStyle(
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.muted,
  );
}

abstract final class AppMotion {
  static const curve = Curves.easeOutCubic;
  static Duration duration(BuildContext context, [int ms = 220]) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: ms);
  static AnimationStyle sheet(BuildContext context) => AnimationStyle(
    duration: duration(context, 300),
    reverseDuration: duration(context),
  );
}
