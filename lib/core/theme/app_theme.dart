import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: AppColors.primaryBlue,
    //color scheme
    colorScheme: const ColorScheme.light(
      primary: AppColors.primaryBlue,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.white,
      onPrimaryContainer: AppColors.primaryBlue,

      secondary: AppColors.green,
      tertiary: AppColors.yellow,

      surface: AppColors.background,
      onSurface: AppColors.primaryBlue,

      onError: AppColors.white,
      error: AppColors.red,

      outline: AppColors.lightGrey,
    ),

    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: Colors.transparent,
      indicatorShape: CircleBorder(),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
        (states) => IconThemeData(
          size: 35,
          color: states.contains(WidgetState.selected)
              ? AppColors.primaryBlue
              : AppColors.lightGrey,
        ),
      ),
    ),

    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      actionsPadding: EdgeInsets.symmetric(horizontal: 16),
      toolbarHeight: 68,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppTextStyles.pageTitle,
    ),

    textTheme: const TextTheme(
      titleLarge: AppTextStyles.pageTitle,
      titleMedium: AppTextStyles.elementTitle,
      headlineLarge: AppTextStyles.heading1,
      headlineMedium: AppTextStyles.heading2,
      labelLarge: AppTextStyles.button,
      bodyLarge: AppTextStyles.paragraph,
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: AppTextStyles.paragraph,
        alignment: Alignment.centerRight,
        foregroundColor: AppColors.primaryBlue,
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: AppTextStyles.button,
        padding: EdgeInsets.all(20.0),
        side: BorderSide(color: AppColors.primaryBlue, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26.0),
        ),
      ),
    ),

    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.primaryBlue,
        padding: EdgeInsets.all(8.0),
        backgroundColor: AppColors.white,
        shadowColor: AppColors.shadow,
        elevation: 1.0,
        iconSize: 26.0,
        shape: CircleBorder(),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        textStyle: AppTextStyles.button,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.white,
        padding: EdgeInsets.all(20.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26.0),
        )
      )
    ),

    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 2,

    ),

    dividerTheme: DividerThemeData(
      color: AppColors.lightGrey,
      indent: 16,
      endIndent: 16,
      thickness: 2,
      radius: BorderRadius.circular(16),
    ),

    inputDecorationTheme: InputDecorationTheme(
      hintStyle: TextStyle(color: AppColors.hintText),
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide(color: AppColors.lightGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide(color: AppColors.lightGrey),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide(color: AppColors.red),
      ),
      prefixIconColor: WidgetStateColor.resolveWith((states) {
        return states.contains(WidgetState.error) ? AppColors.red : AppColors.primaryBlue;
      })
    ),

    dialogTheme: DialogThemeData(
      titleTextStyle: AppTextStyles.elementTitle,
      contentTextStyle: AppTextStyles.paragraph.copyWith(color: AppColors.primaryBlue),
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
    ),

    popupMenuTheme: PopupMenuThemeData(
      position: PopupMenuPosition.under,
      menuPadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      labelTextStyle: WidgetStatePropertyAll(AppTextStyles.paragraph.copyWith(color: AppColors.primaryBlue)),
    ),

  );
}
