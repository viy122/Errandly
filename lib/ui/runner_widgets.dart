import 'package:flutter/material.dart';

import 'design_tokens.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'feed_sort.dart';
import 'mascot_splash.dart';
import 'requester_home.dart';

class RunnerFindHeader extends StatelessWidget {
  const RunnerFindHeader({
    super.key,
    required this.store,
    required this.onNotifications,
  });
  final ErrandStore store;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('runner-find-header'),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    color: AppColors.background,
    child: Row(
      children: [
        Image.asset(
          mascotAsset,
          width: 56,
          height: 56,
          fit: BoxFit.contain,
          semanticLabel: 'Errandly',
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Find Errands',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: homeInk,
            ),
          ),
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
  );
}

class RunnerFeedSummary extends StatelessWidget {
  const RunnerFeedSummary({
    super.key,
    required this.store,
    required this.onJobs,
    required this.onWallet,
  });
  final ErrandStore store;
  final VoidCallback onJobs, onWallet;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HomeSurface(
        key: const ValueKey('runner-active-jobs'),
        onTap: onJobs,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: homeSage,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.route_outlined,
                color: homeGreen,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Active jobs (${store.activeJobs.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: homeInk,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: homeGreen, size: 20),
          ],
        ),
      ),
      const SizedBox(height: 4),
      TextButton(
        key: const ValueKey('runner-wallet'),
        onPressed: onWallet,
        child: Row(
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              size: 18,
              color: homeGreen,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Wallet balance',
                style: TextStyle(fontSize: 12, color: homeMuted),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${money(store.wallet.available)} CY',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: homeInk,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: homeGreen),
          ],
        ),
      ),
    ],
  );
}

class RunnerFiltersSheet extends StatefulWidget {
  const RunnerFiltersSheet({
    super.key,
    required this.category,
    required this.sort,
  });
  final String category, sort;
  @override
  State<RunnerFiltersSheet> createState() => _RunnerFiltersSheetState();
}

class _RunnerFiltersSheetState extends State<RunnerFiltersSheet> {
  late String category = widget.category, sort = widget.sort;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: Scrollbar(
      controller: scroll,
      thumbVisibility: true,
      thickness: 4,
      radius: const Radius.circular(8),
      child: SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          key: const ValueKey('runner-filters-sheet'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filters',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Close filters',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('feed-category-$category'),
              initialValue: category,
              isExpanded: true,
              itemHeight: null,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: [
                for (final value in categories)
                  DropdownMenuItem(
                    value: value,
                    child: Text(
                      value == 'All' ? 'All categories' : value,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => category = value);
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Sort',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            for (final value in feedSortChoices)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Material(
                  color: sort == value ? homeSage : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    key: ValueKey('feed-sort-$value'),
                    title: Text(value, style: const TextStyle(fontSize: 13)),
                    subtitle: value == 'Nearest to me'
                        ? const Text(
                            'Distance to pickup',
                            style: TextStyle(fontSize: 11),
                          )
                        : value == 'Shortest trip'
                        ? const Text(
                            'Pickup to delivery',
                            style: TextStyle(fontSize: 11),
                          )
                        : null,
                    trailing: Icon(
                      sort == value
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 20,
                      color: sort == value ? homeGreen : homeMuted,
                    ),
                    onTap: () => setState(() => sort = value),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('apply-feed-filters'),
              onPressed: () => Navigator.pop(context, (category, sort)),
              child: const Text('Apply filters'),
            ),
            TextButton(
              onPressed: () => setState(() {
                category = 'All';
                sort = 'Newest';
              }),
              child: const Text('Reset filters'),
            ),
          ],
        ),
      ),
    ),
  );
}
