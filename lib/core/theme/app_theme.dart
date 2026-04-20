import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static const String _themeKey = 'theme_mode';
  static final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

  /// Initializes the theme from SharedPreferences.
  static Future<void> initTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final String? themeStr = prefs.getString(_themeKey);
    
    if (themeStr != null) {
      if (themeStr == 'dark') {
        themeNotifier.value = ThemeMode.dark;
      } else if (themeStr == 'light') {
        themeNotifier.value = ThemeMode.light;
      }
    }
    
    // Listen for changes and save to SharedPreferences
    themeNotifier.addListener(_saveTheme);
  }

  static Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    String themeStr = 'light';
    if (themeNotifier.value == ThemeMode.dark) themeStr = 'dark';
    
    await prefs.setString(_themeKey, themeStr);
  }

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
      indicatorShape: const CircleBorder(),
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
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16),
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
        padding: const EdgeInsets.all(20.0),
        side: const BorderSide(color: AppColors.primaryBlue, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26.0),
        ),
      ),
    ),

    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.primaryBlue,
        padding: const EdgeInsets.all(8.0),
        backgroundColor: AppColors.white,
        shadowColor: AppColors.shadow,
        elevation: 1.0,
        iconSize: 26.0,
        shape: const CircleBorder(),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        textStyle: AppTextStyles.button,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.white,
        padding: const EdgeInsets.all(20.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26.0),
        )
      )
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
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
      hintStyle: const TextStyle(color: AppColors.hintText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.red),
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

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: AppColors.primaryBlue,
    //color scheme
    colorScheme: ColorScheme.dark(
      primary: AppColors.primaryBlue,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.primaryBlue,
      onPrimaryContainer: AppColors.white,

      secondary: AppColors.green,
      tertiary: AppColors.yellow,

      surface: Colors.grey[900]!,
      onSurface: AppColors.white,

      onError: AppColors.white,
      error: AppColors.red,

      outline: AppColors.lightGrey,
    ),

    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: Colors.transparent,
      indicatorShape: const CircleBorder(),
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
      backgroundColor: Colors.transparent,
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16),
      toolbarHeight: 68,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppTextStyles.pageTitle,
    ),

    textTheme: TextTheme(
      titleLarge: AppTextStyles.pageTitle.copyWith(color: AppColors.white),
      titleMedium: AppTextStyles.elementTitle.copyWith(color: AppColors.white),
      headlineLarge: AppTextStyles.heading1.copyWith(color: AppColors.white),
      headlineMedium: AppTextStyles.heading2,
      labelLarge: AppTextStyles.button,
      bodyLarge: AppTextStyles.paragraph.copyWith(color: AppColors.primaryBlue),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: AppTextStyles.paragraph,
        alignment: Alignment.centerRight,
        foregroundColor: AppColors.white,
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: AppTextStyles.button.copyWith(color: AppColors.white),
        padding: const EdgeInsets.all(20.0),
        side: const BorderSide(color: AppColors.white, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26.0),
        ),
      ),
    ),

    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.primaryBlue,
        padding: const EdgeInsets.all(8.0),
        backgroundColor: AppColors.white,
        shadowColor: AppColors.shadow,
        elevation: 1.0,
        iconSize: 26.0,
        shape: const CircleBorder(),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        textStyle: AppTextStyles.button,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.white,
        padding: const EdgeInsets.all(20.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26.0),
        )
      )
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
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
      hintStyle: const TextStyle(color: AppColors.hintText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: AppColors.red),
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

