import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Constrain the Navigator and its overlays, so every web route uses the same
/// phone layout even when the physical browser viewport is much wider.
class WebAppViewport extends StatelessWidget {
  const WebAppViewport({super.key, required this.child});
  final Widget child;

  static const maxWidth = 420.0;
  static const background = Color(0xFFF0F1ED);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(math.min(maxWidth, box.maxWidth), box.maxHeight);
      return ColoredBox(
        color: background,
        child: Center(
          child: SizedBox(
            key: const ValueKey('app-viewport'),
            width: size.width,
            height: size.height,
            child: ClipRect(
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(size: size),
                child: child,
              ),
            ),
          ),
        ),
      );
    },
  );
}
