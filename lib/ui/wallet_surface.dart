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
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x20254F40),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [forest, Color(0xFF28624E)],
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
                      color: amber.withValues(alpha: .12),
                      width: 26,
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

class BalanceBanner extends StatelessWidget {
  const BalanceBanner({
    super.key,
    required this.value,
    this.onTap,
    this.expanded = false,
  });
  final String value;
  final VoidCallback? onTap;
  final bool expanded;
  @override
  Widget build(BuildContext context) => WalletSurface(
    padding: EdgeInsets.zero,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(expanded ? 20 : 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          color: amber,
                          size: 19,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Wallet balance',
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      value,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: expanded ? 32 : 27,
                        height: 1.22,
                        letterSpacing: -.6,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (expanded)
                      const Text(
                        'Errandly Coins',
                        style: TextStyle(
                          color: Color(0xFFD9EADC),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              if (onTap != null)
                const CircleAvatar(
                  radius: 17,
                  backgroundColor: Color(0x22FFFFFF),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
