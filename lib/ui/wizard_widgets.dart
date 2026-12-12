import 'package:flutter/material.dart';

import 'design_components.dart';
import 'design_tokens.dart';

/// Compact, accessible selection tile shared by wizard choice groups.
class WizardChoice extends StatelessWidget {
  const WizardChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.sage : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.radiusMedium),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSize.radiusMedium),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppSize.iconSmall, color: AppColors.primary),
                  const SizedBox(width: AppSpace.sm),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: AppText.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: AppSpace.xs),
                  const Icon(
                    Icons.check_circle,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class WizardReviewSection extends StatelessWidget {
  const WizardReviewSection({
    super.key,
    required this.title,
    required this.child,
    required this.onEdit,
  });
  final String title;
  final Widget child;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.md),
    child: AppSurface(
      padding: AppSpace.md,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.section)),
              TextButton(onPressed: onEdit, child: const Text('Edit')),
            ],
          ),
          child,
        ],
      ),
    ),
  );
}

class WizardInlineNotice extends StatelessWidget {
  const WizardInlineNotice({
    super.key,
    required this.message,
    this.onDismiss,
    this.icon = Icons.info_outline,
  });
  final String message;
  final VoidCallback? onDismiss;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.md),
    child: AppSurface(
      color: AppColors.sage,
      padding: AppSpace.md,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: AppSize.iconSmall,
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(child: Text(message, style: AppText.caption)),
          if (onDismiss != null)
            IconButton(
              tooltip: 'Dismiss draft notice',
              onPressed: onDismiss,
              icon: const Icon(Icons.close, size: AppSize.iconSmall),
            ),
        ],
      ),
    ),
  );
}
