import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'responsive_breakpoints.dart';

/// Displays an adaptive modal surface:
/// - On phones (`width < 600dp`): opens a native rounded bottom sheet via
///   [showModalBottomSheet] with full keyboard inset & safe-area support.
/// - On tablets, laptops & desktops (`width >= 600dp`): opens a centered,
///   elevated rounded [Dialog] constrained to [maxDialogWidth] and
///   [maxHeightFactor] of the viewport height so sheets never stretch across
///   wide screens.
Future<T?> showAdaptiveModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxDialogWidth = 560.0,
  double maxHeightFactor = 0.86,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = false,
}) {
  final viewportSize = MediaQuery.sizeOf(context);
  final useDialog = viewportSize.width >= ResponsiveBreakpoints.phoneMax;

  if (!useDialog) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      useRootNavigator: useRootNavigator,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: builder,
    );
  }

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: isDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.52),
    useRootNavigator: useRootNavigator,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, __) {
      return _AdaptiveDialogFrame(
        maxWidth: maxDialogWidth,
        maxHeightFactor: maxHeightFactor,
        child: Builder(builder: builder),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _AdaptiveDialogFrame extends StatelessWidget {
  final double maxWidth;
  final double maxHeightFactor;
  final Widget child;

  const _AdaptiveDialogFrame({
    required this.maxWidth,
    required this.maxHeightFactor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isDark = AppTheme.isDarkMode(context);
    final availableHeight =
        math.max(240.0, media.size.height - media.viewInsets.bottom - 48.0);
    final maxHeight =
        math.min(availableHeight, media.size.height * maxHeightFactor);

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + media.viewInsets.bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          child: Material(
            color: AppTheme.surfaceColor(context),
            elevation: isDark ? 12 : 16,
            shadowColor: Colors.black.withValues(alpha: isDark ? 0.55 : 0.22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: AppTheme.borderColor(context),
                width: 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: MediaQuery.removeViewInsets(
              context: context,
              removeBottom: true,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Helper to compute an adaptive modal height that fits cleanly inside both
/// phone bottom sheets and centered desktop dialogs without overflowing.
double adaptiveModalHeight(
  BuildContext context, {
  double phoneFactor = 0.78,
  double maxDesktopHeight = 680.0,
}) {
  final size = MediaQuery.sizeOf(context);
  if (size.width >= ResponsiveBreakpoints.phoneMax) {
    return math.min(size.height * 0.80, maxDesktopHeight);
  }
  return size.height * phoneFactor;
}
