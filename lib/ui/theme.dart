import 'package:flutter/material.dart';

import 'components.dart';
import 'design_tokens.dart';

ThemeData requesterHomeTheme() => errandlyTheme();
ThemeData errandlyPageTheme() => errandlyTheme();
ThemeData loginTheme() => errandlyTheme();

ThemeData errandlyTheme({
  String fontFamily = AppText.font,
  Color primary = teal,
  Color foreground = ink,
  Color background = canvas,
}) {
  final base = ThemeData(
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      onPrimary: Colors.white,
      secondary: primary,
      secondaryContainer: AppColors.sage,
      onSecondaryContainer: foreground,
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: foreground,
      onSurfaceVariant: muted,
      outline: line,
      outlineVariant: line,
    ),
  );
  final text = base.textTheme.apply(
    bodyColor: foreground,
    displayColor: foreground,
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppSize.radius),
  );
  OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSize.radius),
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    textTheme: text.copyWith(
      bodyMedium: text.bodyMedium!.copyWith(
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w400,
      ),
      bodyLarge: text.bodyLarge!.copyWith(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
      ),
      headlineSmall: text.headlineSmall!.merge(AppText.heading),
      titleLarge: text.titleLarge!.merge(AppText.title),
      titleMedium: text.titleMedium!.merge(AppText.section),
      bodySmall: text.bodySmall!.merge(AppText.caption),
      labelLarge: text.labelLarge!.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: foreground,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: AppText.title.copyWith(fontFamily: fontFamily),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    splashColor: AppColors.primary.withValues(alpha: .12),
    highlightColor: AppColors.sage,
    focusColor: AppColors.primary.withValues(alpha: .14),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(4),
      radius: const Radius.circular(8),
      thumbColor: WidgetStatePropertyAll(primary.withValues(alpha: .4)),
      crossAxisMargin: 2,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, AppSize.touchTarget)),
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        foregroundColor: WidgetStatePropertyAll(foreground),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.sage
              : Colors.transparent,
        ),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSize.radiusMedium),
          ),
        ),
      ),
    ),
    dividerColor: line,
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: pale,
      borderRadius: const BorderRadius.all(Radius.circular(8)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: forest,
        borderRadius: BorderRadius.circular(10),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: forest,
      contentTextStyle: TextStyle(color: Colors.white, fontFamily: fontFamily),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radius),
      ),
    ),
    dividerTheme: const DividerThemeData(color: line, thickness: 1),
    iconTheme: IconThemeData(color: foreground),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, AppSize.touchTarget),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        shape: buttonShape,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, AppSize.touchTarget),
        foregroundColor: foreground,
        backgroundColor: Colors.white,
        side: const BorderSide(color: line),
        shape: buttonShape,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, AppSize.touchTarget),
        foregroundColor: primary,
        shape: buttonShape,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      errorMaxLines: 3,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(16),
      labelStyle: TextStyle(
        color: muted,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: TextStyle(
        color: primary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(
        color: muted,
        fontSize: 13,
        fontWeight: FontWeight.w400,
      ),
      prefixIconColor: muted,
      suffixIconColor: muted,
      border: inputBorder(line),
      enabledBorder: inputBorder(line),
      focusedBorder: inputBorder(primary, 2),
      errorBorder: inputBorder(base.colorScheme.error),
      focusedErrorBorder: inputBorder(base.colorScheme.error, 2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppColors.sage,
      checkmarkColor: forest,
      side: const BorderSide(color: line),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radius),
      ),
      labelStyle: TextStyle(
        color: foreground,
        fontFamily: fontFamily,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: TextStyle(
        color: forest,
        fontFamily: fontFamily,
        fontWeight: FontWeight.w600,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      side: const BorderSide(color: muted, width: 1.3),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? Colors.white : muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? primary : pale,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? primary : line,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radius),
        side: const BorderSide(color: line),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      textStyle: TextStyle(
        color: foreground,
        fontFamily: fontFamily,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radius),
        side: const BorderSide(color: line),
      ),
    ),
  );
}
