import 'package:flutter/material.dart';

import 'design_tokens.dart';

import '../state/errand_store.dart';
import 'components.dart';

/// The greeting and wallet summary belong to Home; other pages use this chrome.
class SectionPageHeader extends StatelessWidget {
  const SectionPageHeader({
    super.key,
    required this.title,
    required this.icon,
    required this.store,
    required this.onNotifications,
    this.onMessages,
    this.onBack,
    this.backLabel,
    this.onAction,
    this.actionIcon,
    this.actionLabel,
    this.usePageTheme = false,
  });
  final bool usePageTheme;
  final String title;
  final IconData icon;
  final ErrandStore store;
  final VoidCallback onNotifications;
  final VoidCallback? onMessages, onBack, onAction;
  final String? backLabel, actionLabel;
  final IconData? actionIcon;
  @override
  Widget build(BuildContext context) {
    final compactActions =
        usePageTheme && MediaQuery.textScalerOf(context).scale(20) > 28;
    final foreground = usePageTheme ? AppColors.ink : forest;
    return Container(
      key: const ValueKey('section-page-header'),
      height: usePageTheme ? null : 66,
      constraints: const BoxConstraints(minHeight: 66),
      padding: EdgeInsets.symmetric(
        horizontal: compactActions ? 8 : 12,
        vertical: usePageTheme ? 8 : 0,
      ),
      decoration: BoxDecoration(
        color: usePageTheme ? AppColors.background : canvas,
        border: const Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              tooltip: backLabel,
              onPressed: onBack,
              icon: Icon(Icons.arrow_back, color: foreground),
            )
          else if (!usePageTheme)
            Padding(
              padding: const EdgeInsets.only(left: 6, right: 10),
              child: Icon(icon, size: 23, color: foreground),
            ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: usePageTheme ? null : 1,
                overflow: usePageTheme
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: usePageTheme ? 18 : 20,
                  letterSpacing: -.4,
                  fontWeight: usePageTheme ? FontWeight.w600 : FontWeight.w800,
                ),
              ),
            ),
          ),
          if (compactActions)
            PopupMenuButton<int>(
              tooltip: 'Page actions',
              icon: Badge(
                isLabelVisible: store.hasUnreadAlerts,
                child: Icon(Icons.more_vert, color: foreground),
              ),
              onSelected: (value) {
                if (value == 0) onAction?.call();
                if (value == 1) onMessages?.call();
                if (value == 2) onNotifications();
              },
              itemBuilder: (_) => [
                if (onAction != null)
                  PopupMenuItem(value: 0, child: Text(actionLabel ?? 'Action')),
                if (onMessages != null)
                  const PopupMenuItem(value: 1, child: Text('Messages')),
                const PopupMenuItem(value: 2, child: Text('Notifications')),
              ],
            )
          else ...[
            if (onAction != null)
              IconButton(
                tooltip: actionLabel,
                onPressed: onAction,
                icon: Icon(actionIcon, color: foreground, size: 22),
              ),
            if (onMessages != null)
              IconButton(
                key: const ValueKey('nav-5'),
                tooltip: 'Messages',
                onPressed: onMessages,
                icon: Icon(
                  Icons.chat_bubble_outline,
                  color: foreground,
                  size: 22,
                ),
              ),
            IconButton(
              tooltip: 'Notifications',
              onPressed: onNotifications,
              icon: Badge(
                isLabelVisible: store.hasUnreadAlerts,
                child: Icon(
                  Icons.notifications_none,
                  color: foreground,
                  size: 23,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
