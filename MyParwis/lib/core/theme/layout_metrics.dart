import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Height of the visible floating navigation bar (66 bar + 12 breathing room).
const double floatingNavBarHeight = 78;

/// Minimum gap between the bar and the system gesture area.
const double floatingNavBottomMargin = 14;

/// Space the floating navigation bar occupies from the bottom of the screen.
///
/// Includes the device safe-area inset so content never hides behind the
/// gesture bar on phones with different bottom insets.
double floatingNavBottomInset(BuildContext context) {
  final safeBottom = MediaQuery.paddingOf(context).bottom;
  return math.max(safeBottom, floatingNavBottomMargin) + floatingNavBarHeight;
}

/// Bottom padding for a scroll view that sits under the floating navigation
/// bar. The extra [gap] keeps the last card fully visible with a little air.
double floatingNavScrollPadding(BuildContext context, {double gap = 20}) {
  return floatingNavBottomInset(context) + gap;
}
