import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_tokens.dart';

const splashBackground = AppColors.background;
const mascotAsset = 'assets/brand/errandly-mascot.png';

/// Once completed or bypassed, this gate never replays until a fresh launch.
class PublicIntroGate extends StatefulWidget {
  const PublicIntroGate({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<PublicIntroGate> createState() => _PublicIntroGateState();
}

class _PublicIntroGateState extends State<PublicIntroGate> {
  bool _finished = false;
  @override
  void initState() {
    super.initState();
    _finished = !widget.enabled;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.disableAnimationsOf(context)) {
      _finished = true;
    }
    if (_finished) return widget.child;
    return MascotSplash(
      onFinished: () {
        if (mounted) setState(() => _finished = true);
      },
    );
  }
}

class MascotSplash extends StatefulWidget {
  const MascotSplash({super.key, required this.onFinished});
  final VoidCallback onFinished;
  @override
  State<MascotSplash> createState() => _MascotSplashState();
}

class _MascotSplashState extends State<MascotSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    _motion =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) widget.onFinished();
          });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    // Count the two seconds after the original artwork is decoded.
    precacheImage(const AssetImage(mascotAsset), context).then((_) {
      if (mounted) _motion.forward();
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: splashBackground,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300, maxHeight: 360),
          child: AspectRatio(
            aspectRatio: 1,
            child: AnimatedBuilder(
              animation: _motion,
              builder: (context, _) => ErrandlyMascot(progress: _motion.value),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Independent layers clipped from the supplied 1254px PNG. All original
/// artwork, including the stationary wordmark, is rendered from that same asset.
class ErrandlyMascot extends StatelessWidget {
  const ErrandlyMascot({super.key, this.progress = 0});
  final double progress;
  static final _wordmark = Path()
    ..addRect(const Rect.fromLTWH(0, 898, 1254, 356));
  static final _shadow = Path()
    ..addRect(const Rect.fromLTWH(220, 831, 790, 67));
  static final _leftFoot = Path()
    ..moveTo(320, 690)
    ..lineTo(493, 656)
    ..lineTo(570, 660)
    ..lineTo(620, 710)
    ..lineTo(601, 898)
    ..lineTo(300, 898)
    ..close();
  static final _rightFoot = Path()
    ..moveTo(621, 656)
    ..lineTo(720, 638)
    ..lineTo(781, 690)
    ..lineTo(1000, 640)
    ..lineTo(1005, 898)
    ..lineTo(698, 898)
    ..lineTo(650, 763)
    ..close();
  static final _receipt = Path()
    ..moveTo(820, 100)
    ..lineTo(1180, 70)
    ..lineTo(1180, 575)
    ..lineTo(881, 575)
    ..lineTo(852, 473)
    ..lineTo(820, 365)
    ..close();
  static final _mascot = Path()..addRect(const Rect.fromLTWH(0, 0, 1254, 898));
  static const _eyeRects = [
    Rect.fromLTWH(601, 376, 68, 106),
    Rect.fromLTWH(730, 358, 68, 106),
  ];
  static final _eyes = Path()
    ..addOval(_eyeRects[0])
    ..addOval(_eyeRects[1]);
  static final _feet = Path.combine(PathOperation.union, _leftFoot, _rightFoot);
  static final _body = Path.combine(
    PathOperation.difference,
    Path.combine(PathOperation.difference, _mascot, _feet),
    Path.combine(PathOperation.union, _receipt, _shadow),
  );

  double pulse(double start, double end) {
    final t = ((progress - start) / (end - start)).clamp(0.0, 1.0);
    return math.sin(t * math.pi);
  }

  Widget layer(Path path) => ClipPath(
    clipper: _ArtworkClip(path),
    clipBehavior: Clip.hardEdge,
    child: Image.asset(
      mascotAsset,
      width: 1254,
      height: 1254,
      excludeFromSemantics: true,
    ),
  );
  Widget turn(Widget child, Offset pivot, double angle) => Transform.rotate(
    angle: angle,
    alignment: Alignment(pivot.dx / 627 - 1, pivot.dy / 627 - 1),
    child: child,
  );
  @override
  Widget build(BuildContext context) {
    final step = pulse(.08, .42), lift = pulse(.47, .87);
    final blink = pulse(.38, .48);
    return Semantics(
      label: 'Errandly',
      image: true,
      child: ExcludeSemantics(
        child: FittedBox(
          child: SizedBox(
            width: 1254,
            height: 1254,
            child: Stack(
              children: [
                layer(_wordmark),
                // Remove the feet from the stationary shadow to avoid ghost shoes.
                layer(Path.combine(PathOperation.difference, _shadow, _feet)),
                Transform.translate(
                  offset: Offset(8 * step, -18 * step),
                  child: Stack(
                    children: [
                      layer(_body),
                      turn(
                        layer(_leftFoot),
                        const Offset(530, 680),
                        -.07 * step,
                      ),
                      turn(
                        layer(_rightFoot),
                        const Offset(680, 658),
                        .10 * step,
                      ),
                      turn(
                        layer(_receipt),
                        const Offset(870, 525),
                        -.055 * lift,
                      ),
                      if (blink > .001) ...[
                        CustomPaint(
                          size: const Size(1254, 1254),
                          painter: _Eyelids(),
                        ),
                        for (final eye in _eyeRects)
                          Transform(
                            alignment: Alignment(
                              eye.center.dx / 627 - 1,
                              eye.center.dy / 627 - 1,
                            ),
                            transform: Matrix4.diagonal3Values(
                              1,
                              1 - .94 * blink,
                              1,
                            ),
                            child: layer(Path()..addOval(eye)),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArtworkClip extends CustomClipper<Path> {
  const _ArtworkClip(this.path);
  final Path path;
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(_ArtworkClip oldClipper) => oldClipper.path != path;
}

class _Eyelids extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    ErrandlyMascot._eyes,
    Paint()..color = const Color(0xFFFAF8F0),
  );
  @override
  bool shouldRepaint(_Eyelids oldDelegate) => false;
}
