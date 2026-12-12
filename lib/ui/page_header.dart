import 'package:flutter/material.dart';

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
  });
  final String title;
  final IconData icon;
  final ErrandStore store;
  final VoidCallback onNotifications;
  final VoidCallback? onMessages, onBack, onAction;
  final String? backLabel, actionLabel;
  final IconData? actionIcon;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('section-page-header'),
    height: 66,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: const BoxDecoration(
      color: canvas,
      border: Border(bottom: BorderSide(color: line)),
    ),
    child: Row(
      children: [
        if (onBack != null)
          IconButton(
            tooltip: backLabel,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, color: forest),
          )
        else
          Padding(
            padding: const EdgeInsets.only(left: 6, right: 10),
            child: Icon(icon, size: 23, color: forest),
          ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 20,
                letterSpacing: -.4,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        if (onAction != null)
          IconButton(
            tooltip: actionLabel,
            onPressed: onAction,
            icon: Icon(actionIcon, color: forest, size: 22),
          ),
        if (onMessages != null)
          IconButton(
            key: const ValueKey('nav-5'),
            tooltip: 'Messages',
            onPressed: onMessages,
            icon: const Icon(
              Icons.chat_bubble_outline,
              color: forest,
              size: 22,
            ),
          ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: onNotifications,
          icon: Badge(
            isLabelVisible: store.hasUnreadAlerts,
            child: const Icon(
              Icons.notifications_none,
              color: forest,
              size: 23,
            ),
          ),
        ),
      ],
    ),
  );
}
