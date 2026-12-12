import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../models/wallet_rates.dart';
import '../state/errand_store.dart';
import 'components.dart' show categoryIcon;
import 'details.dart';
import 'page_widgets.dart';
import 'requester_home.dart';

class ErrandCard extends StatelessWidget {
  const ErrandCard({super.key, required this.store, required this.errand});
  final ErrandStore store;
  final Errand errand;

  Widget routeLine(String address, IconData icon) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: homeGreen),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          address,
          style: const TextStyle(fontSize: 13, color: homeInk),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final e = errand, owner = store.users[e.ownerId]!;
    final requesterRating = store.ratingForUser(owner.id, runner: false);
    final eligible =
        store.runnerMode && e.available && e.ownerId != store.currentId;
    final age = DateTime.now()
        .difference(e.postedAt)
        .inMinutes
        .clamp(0, 999999);
    return HomeSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(e.category, icon: categoryIcon(e.category)),
              if (e.urgent)
                const StatusPill('Urgent', icon: Icons.schedule_outlined),
              if (!e.available) StatusPill(e.label),
              Text(
                age < 60
                    ? '${age}m ago'
                    : age < 1440
                    ? '${age ~/ 60}h ago'
                    : MaterialLocalizations.of(context)
                          .formatShortDate(e.postedAt.toLocal()),
                style: const TextStyle(fontSize: 12, color: homeMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            e.title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: homeInk,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            e.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: homeMuted, height: 1.5),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: homeSage,
                foregroundColor: homeInk,
                child: Text(
                  owner.initials,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      owner.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: homeInk,
                      ),
                    ),
                    Text(
                      requesterRating == null
                          ? 'No requester ratings yet'
                          : '${requesterRating.toStringAsFixed(1)} requester rating - ${store.completedForUser(owner.id, runner: false)} completed requests',
                      style: const TextStyle(fontSize: 11, color: homeMuted),
                    ),
                  ],
                ),
              ),
              if (owner.verified)
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.verified_outlined,
                    size: 18,
                    color: homeGreen,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: homeSage,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                routeLine(e.pickup, Icons.location_on_outlined),
                const SizedBox(height: 8),
                routeLine(e.destination, Icons.flag_outlined),
                const SizedBox(height: 8),
                Text(
                  '${distanceLabel(e.distance)} trip - ${e.distanceSource == 'osrm_driving' ? 'car-road estimate' : 'requester estimate'}',
                  style: const TextStyle(fontSize: 12, color: homeMuted),
                ),
                if (store.browsingPosition != null && e.pickupPoint != null)
                  Text(
                    '${distanceLabel(store.browsingPosition!.metersTo(e.pickupPoint!))} to pickup - straight line',
                    style: const TextStyle(fontSize: 12, color: homeGreen),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Due ${deadlineLabel(e.deadline)}',
            style: const TextStyle(fontSize: 11, color: homeMuted),
          ),
          const Divider(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.pesoPurchase
                          ? 'Purchase budget'
                          : 'Original coin budget',
                      style: const TextStyle(fontSize: 11, color: homeMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      e.purchaseAmount(e.budget),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: homeInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Runner payment',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 11, color: homeMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${money(e.fee)} CY',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: homeGreen,
                      ),
                    ),
                    Text(
                      'Cash-out \u20b1${money(WalletRates.pesosForCashOut(e.fee))}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 12, color: homeMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => openDetails(context, store, e),
            child: Text(eligible ? 'View & Accept' : 'View details'),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: store.savedIds.contains(e.id)
                    ? 'Unsave'
                    : 'Save errand',
                onPressed: () => store.quietly(() => store.toggleSave(e)),
                icon: Icon(
                  store.savedIds.contains(e.id)
                      ? Icons.bookmark
                      : Icons.bookmark_border,
                  color: homeGreen,
                ),
              ),
              IconButton(
                tooltip: 'Message requester',
                onPressed: () => openChat(context, store, e),
                icon: const Icon(Icons.chat_bubble_outline, color: homeGreen),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
