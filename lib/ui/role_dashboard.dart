import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../models/wallet_rates.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'details.dart';
import 'layout_widgets.dart';
import 'requester_home.dart';
import 'design_tokens.dart';

String roleStage(Errand errand, bool runner) => switch (errand.status) {
  ErrandStatus.posted => 'Posted',
  ErrandStatus.accepted => runner ? 'Accepted' : 'In Progress',
  ErrandStatus.ongoing => 'In Progress',
  ErrandStatus.waiting => runner ? 'Awaiting Payment' : 'Awaiting Confirmation',
  ErrandStatus.completed => 'Completed',
  ErrandStatus.cancelled || ErrandStatus.expired => 'Cancelled',
};

class RoleModeSwitch extends StatelessWidget {
  const RoleModeSwitch({super.key, required this.store, this.onChanged});
  final ErrandStore store;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: AppSize.onboardingWidth,
        child: SegmentedButton<bool>(
          key: const ValueKey('dashboard-mode-switch'),
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: false,
              icon: Icon(Icons.shopping_bag_outlined),
              label: Text('Requester', key: ValueKey('mode-requester')),
            ),
            ButtonSegment(
              value: true,
              icon: Icon(Icons.directions_run),
              label: Text('Runner', key: ValueKey('mode-runner')),
            ),
          ],
          selected: {store.runnerMode},
          onSelectionChanged:
              store.busy || store.currentId == null || !store.user.verified
              ? null
              : (values) => (onChanged ?? store.setMode)(values.single),
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(
              Size(0, AppSize.touchTarget),
            ),
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.surface,
            ),
            foregroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? Colors.white
                  : AppColors.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

class DashboardStats extends StatelessWidget {
  const DashboardStats({super.key, required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) => Panel(
    padding: 14,
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const VerticalDivider(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      items[i].$2,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: forest,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    items[i].$1,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.35,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class ErrandSummaryCard extends StatelessWidget {
  const ErrandSummaryCard({
    super.key,
    required this.store,
    required this.errand,
    required this.runner,
  });
  final ErrandStore store;
  final Errand errand;
  final bool runner;

  @override
  Widget build(BuildContext context) {
    final e = errand;
    final counterpart = runner
        ? store.users[e.ownerId]
        : store.users[e.runnerId];
    return Panel(
      interactive: true,
      padding: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Tag(roleStage(e, runner)),
              Tag(e.category, color: muted),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            e.title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 6),
          Text(
            runner
                ? 'Requester: ${counterpart!.name}'
                : counterpart == null
                ? 'Waiting for a runner'
                : 'Runner: ${counterpart.name}',
            style: const TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          RoutePreview(pickup: e.pickup, destination: e.destination),
          const SizedBox(height: 8),
          infoRow(
            runner
                ? 'You earn'
                : e.terminal
                ? 'Coin payment'
                : 'Coins secured',
            '${money(runner ? e.fee : e.total)} CY',
          ),
          if (runner)
            infoRow(
              'Cash-out value',
              '₱${money(WalletRates.pesosForCashOut(e.fee))}',
            ),
          if (e.budget > 0)
            infoRow(
              e.pesoPurchase
                  ? 'Separate purchase budget'
                  : 'Original coin purchase budget',
              e.purchaseAmount(e.budget),
            ),
          infoRow('Deadline', deadlineLabel(e.deadline)),
          if (e.progress >= 0 && !e.terminal) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (e.progress + 1) / 8,
              color: teal,
              backgroundColor: pale,
            ),
            const SizedBox(height: 8),
            Text(
              progressLabels[e.progress],
              style: const TextStyle(color: muted, fontSize: 11),
            ),
          ],
          if (e.status == ErrandStatus.expired) ...[
            const SizedBox(height: 8),
            const Text(
              'Expired before acceptance. Payment refunded.',
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => openDetails(context, store, e),
            icon: Icon(
              runner ? Icons.route_outlined : Icons.location_searching,
              size: 17,
            ),
            label: Text(
              e.terminal
                  ? 'View details'
                  : runner
                  ? e.status == ErrandStatus.waiting
                        ? 'View payment status'
                        : 'Continue job'
                  : e.status == ErrandStatus.waiting
                  ? 'Confirm receipt'
                  : 'Track request',
            ),
          ),
        ],
      ),
    );
  }
}

class RequesterDashboard extends StatelessWidget {
  const RequesterDashboard({
    super.key,
    required this.store,
    required this.onPost,
    required this.onRequests,
    required this.onWallet,
    required this.onMessages,
    required this.onNotifications,
    required this.onTrack,
    this.onModeChanged,
  });
  final ErrandStore store;
  final ValueChanged<bool>? onModeChanged;
  final VoidCallback onPost, onRequests, onWallet, onMessages, onNotifications;
  final ValueChanged<Errand> onTrack;

  @override
  Widget build(BuildContext context) {
    final active = store.requests.where((e) => !e.terminal).toList()
      ..sort((a, b) => b.status.index.compareTo(a.status.index));
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RequesterHomeHeader(
              store: store,
              onMessages: onMessages,
              onNotifications: onNotifications,
            ),
            const SizedBox(height: 16),
            RoleModeSwitch(store: store, onChanged: onModeChanged),
            const SizedBox(height: 16),
            RequesterWalletCard(
              balance: store.wallet.available,
              onTap: onWallet,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('home-post'),
              onPressed: onPost,
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Post an errand'),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Active requests',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: homeInk,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onRequests,
                  child: const Text('View all'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (active.isEmpty)
              const HomeSurface(
                child: Text(
                  'No active requests yet. Post an errand to get started.',
                  style: TextStyle(color: homeMuted),
                ),
              ),
            for (final e in active) ...[
              RequesterHomeCard(
                key: ValueKey('home-request-${e.id}'),
                store: store,
                errand: e,
                onTrack: () => onTrack(e),
              ),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class ActiveJobsPage extends StatelessWidget {
  const ActiveJobsPage({
    super.key,
    required this.store,
    this.onFind,
    this.showTitle = true,
  });
  final ErrandStore store;
  final VoidCallback? onFind;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final jobs = store.activeJobs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle)
          const PageTitle(
            'Your active jobs',
            'Pickup, delivery and handoff — keep your current work moving.',
          ),
        if (jobs.isEmpty) ...[
          const Empty(
            'No active job yet',
            'Accept an available errand to start earning. Your current jobs will appear here.',
          ),
          const SizedBox(height: 16),
          if (onFind != null)
            FilledButton.icon(
              onPressed: onFind,
              icon: const Icon(Icons.search),
              label: const Text('Find an Errand'),
            ),
        ],
        for (final e in jobs) ...[
          ErrandSummaryCard(store: store, errand: e, runner: true),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
