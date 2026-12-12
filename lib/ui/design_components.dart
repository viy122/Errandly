import 'package:flutter/material.dart';

import 'design_tokens.dart';

class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.onTap,
    this.padding = AppSpace.lg,
    this.color = AppColors.surface,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSize.radius),
      side: const BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: onTap == null
        ? Padding(padding: EdgeInsets.all(padding), child: child)
        : InkWell(
            onTap: onTap,
            child: Padding(padding: EdgeInsets.all(padding), child: child),
          ),
  );
}

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge(
    this.label, {
    super.key,
    this.icon,
    this.color = AppColors.sage,
    this.foreground = AppColors.ink,
  });
  final String label;
  final IconData? icon;
  final Color color, foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.sm,
      vertical: AppSpace.xs,
    ),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppSize.radiusSmall),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: AppSpace.xs),
        ],
        Flexible(
          child: Text(
            label,
            style: AppText.caption.copyWith(
              color: foreground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState(
    this.title,
    this.message, {
    super.key,
    this.icon = Icons.assignment_outlined,
    this.compact = false,
  });
  final String title, message;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) => AppSurface(
    child: Padding(
      padding: EdgeInsets.symmetric(
        vertical: compact ? AppSpace.xs : AppSpace.md,
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(AppSize.radiusMedium),
            ),
            child: Icon(icon, size: AppSize.icon, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.md),
          Text(title, textAlign: TextAlign.center, style: AppText.section),
          if (message.isNotEmpty) ...[
            const SizedBox(height: AppSpace.sm),
            Text(message, textAlign: TextAlign.center, style: AppText.caption),
          ],
        ],
      ),
    ),
  );
}

class ErrandlyWordmark extends StatelessWidget {
  const ErrandlyWordmark({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset(
        'assets/brand/errandly-symbol.png',
        width: 28,
        height: 28,
        excludeFromSemantics: true,
      ),
      const SizedBox(width: AppSpace.xs),
      const Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('errandly', style: AppText.title),
        ),
      ),
    ],
  );
}
