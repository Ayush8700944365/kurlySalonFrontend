import 'dart:math' as math;
import 'package:flutter/material.dart';

enum ScreenBreakpoint { compact, medium, expanded, desktop }

class Responsive {
  Responsive._(this.width, this.height);

  final double width;
  final double height;

  static Responsive of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Responsive._(size.width, size.height);
  }

  ScreenBreakpoint get breakpoint {
    if (width >= 1440) return ScreenBreakpoint.desktop;
    if (width >= 960) return ScreenBreakpoint.expanded;
    if (width >= 600) return ScreenBreakpoint.medium;
    return ScreenBreakpoint.compact;
  }

  bool get isCompact => breakpoint == ScreenBreakpoint.compact;
  bool get isMedium => breakpoint == ScreenBreakpoint.medium;
  bool get isExpanded => breakpoint == ScreenBreakpoint.expanded;
  bool get isDesktop => breakpoint == ScreenBreakpoint.desktop;
  bool get useNavigationRail => width >= 600;

  double get horizontalPadding {
    if (isDesktop) return 40;
    if (isExpanded) return 32;
    if (isMedium) return 24;
    return 16;
  }

  double get maxContentWidth {
    if (isDesktop) return 1520;
    if (isExpanded) return 1180;
    if (isMedium) return 860;
    return width;
  }

  int gridColumns({double minCardWidth = 310, int maxColumns = 4}) {
    final usable = math.max(
      math.min(width, maxContentWidth) - (horizontalPadding * 2),
      260,
    );
    return (usable / minCardWidth).floor().clamp(1, maxColumns);
  }
}

class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final resp = Responsive.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? resp.maxContentWidth,
        ),
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(horizontal: resp.horizontalPadding),
          child: child,
        ),
      ),
    );
  }
}
