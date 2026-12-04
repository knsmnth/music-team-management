import 'package:flutter/material.dart';
import 'responsive_breakpoints.dart';

/// Centers its child horizontally within [maxWidth] and optionally applies
/// breakpoint-aware horizontal page gutters so content remains readable and
/// visually balanced from 320px phones up to ultra-wide monitors.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  final bool applyAdaptiveHorizontalPadding;
  final AlignmentGeometry alignment;
  final bool expandHeight;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = ResponsiveBreakpoints.maxCanvasWidth,
    this.padding,
    this.applyAdaptiveHorizontalPadding = false,
    this.alignment = Alignment.topCenter,
    this.expandHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    );

    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    } else if (applyAdaptiveHorizontalPadding) {
      final gutter = context.responsive.pageGutter;
      content = Padding(
        padding: EdgeInsets.symmetric(horizontal: gutter),
        child: content,
      );
    }

    return Align(
      alignment: alignment,
      heightFactor: expandHeight ? null : 1.0,
      child: content,
    );
  }
}

/// Constraint-aware two-column layout that displays [primary] and [secondary]
/// side-by-side when available width meets [breakpoint], and stacks them
/// vertically on narrower viewports.
class ResponsiveTwoColumn extends StatelessWidget {
  final Widget primary;
  final Widget secondary;
  final double breakpoint;
  final int primaryFlex;
  final int secondaryFlex;
  final double? fixedSecondaryWidth;
  final double? fixedPrimaryWidth;
  final double horizontalGap;
  final double verticalGap;
  final bool secondaryFirstOnStacked;
  final CrossAxisAlignment rowCrossAxisAlignment;

  const ResponsiveTwoColumn({
    super.key,
    required this.primary,
    required this.secondary,
    this.breakpoint = ResponsiveBreakpoints.splitWide,
    this.primaryFlex = 6,
    this.secondaryFlex = 4,
    this.fixedPrimaryWidth,
    this.fixedSecondaryWidth,
    this.horizontalGap = 24.0,
    this.verticalGap = 20.0,
    this.secondaryFirstOnStacked = false,
    this.rowCrossAxisAlignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          final Widget leftWidget = fixedPrimaryWidth != null
              ? SizedBox(width: fixedPrimaryWidth, child: primary)
              : Expanded(flex: primaryFlex, child: primary);

          final Widget rightWidget = fixedSecondaryWidth != null
              ? SizedBox(width: fixedSecondaryWidth, child: secondary)
              : Expanded(flex: secondaryFlex, child: secondary);

          return Row(
            crossAxisAlignment: rowCrossAxisAlignment,
            children: [
              leftWidget,
              SizedBox(width: horizontalGap),
              rightWidget,
            ],
          );
        }

        final children = secondaryFirstOnStacked
            ? [secondary, SizedBox(height: verticalGap), primary]
            : [primary, SizedBox(height: verticalGap), secondary];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }
}

/// Non-scrollable multi-column card grid suitable inside a [SingleChildScrollView]
/// or [Column], where every row aligns cleanly without fixed aspect-ratio clipping.
class ResponsiveIntrinsicGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;
  final double horizontalSpacing;
  final double verticalSpacing;

  const ResponsiveIntrinsicGrid({
    super.key,
    required this.children,
    required this.columns,
    this.horizontalSpacing = 14.0,
    this.verticalSpacing = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    if (columns <= 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: verticalSpacing),
            children[i],
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < children.length; i += columns) {
      final rowChildren = <Widget>[];
      for (int c = 0; c < columns; c++) {
        if (c > 0) rowChildren.add(SizedBox(width: horizontalSpacing));
        final index = i + c;
        if (index < children.length) {
          rowChildren.add(Expanded(child: children[index]));
        } else {
          rowChildren.add(const Expanded(child: SizedBox.shrink()));
        }
      }
      if (rows.isNotEmpty) {
        rows.add(SizedBox(height: verticalSpacing));
      }
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rowChildren,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}
