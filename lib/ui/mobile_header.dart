import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'location_picker.dart';
import 'surface_motion.dart';
import 'wallet_surface.dart';

class MobileHeader extends StatelessWidget {
  const MobileHeader({
    super.key,
    required this.store,
    required this.onProfile,
    required this.onNotifications,
    required this.onWallet,
    this.onMessages,
  });
  final ErrandStore store;
  final VoidCallback onProfile, onNotifications, onWallet;
  final VoidCallback? onMessages;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('mobile-header'),
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
    decoration: const BoxDecoration(color: canvas),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Profile',
              onPressed: onProfile,
              padding: EdgeInsets.zero,
              icon: Avatar(store.user, size: 38),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hey, ${store.user.firstName} 👋',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: store.runnerMode
                        ? () => chooseListingArea(context, store)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: muted,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              store.runnerMode
                                  ? store.browseNearby
                                        ? 'Nearby · ${store.nearbyRadiusKm.toInt()} km'
                                        : store.browseArea
                                  : store.user.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          if (store.runnerMode)
                            const Icon(
                              Icons.expand_more,
                              size: 14,
                              color: muted,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Brand(size: 28),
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
        const SizedBox(height: 10),
        SurfaceMotion(
          child: WalletSurface(
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onWallet,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: lime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: forest,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Wallet balance',
                              style: TextStyle(
                                color: Color(0xFFD5E4D4),
                                fontSize: 10,
                              ),
                            ),
                            Text(
                              '${money(store.wallet.available)} CY',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: Text(
                          store.runnerMode
                              ? '${store.runnerOpportunities.length} available errands'
                              : '${store.requests.where((e) => !e.terminal).length} active requests',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: Color(0xFFD5E4D4),
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right, color: lime, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
