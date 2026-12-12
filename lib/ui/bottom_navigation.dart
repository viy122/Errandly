import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_tokens.dart';

const _sage = AppColors.sage;
const _ink = AppColors.ink;
const _green = AppColors.primary;
const _muted = AppColors.muted;
const _labelStyle = TextStyle(
  inherit: false,
  fontFamily: 'Poppins',
  fontSize: 10,
  letterSpacing: -.2,
  height: 1.2,
  fontWeight: FontWeight.w600,
);

class ErrandlyBottomNavigation extends StatelessWidget {
  const ErrandlyBottomNavigation({
    super.key,
    required this.runnerMode,
    required this.selected,
    required this.onNavigate,
  });
  final bool runnerMode;
  final int selected;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final targets = [0, 1, runnerMode ? 5 : 2, 3, 4];
    final labels = [
      runnerMode ? 'Find Errands' : 'Home',
      'My Errands',
      runnerMode ? 'Messages' : 'Post',
      'Wallet',
      'Profile',
    ];
    final icons = [
      runnerMode ? Icons.explore_outlined : Icons.home_outlined,
      Icons.assignment_outlined,
      runnerMode ? Icons.chat_bubble_outline : Icons.add,
      Icons.account_balance_wallet_outlined,
      Icons.person_outline,
    ];
    // Reserve the raised button's full bounds in the Scaffold layout, rather
    // than painting outside the bar where it could overlap content or miss taps.
    final barTop = runnerMode
        ? 0.0
        : (MediaQuery.sizeOf(context).height < 450 ? 8.0 : 16.0);
    final labelTop = MediaQuery.sizeOf(context).height < 450 ? 46.0 : 62.0;
    return Stack(
      children: [
        Positioned.fill(
          top: barTop,
          child: const DecoratedBox(
            key: ValueKey('navigation-bar-surface'),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x0F18362C),
                  blurRadius: 12,
                  offset: Offset(0, -3),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, box) {
              final itemWidth = box.maxWidth / targets.length;
              var labelHeight = 12.0;
              for (final label in {...labels, 'Find Errands', 'Messages'}) {
                final painter = TextPainter(
                  text: TextSpan(text: label, style: _labelStyle),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout(maxWidth: math.max(1, itemWidth - 12));
                labelHeight = math.max(labelHeight, painter.height);
                painter.dispose();
              }
              return SizedBox(
                height: labelTop + labelHeight + 9,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < targets.length; i++)
                      Expanded(
                        child: _NavDestination(
                          key: ValueKey('destination-${targets[i]}'),
                          target: targets[i],
                          label: labels[i],
                          icon: icons[i],
                          selected: selected == targets[i],
                          post: targets[i] == 2,
                          labelTop: labelTop,
                          onTap: () => onNavigate(targets[i]),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NavDestination extends StatefulWidget {
  const _NavDestination({
    super.key,
    required this.target,
    required this.label,
    required this.icon,
    required this.selected,
    required this.post,
    required this.labelTop,
    required this.onTap,
  });
  final int target;
  final String label;
  final IconData icon;
  final bool selected, post;
  final double labelTop;
  final VoidCallback onTap;
  @override
  State<_NavDestination> createState() => _NavDestinationState();
}

class _NavDestinationState extends State<_NavDestination> {
  bool pressed = false;
  bool focused = false;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context, 190);
    final foreground = widget.selected ? _ink : _muted;
    return Semantics(
      key: ValueKey('nav-${widget.target}'),
      button: true,
      selected: widget.selected,
      label: widget.label,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          2,
          widget.post ? 2 : widget.labelTop - 36,
          2,
          2,
        ),
        child: Material(
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(14),
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => pressed = value),
            onFocusChange: (value) => setState(() => focused = value),
            borderRadius: BorderRadius.circular(16),
            focusColor: Colors.transparent,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            hoverColor: _sage,
            highlightColor: _sage,
            splashColor: _green.withValues(alpha: .12),
            child: DecoratedBox(
              key: ValueKey('nav-focus-${widget.target}'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: focused ? _green : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  SizedBox(height: widget.post ? 2 : 0),
                  AnimatedScale(
                    scale: pressed ? .94 : 1,
                    duration: duration,
                    curve: AppMotion.curve,
                    child: AnimatedContainer(
                      key: ValueKey('nav-icon-${widget.target}'),
                      curve: AppMotion.curve,
                      duration: duration,
                      width: widget.post ? widget.labelTop - 6 : 42,
                      height: widget.post ? widget.labelTop - 6 : 32,
                      decoration: BoxDecoration(
                        color: widget.post
                            ? _green
                            : widget.selected
                            ? _sage
                            : Colors.transparent,
                        shape: widget.post
                            ? BoxShape.circle
                            : BoxShape.rectangle,
                        borderRadius: widget.post
                            ? null
                            : BorderRadius.circular(14),
                        boxShadow: widget.post
                            ? const [
                                BoxShadow(
                                  color: Color(0x302D5A49),
                                  blurRadius: 9,
                                  offset: Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        widget.icon,
                        size: widget.post ? 28 : 22,
                        color: widget.post ? Colors.white : foreground,
                      ),
                    ),
                  ),
                  SizedBox(height: widget.post ? 2 : 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      style: _labelStyle.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
