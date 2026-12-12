import 'package:flutter/material.dart';

import 'components.dart';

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
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: line)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D234D3D),
            blurRadius: 24,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 88,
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
                    primary: i == 2,
                    onTap: () => onNavigate(targets[i]),
                  ),
                ),
            ],
          ),
        ),
      ),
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
    required this.primary,
    required this.onTap,
  });
  final int target;
  final String label;
  final IconData icon;
  final bool selected, primary;
  final VoidCallback onTap;
  @override
  State<_NavDestination> createState() => _NavDestinationState();
}

class _NavDestinationState extends State<_NavDestination> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final active = widget.selected;
    return Semantics(
      key: ValueKey('nav-${widget.target}'),
      button: true,
      selected: active,
      label: widget.label,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (value) => setState(() => pressed = value),
          borderRadius: BorderRadius.circular(20),
          splashColor: lime.withValues(alpha: .25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSlide(
                offset: !reduced && widget.primary
                    ? const Offset(0, -.07)
                    : Offset.zero,
                duration: duration,
                child: AnimatedScale(
                  scale: reduced
                      ? 1
                      : pressed
                      ? .90
                      : active && !widget.primary
                      ? 1.08
                      : 1,
                  duration: duration,
                  curve: Curves.easeOutBack,
                  child: AnimatedContainer(
                    duration: duration,
                    width: widget.primary ? 56 : 44,
                    height: widget.primary ? 56 : 38,
                    decoration: BoxDecoration(
                      color: widget.primary
                          ? (active ? forest : lime)
                          : active
                          ? pale
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        widget.primary ? 19 : 14,
                      ),
                      border: widget.primary
                          ? Border.all(color: Colors.white, width: 4)
                          : null,
                      boxShadow: widget.primary
                          ? [
                              BoxShadow(
                                color: forest.withValues(
                                  alpha: pressed ? .06 : .15,
                                ),
                                blurRadius: pressed ? 5 : 14,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: AnimatedRotation(
                      turns: !reduced && pressed && widget.primary ? .035 : 0,
                      duration: duration,
                      child: Icon(
                        widget.icon,
                        size: widget.primary ? 27 : 22,
                        color: widget.primary && active
                            ? lime
                            : active || widget.primary
                            ? forest
                            : muted,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: widget.primary ? 0 : 4),
              AnimatedDefaultTextStyle(
                duration: duration,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 10,
                  height: 1.2,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? forest : muted,
                ),
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
