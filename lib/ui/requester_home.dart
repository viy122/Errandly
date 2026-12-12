import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'mascot_splash.dart';
import 'design_tokens.dart';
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
            width: 72,
            height: 72,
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
      const SizedBox(height: 12),
      Text('Hi, ${store.user.firstName}', style: AppText.heading),
      const SizedBox(height: 6),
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
  Widget build(BuildContext context) => HomeSurface(
    key: const ValueKey('home-wallet'),
    onTap: onTap,
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: homeSage,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.account_balance_wallet_outlined,
            color: homeInk,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Wallet balance',
                style: TextStyle(fontSize: 13, color: homeInk),
              ),
              Text(
                '${money(balance)} CY',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: homeInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right, color: homeGreen),
      ],
    ),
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
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: homeSage,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: homeInk,
        ),
      ),
    );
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
          LayoutBuilder(
            builder: (context, box) =>
                MediaQuery.textScalerOf(context).scale(17) > 23
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, const SizedBox(height: 8), badge],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: box.maxWidth * .38,
                        ),
                        child: badge,
                      ),
                    ],
                  ),
          ),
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
