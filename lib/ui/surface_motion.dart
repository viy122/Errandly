import 'package:flutter/material.dart';

/// Adds tactile feedback without owning gestures or changing child actions.
class SurfaceMotion extends StatefulWidget {
  const SurfaceMotion({super.key, required this.child});
  final Widget child;
  @override
  State<SurfaceMotion> createState() => _SurfaceMotionState();
}

class _SurfaceMotionState extends State<SurfaceMotion> {
  bool hovering = false, pressing = false;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return MouseRegion(
      onEnter: (_) => setState(() => hovering = true),
      onExit: (_) => setState(() {
        hovering = false;
        pressing = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => pressing = true),
        onPointerUp: (_) => setState(() => pressing = false),
        onPointerCancel: (_) => setState(() => pressing = false),
        child: AnimatedScale(
          scale: reduced
              ? 1
              : pressing
              ? .993
              : 1,
          duration: reduced ? Duration.zero : const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: AnimatedSlide(
            offset: reduced || !hovering || pressing
                ? Offset.zero
                : const Offset(0, -.006),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
