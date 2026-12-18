import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_status_colors.dart';
import 'app_text_styles.dart';

/// App-wide theme. Source of truth: `design-system/e-presensi/MASTER.md`.
class AppTheme {
  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.card,
    primaryContainer: AppColors.primarySoft,
    onPrimaryContainer: AppColors.onPrimarySoft,
    secondary: AppColors.ink,
    onSecondary: AppColors.card,
    secondaryContainer: AppColors.inkSoft,
    onSecondaryContainer: AppColors.ink,
    tertiary: AppColors.statusInfo,
    onTertiary: AppColors.card,
    tertiaryContainer: AppColors.statusInfoContainer,
    onTertiaryContainer: AppColors.onStatusInfoContainer,
    error: AppColors.statusError,
    onError: AppColors.card,
    errorContainer: AppColors.statusErrorContainer,
    onErrorContainer: AppColors.onStatusErrorContainer,
    surface: AppColors.card,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textMuted,
    surfaceContainerLowest: AppColors.card,
    surfaceContainerLow: AppColors.background,
    surfaceContainer: AppColors.surfaceMuted,
    surfaceContainerHigh: AppColors.surfaceMuted,
    surfaceContainerHighest: AppColors.border,
    outline: AppColors.outline,
    outlineVariant: AppColors.border,
    shadow: AppColors.black,
    scrim: AppColors.black,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.background,
    inversePrimary: AppColors.primarySoft,
    surfaceTint: AppColors.transparent,
  );

  /// For a primary button that is disabled because it is working: keeps the
  /// pressed brand tone, so "busy" never looks like "unavailable".
  static final ButtonStyle loadingButtonStyle = ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled) ? AppColors.primaryDark : null,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled) ? AppColors.card : null,
    ),
  );

  static ThemeData get lightTheme {
    const scheme = lightColorScheme;
    final textTheme = AppTextStyles.textTheme;

    final controlShape = RoundedRectangleBorder(
      borderRadius: AppRadius.control,
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.xl,
      vertical: AppSpacing.md,
    );
    const buttonMinSize = Size(64, AppSizes.buttonHeight);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: AppRadius.control,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final primaryButtonStyle = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.disabledFill;
        }
        if (states.contains(WidgetState.pressed)) {
          return AppColors.primaryDark;
        }
        return scheme.primary;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.textSecondary;
        }
        return scheme.onPrimary;
      }),
      overlayColor: WidgetStatePropertyAll(
        scheme.onPrimary.withValues(alpha: 0.08),
      ),
      elevation: const WidgetStatePropertyAll(0),
      minimumSize: const WidgetStatePropertyAll(buttonMinSize),
      padding: const WidgetStatePropertyAll(buttonPadding),
      shape: WidgetStatePropertyAll(controlShape),
      textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme.apply(
        bodyColor: scheme.onPrimary,
        displayColor: scheme.onPrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.border,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      extensions: const [AppStatusColors.light],
      // iOS/macOS use the native Cupertino transition, which also provides the
      // edge swipe-back gesture. Android keeps the brand slide-fade.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SlideFadePageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: _SlideFadePageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: _SlideFadePageTransitionsBuilder(),
          TargetPlatform.fuchsia: _SlideFadePageTransitionsBuilder(),
        },
      ),

      // App bar ---------------------------------------------------------------
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.lg,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(
          color: AppColors.ink,
          size: AppSizes.iconLg,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),

      // Icons -----------------------------------------------------------------
      iconTheme: const IconThemeData(
        color: AppColors.textMuted,
        size: AppSizes.iconLg,
      ),

      // Cards -----------------------------------------------------------------
      cardTheme: const CardThemeData(
        color: AppColors.card,
        surfaceTintColor: AppColors.transparent,
        shadowColor: AppColors.shadow,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      ),

      // Lists -----------------------------------------------------------------
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        minTileHeight: AppSizes.listTileMinHeight,
        minVerticalPadding: AppSpacing.md,
        horizontalTitleGap: AppSpacing.md,
        iconColor: AppColors.textMuted,
        textColor: AppColors.textPrimary,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textMuted,
        ),
        leadingAndTrailingTextStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.textMuted,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),

      // Buttons ---------------------------------------------------------------
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButtonStyle),
      filledButtonTheme: FilledButtonThemeData(style: primaryButtonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              disabledForegroundColor: AppColors.textSecondary,
              minimumSize: buttonMinSize,
              padding: buttonPadding,
              shape: controlShape,
              side: const BorderSide(color: AppColors.outline),
              textStyle: textTheme.labelLarge,
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.pressed)
                    ? AppColors.inkSoft
                    : AppColors.card,
              ),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          disabledForegroundColor: AppColors.textSecondary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size.square(AppSizes.minTouchTarget),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.card,
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.border),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.card
                : AppColors.textMuted,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.card,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
        ),
      ),

      // Forms -----------------------------------------------------------------
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + AppSpacing.xxs,
        ),
        border: inputBorder(AppColors.outline),
        enabledBorder: inputBorder(AppColors.outline),
        focusedBorder: inputBorder(AppColors.ink, AppSizes.focusBorderWidth),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(
          scheme.error,
          AppSizes.focusBorderWidth,
        ),
        disabledBorder: inputBorder(AppColors.border),
        labelStyle: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.ink,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: AppColors.textSecondary,
        ),
        helperStyle: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
        errorMaxLines: 3,
        helperMaxLines: 3,
        prefixIconColor: AppColors.textMuted,
        suffixIconColor: AppColors.textMuted,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.ink,
        selectionColor: AppColors.ink.withValues(alpha: 0.2),
        selectionHandleColor: AppColors.ink,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        side: const BorderSide(color: AppColors.outline, width: 1.5),
      ),

      // Navigation ------------------------------------------------------------
      navigationBarTheme: NavigationBarThemeData(
        height: AppSizes.bottomNavHeight,
        backgroundColor: AppColors.card,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        indicatorColor: AppColors.primarySoft,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: AppSizes.iconLg,
            color: selected ? AppColors.primary : AppColors.textMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? AppColors.primary : AppColors.textMuted,
          );
        }),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.card,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        selectedLabelStyle: textTheme.labelMedium,
        unselectedLabelStyle: textTheme.labelMedium,
        showUnselectedLabels: true,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primary,
        dividerColor: AppColors.border,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge,
      ),

      // Chips -----------------------------------------------------------------
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.primarySoft,
        disabledColor: AppColors.surfaceMuted,
        side: const BorderSide(color: AppColors.border),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.chip),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.onPrimarySoft,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        checkmarkColor: AppColors.primary,
      ),

      // Overlays --------------------------------------------------------------
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialog),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textMuted,
        ),
        barrierColor: AppColors.scrim,
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: AppColors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: AppColors.transparent,
        modalBackgroundColor: AppColors.card,
        modalBarrierColor: AppColors.scrim,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: AppColors.whiteDisabled,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppColors.card),
        actionTextColor: AppColors.primarySoft,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
        elevation: 0,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: AppColors.card),
      ),

      // Feedback --------------------------------------------------------------
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.border,
        circularTrackColor: AppColors.transparent,
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: AppColors.primary,
        textColor: AppColors.card,
        textStyle: textTheme.labelSmall,
      ),
    );
  }
}

class _SlideFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _SlideFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final transition = animation.drive(CurveTween(curve: Curves.easeOutCubic));

    return FadeTransition(
      opacity: transition,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.1),
          end: Offset.zero,
        ).animate(transition),
        child: child,
      ),
    );
  }
}
