import 'package:flutter/material.dart';

import 'components.dart';

/// The shared forest-green wallet surface; rings are purely decorative.
class WalletSurface extends StatelessWidget {
  const WalletSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(26),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x20254F40),
          blurRadius: 22,
          offset: Offset(0, 9),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [forest, Color(0xFF386853)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -38,
              top: -65,
              child: IgnorePointer(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: lime.withValues(alpha: .09),
                      width: 32,
                    ),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    ),
  );
}
