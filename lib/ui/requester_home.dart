import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'mascot_splash.dart';
import 'design_tokens.dart';
import 'wallet_surface.dart';
import 'components.dart' show categoryIcon;
import 'design_components.dart';

const homeGreen = AppColors.primary;
const homeInk = AppColors.ink;
const homeSage = AppColors.sage;
const homeBorder = AppColors.border;
const homeMuted = AppColors.muted;

class RequesterHomeHeader extends StatelessWidget {
  const RequesterHomeHeader({
    super.key,
    required this.store,
    required this.onMessages,
    required this.onNotifications,
  });
  final ErrandStore store;
  final VoidCallback onMessages, onNotifications;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Image.asset(
            mascotAsset,
            width: 50,
            height: 50,
            fit: BoxFit.contain,
            semanticLabel: 'Errandly',
          ),
          const Spacer(),
          IconButton(
            key: const ValueKey('nav-5'),
            tooltip: 'Messages',
            onPressed: onMessages,
            icon: const Icon(Icons.chat_bubble_outline, color: homeInk),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: onNotifications,
            icon: Badge(
              isLabelVisible: store.hasUnreadAlerts,
              child: const Icon(
                Icons.notifications_none_outlined,
                color: homeInk,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text('Hi, ${store.user.firstName}', style: AppText.heading),
      const SizedBox(height: 3),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_on_outlined, size: 18, color: homeMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              store.user.location,
              style: const TextStyle(fontSize: 13, color: homeMuted),
            ),
          ),
        ],
      ),
    ],
  );
}

class HomeSurface extends AppSurface {
  const HomeSurface({
    super.key,
    required super.child,
    super.onTap,
    super.padding,
  });
}

class RequesterWalletCard extends StatelessWidget {
  const RequesterWalletCard({
    super.key,
    required this.balance,
    required this.onTap,
  });
  final double balance;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => BalanceBanner(
    key: const ValueKey('home-wallet'),
    value: '${money(balance)} CY',
    onTap: onTap,
  );
}

class RequesterHomeCard extends StatelessWidget {
  const RequesterHomeCard({
    super.key,
    required this.store,
    required this.errand,
    required this.onTrack,
  });
  final ErrandStore store;
  final Errand errand;
  final VoidCallback onTrack;

  Widget stop(String label, String address, IconData icon) => Semantics(
    label: '$label: $address',
    excludeSemantics: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: homeGreen),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            address,
            style: const TextStyle(fontSize: 12, height: 1.45, color: homeInk),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final e = errand;
    final runner = store.users[e.runnerId];
    final sharedStop =
        e.destination.trim().isNotEmpty &&
        e.pickup.trim().toLowerCase() == e.destination.trim().toLowerCase();
    final status = switch (e.status) {
      ErrandStatus.posted => 'Posted',
      ErrandStatus.accepted || ErrandStatus.ongoing => 'In progress',
      ErrandStatus.waiting => 'Awaiting confirmation',
      ErrandStatus.completed => 'Completed',
      ErrandStatus.cancelled => 'Cancelled',
      ErrandStatus.expired => 'Expired',
    };
    final badge = StageBadge(status);
    final title = Text(
      e.title,
      style: const TextStyle(
        fontSize: 17,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: homeInk,
      ),
    );
    final hasProgress = e.progress >= 0 && e.progress < progressLabels.length;
    return HomeSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CategoryMark(categoryIcon(e.category)),
              const SizedBox(width: 10),
              Expanded(child: Text(e.category, style: AppText.caption)),
              const SizedBox(width: 6),
              Flexible(child: badge),
            ],
          ),
          const SizedBox(height: 10),
          title,
          const SizedBox(height: 6),
          Text(
            runner == null ? 'Waiting for a runner' : 'Runner: ${runner.name}',
            style: const TextStyle(fontSize: 12, color: homeMuted),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: homeSage,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                stop(
                  sharedStop ? 'Pickup and delivery' : 'Pickup',
                  e.pickup,
                  Icons.location_on_outlined,
                ),
                if (e.destination.trim().isNotEmpty && !sharedStop) ...[
                  const SizedBox(height: 7),
                  stop('Delivery', e.destination, Icons.arrow_forward),
                ],
              ],
            ),
          ),
          if (e.total > 0 && !e.terminal) ...[
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${money(e.total)} CY',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: homeInk,
                    ),
                  ),
                  const TextSpan(
                    text: ' secured',
                    style: TextStyle(color: homeMuted),
                  ),
                ],
              ),
            ),
          ],
          if (hasProgress) ...[
            const Divider(height: 24, color: homeBorder),
            Text(
              progressLabels[e.progress],
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: homeInk,
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (e.progress + 1) / progressLabels.length,
              minHeight: 6,
              color: homeGreen,
              backgroundColor: homeSage,
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onTrack,
            style: OutlinedButton.styleFrom(
              foregroundColor: homeGreen,
              side: const BorderSide(color: homeGreen),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.location_searching_outlined, size: 18),
            label: const Text('Track request'),
          ),
        ],
      ),
    );
  }
}
