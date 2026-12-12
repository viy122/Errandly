import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../models/wallet_rates.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'details.dart';
import 'layout_widgets.dart';
import 'requester_home.dart';
import 'design_tokens.dart';
import 'design_components.dart';

String roleStage(Errand errand, bool runner) => switch (errand.status) {
  ErrandStatus.posted => 'Posted',
  ErrandStatus.accepted => runner ? 'Accepted' : 'In Progress',
  ErrandStatus.ongoing => 'In Progress',
  ErrandStatus.waiting => runner ? 'Awaiting Payment' : 'Awaiting Confirmation',
  ErrandStatus.completed => 'Completed',
  ErrandStatus.cancelled || ErrandStatus.expired => 'Cancelled',
};

/// Keep the selection in motion while the two dashboard bodies crossfade.
class RolePosition extends InheritedWidget {
  const RolePosition({required this.position, required super.child, super.key});
  final double position;
  @override
  bool updateShouldNotify(RolePosition oldWidget) =>
      position != oldWidget.position;
}

class RoleModeSwitch extends StatelessWidget {
  const RoleModeSwitch({super.key, required this.store, this.onChanged});
  final ErrandStore store;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final position =
          context
              .dependOnInheritedWidgetOfExactType<RolePosition>()
              ?.position ??
          (store.runnerMode ? 1.0 : 0.0);
      final enabled =
          !store.busy && store.currentId != null && store.user.verified;
      return DecoratedBox(
        key: const ValueKey('dashboard-mode-switch'),
        decoration: BoxDecoration(
          color: AppColors.sage,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: FractionallySizedBox(
                  widthFactor: .5,
                  alignment: AlignmentDirectional(position * 2 - 1, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final runner in [false, true])
                  Expanded(
                    child: Semantics(
                      selected: runner == store.runnerMode,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 10,
                          ),
                          foregroundColor: runner == (position >= .5)
                              ? Colors.white
                              : AppColors.ink,
                          animationDuration: Duration.zero,
                        ),
                        onPressed: !enabled
                            ? null
                            : () {
                                if (store.runnerMode != runner) {
                                  (onChanged ?? store.setMode)(runner);
                                }
                              },
                        icon: Icon(
                          runner
                              ? Icons.directions_run_rounded
                              : Icons.shopping_bag_outlined,
                          size: 18,
                        ),
                        label: Text(
                          runner ? 'Runner' : 'Requester',
                          key: ValueKey(
                            runner ? 'mode-runner' : 'mode-requester',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    },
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
    required this.onRequests,
    required this.onWallet,
    required this.onMessages,
    required this.onNotifications,
    required this.onTrack,
    this.onModeChanged,
  });
  final ErrandStore store;
  final ValueChanged<bool>? onModeChanged;
  final VoidCallback onRequests, onWallet, onMessages, onNotifications;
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
                TextButton.icon(
                  onPressed: onRequests,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const Text('View all'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (active.isEmpty)
              const AppEmptyState(
                'No active requests yet',
                'Your posted errands and their progress will appear here.',
                icon: Icons.assignment_outlined,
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
