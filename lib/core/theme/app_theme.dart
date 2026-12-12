import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
export 'app_palette.dart';
import 'app_palette.dart';

class AppTheme {
  static const String fontOutfit = 'Outfit';

  static TextTheme _buildTextTheme(Color mainColor, Color mutedColor) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: mainColor,
        letterSpacing: -0.5,
      ),
      displayMedium: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: mainColor,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: mainColor,
      ),
      titleMedium: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: mainColor,
      ),
      titleSmall: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: mainColor,
      ),
      // U2: Body at least 14 sp, secondary at least 12 sp
      bodyLarge: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: mainColor,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: mutedColor,
      ),
      bodySmall: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: mutedColor,
      ),
      labelLarge: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: mainColor,
      ),
      labelMedium: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: mutedColor,
      ),
      labelSmall: TextStyle(
        fontFamily: fontOutfit,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: mutedColor,
      ),
    );
  }

  static ThemeData _buildTheme(AppPalette palette, Brightness brightness) {
    final textTheme = _buildTextTheme(palette.text, palette.secondary);
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontOutfit,
      brightness: brightness,
      scaffoldBackgroundColor: palette.background,
      dividerColor: palette.border,
      textTheme: textTheme,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: palette.primary,
        onPrimary: palette.onPrimary,
        secondary: palette.secondary,
        onSecondary: palette.onPrimary,
        error: palette.error,
        onError: palette.onPrimary,
        surface: palette.card,
        onSurface: palette.text,
        outline: palette.border,
        outlineVariant: palette.borderStrong,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: palette.text),
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: palette.background,
          systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border, width: 1.2),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontOutfit,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontOutfit,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primary,
          side: BorderSide(color: palette.borderStrong, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontOutfit,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: fontOutfit,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.card,
        selectedColor: palette.primary,
        secondarySelectedColor: palette.primary,
        checkmarkColor: palette.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.text,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.onPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(palette.onPrimary),
        side: BorderSide(color: palette.borderStrong, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return palette.borderStrong;
        }),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.text,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(palette.elevated),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: palette.border),
            ),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
        textStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.text,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.primary,
        textColor: palette.text,
        subtitleTextStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.secondary,
          fontSize: 12,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: palette.text,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        elevation: 2,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.border,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: palette.elevated,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: palette.primary,
        headerForegroundColor: palette.onPrimary,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimary;
          }
          if (states.contains(WidgetState.disabled)) {
            return palette.secondary.withValues(alpha: 0.5);
          }
          return palette.text;
        }),
        todayBorder: BorderSide(color: palette.primary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: palette.elevated,
        dialBackgroundColor: palette.card,
        dialHandColor: palette.primary,
        dialTextColor: palette.text,
        hourMinuteColor: palette.card,
        hourMinuteTextColor: palette.text,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.primary;
            }
            return palette.card;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.onPrimary;
            }
            return palette.text;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: palette.borderStrong)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.elevated,
        modalBackgroundColor: palette.elevated,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.elevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border, width: 1.2),
        ),
        titleTextStyle: TextStyle(
          fontFamily: fontOutfit,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: palette.text,
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontOutfit,
          fontSize: 14,
          color: palette.secondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.card,
        contentTextStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.text,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: palette.primary,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: palette.border),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimary;
          }
          return palette.secondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return palette.inputFill;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return palette.borderStrong;
        }),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.primary,
        unselectedLabelColor: palette.secondary,
        indicatorColor: palette.primary,
        dividerColor: palette.border,
        labelStyle: const TextStyle(
          fontFamily: fontOutfit,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: fontOutfit,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      iconTheme: IconThemeData(
        color: palette.text,
        size: 24,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.primary,
        selectionColor: palette.primary.withValues(alpha: 0.25),
        selectionHandleColor: palette.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        prefixIconColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.focused) ? palette.primary : palette.secondary,
        ),
        suffixIconColor: palette.secondary,
        labelStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.secondary,
          fontSize: 14,
        ),
        floatingLabelStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.secondary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          fontFamily: fontOutfit,
          color: palette.hint,
          fontSize: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: palette.primary,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.error),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.card,
        elevation: 8,
        selectedItemColor: palette.primary,
        unselectedItemColor: palette.secondary,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
      ),
    );
  }

  static ThemeData get lightTheme => _buildTheme(AppPalette.light, Brightness.light);
  static ThemeData get darkTheme => _buildTheme(AppPalette.dark, Brightness.dark);
}
