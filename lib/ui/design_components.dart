import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'mascot_splash.dart' show mascotAsset;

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
    ),
    elevation: onTap == null ? 0 : 1,
    shadowColor: const Color(0x302D5A49),
    surfaceTintColor: Colors.transparent,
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
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: compact ? 6 : 26, horizontal: 12),
    child: Column(
      children: [
        if (compact)
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.sage,
            child: Icon(icon, size: AppSize.icon, color: AppColors.primary),
          )
        else
          ExcludeSemantics(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.sage,
                  child: Icon(icon, size: 30, color: AppColors.primary),
                ),
                const Positioned(
                  right: 0,
                  top: 2,
                  child: CircleAvatar(
                    radius: 6,
                    backgroundColor: AppColors.amber,
                  ),
                ),
              ],
            ),
          ),
        SizedBox(height: compact ? 6 : 12),
        Text(title, textAlign: TextAlign.center, style: AppText.section),
        if (message.isNotEmpty) ...[
          const SizedBox(height: AppSpace.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(fontSize: 13),
          ),
        ],
      ],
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
        mascotAsset,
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

class CategoryMark extends StatelessWidget {
  const CategoryMark(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: AppColors.sage,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, color: AppColors.primary, size: 19),
  );
}

class StageBadge extends StatelessWidget {
  const StageBadge(this.label, {super.key, this.icon});
  final String label;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final colors = switch (label.toLowerCase()) {
      'posted' ||
      'pending' ||
      'verification pending' ||
      'awaiting payment' ||
      'awaiting confirmation' ||
      'urgent' => (AppColors.honey, AppColors.ochre),
      'expired' ||
      'cancelled' ||
      'failed' => (const Color(0xFFFCECE7), AppColors.danger),
      'completed' ||
      'verified user' ||
      'paid' => (const Color(0xFFDCF2E4), const Color(0xFF165739)),
      'accepted' ||
      'in progress' => (const Color(0xFFE0F0F0), const Color(0xFF15555B)),
      _ => (AppColors.sage, AppColors.ink),
    };
    return AppStatusBadge(
      label,
      icon: icon,
      color: colors.$1,
      foreground: colors.$2,
    );
  }
}
