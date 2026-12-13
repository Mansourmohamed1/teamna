import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/theme/app_colors.dart';

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.mutedText,
    required this.icon,
    required this.disabled,
    required this.border,
    required this.divider,
    required this.inputBackground,
    required this.inputBorder,
    required this.hint,
    required this.selected,
    required this.selectedSurface,
    required this.inputSurface,
    required this.unselected,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.overlay,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color mutedText;
  final Color icon;
  final Color disabled;
  final Color border;
  final Color divider;
  final Color inputBackground;
  final Color inputBorder;
  final Color hint;
  final Color selected;
  final Color selectedSurface;
  final Color inputSurface;
  final Color unselected;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color overlay;
  final Color shimmerBase;
  final Color shimmerHighlight;

  @override
  AppSemanticColors copyWith({
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? card,
    Color? textPrimary,
    Color? textSecondary,
    Color? mutedText,
    Color? icon,
    Color? disabled,
    Color? border,
    Color? divider,
    Color? inputBackground,
    Color? inputBorder,
    Color? hint,
    Color? selected,
    Color? selectedSurface,
    Color? inputSurface,
    Color? unselected,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? overlay,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return AppSemanticColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      card: card ?? this.card,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      mutedText: mutedText ?? this.mutedText,
      icon: icon ?? this.icon,
      disabled: disabled ?? this.disabled,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      inputBackground: inputBackground ?? this.inputBackground,
      inputBorder: inputBorder ?? this.inputBorder,
      hint: hint ?? this.hint,
      selected: selected ?? this.selected,
      selectedSurface: selectedSurface ?? this.selectedSurface,
      inputSurface: inputSurface ?? this.inputSurface,
      unselected: unselected ?? this.unselected,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
      overlay: overlay ?? this.overlay,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  ThemeExtension<AppSemanticColors> lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) return this;
    Color lerpColor(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppSemanticColors(
      background: lerpColor(background, other.background),
      surface: lerpColor(surface, other.surface),
      elevatedSurface: lerpColor(elevatedSurface, other.elevatedSurface),
      card: lerpColor(card, other.card),
      textPrimary: lerpColor(textPrimary, other.textPrimary),
      textSecondary: lerpColor(textSecondary, other.textSecondary),
      mutedText: lerpColor(mutedText, other.mutedText),
      icon: lerpColor(icon, other.icon),
      disabled: lerpColor(disabled, other.disabled),
      border: lerpColor(border, other.border),
      divider: lerpColor(divider, other.divider),
      inputBackground: lerpColor(inputBackground, other.inputBackground),
      inputBorder: lerpColor(inputBorder, other.inputBorder),
      hint: lerpColor(hint, other.hint),
      selected: lerpColor(selected, other.selected),
      selectedSurface: lerpColor(selectedSurface, other.selectedSurface),
      inputSurface: lerpColor(inputSurface, other.inputSurface),
      unselected: lerpColor(unselected, other.unselected),
      success: lerpColor(success, other.success),
      warning: lerpColor(warning, other.warning),
      error: lerpColor(error, other.error),
      info: lerpColor(info, other.info),
      overlay: lerpColor(overlay, other.overlay),
      shimmerBase: lerpColor(shimmerBase, other.shimmerBase),
      shimmerHighlight: lerpColor(shimmerHighlight, other.shimmerHighlight),
    );
  }
}

extension AppSemanticColorsContext on BuildContext {
  AppSemanticColors get appColors =>
      Theme.of(this).extension<AppSemanticColors>()!;
}

class AppTheme {
  AppTheme._();

  static const lightScaffold = Color(0xFFFBF0E6);
  static const darkScaffold = Color(0xFF171321);

  static const _lightSemantic = AppSemanticColors(
    background: lightScaffold,
    surface: Color(0xFFFFFFFF),
    elevatedSurface: Color(0xFFFFFCF8),
    card: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF2D1B55),
    textSecondary: Color(0xFF6E6584),
    mutedText: Color(0xFF8A8493),
    icon: Color(0xFF66707A),
    disabled: Color(0xFFA7AEC1),
    border: Color(0xFFE9EBED),
    divider: Color(0xFFE9EBED),
    inputBackground: Color(0xFFFFFFFF),
    inputBorder: Color(0xFFDDE0E4),
    hint: Color(0xFF8A8493),
    selected: AppColors.primaryColor,
    selectedSurface: Color(0xFFEFEAFB),
    inputSurface: Color(0xFFFFFFFF),
    unselected: Color(0xFF66707A),
    success: AppColors.greenColor,
    warning: AppColors.orangeColor,
    error: AppColors.redColor,
    info: Color(0xFF5277C6),
    overlay: Color(0x66000000),
    shimmerBase: Color(0xFFEDE9F5),
    shimmerHighlight: Color(0xFFF8F6FC),
  );

  static const _darkSemantic = AppSemanticColors(
    background: darkScaffold,
    surface: Color(0xFF211B30),
    elevatedSurface: Color(0xFF2B2340),
    card: Color(0xFF211B30),
    textPrimary: Color(0xFFF5F0FF),
    textSecondary: Color(0xFFB9ADC9),
    mutedText: Color(0xFF857895),
    icon: Color(0xFFC5AEF3),
    disabled: Color(0xFF71677F),
    border: Color(0xFF382D50),
    divider: Color(0xFF382D50),
    inputBackground: Color(0xFF211B30),
    inputBorder: Color(0xFF382D50),
    inputSurface: Color(0xFF211B30),
    hint: Color(0xFF857895),
    selected: Color(0xFFA98AE8),
    selectedSurface: Color(0xFF382D50),
    unselected: Color(0xFFB5ADBF),
    success: Color(0xFF66C3AA),
    warning: Color(0xFFFFA95C),
    error: Color(0xFFFF8580),
    info: Color(0xFF91ADFF),
    overlay: Color(0x99000000),
    shimmerBase: Color(0xFF211B30),
    shimmerHighlight: Color(0xFF382D50),
  );

  static ThemeData get light => _buildTheme(Brightness.light, _lightSemantic);
  static ThemeData get dark => _buildTheme(Brightness.dark, _darkSemantic);

  static ShimmerEffect shimmerEffect(BuildContext context) {
    final semantic = context.appColors;
    return ShimmerEffect(
      baseColor: semantic.shimmerBase,
      highlightColor: semantic.shimmerHighlight,
    );
  }

  static ThemeData _buildTheme(
    Brightness brightness,
    AppSemanticColors semantic,
  ) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? const Color(0xFF5B3AA8) : AppColors.primaryColor,
      onPrimary: Colors.white,
      secondary: isDark ? const Color(0xFFA98AE8) : AppColors.purple500,
      onSecondary: Colors.white,
      error: semantic.error,
      onError: Colors.white,
      surface: semantic.surface,
      onSurface: semantic.textPrimary,
      outline: semantic.border,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Poppins',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: semantic.background,
      canvasColor: semantic.surface,
      cardColor: semantic.card,
      dividerColor: semantic.divider,
      disabledColor: semantic.disabled,
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<dynamic>>[semantic],
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: semantic.textPrimary,
        displayColor: semantic.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: semantic.background,
        foregroundColor: semantic.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: semantic.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: semantic.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: semantic.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: semantic.elevatedSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: semantic.elevatedSurface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: semantic.overlay,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark
            ? const Color(0xFFF4F0FA)
            : const Color(0xFF2D1B55),
        contentTextStyle: TextStyle(
          color: isDark ? const Color(0xFF17131F) : Colors.white,
          fontFamily: 'Poppins',
        ),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: semantic.inputBackground,
        hintStyle: TextStyle(color: semantic.hint),
        labelStyle: TextStyle(color: semantic.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: semantic.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: semantic.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: semantic.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: semantic.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colorScheme.primary),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: semantic.surface,
        selectedColor: semantic.selected.withValues(alpha: 0.16),
        side: BorderSide(color: semantic.border),
        labelStyle: TextStyle(color: semantic.textPrimary),
        secondarySelectedColor: semantic.selected.withValues(alpha: 0.16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : semantic.unselected,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colorScheme.primary
              : semantic.disabled,
        ),
      ),
      iconTheme: IconThemeData(color: semantic.textPrimary),
    );
  }
}
