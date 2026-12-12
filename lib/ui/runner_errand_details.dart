import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../models/wallet_rates.dart';
import 'page_widgets.dart';
import 'requester_home.dart';

String runnerDetailStage(Errand e) {
  if (e.cancellationPending) return 'Cancellation pending';
  if (e.status == ErrandStatus.waiting) {
    return 'Awaiting requester confirmation';
  }
  if (e.terminal) {
    return switch (e.status) {
      ErrandStatus.completed => 'Completed',
      ErrandStatus.expired => 'Expired',
      _ => 'Cancelled',
    };
  }
  return switch (e.progress) {
    0 => 'Accepted',
    1 => 'Going to pickup',
    2 => 'At pickup',
    3 => 'Picked up',
    4 => 'On the way',
    5 => 'Arrived',
    6 => 'Awaiting requester confirmation',
    _ => 'Ready to accept',
  };
}

class RunnerDetailIdentity extends StatelessWidget {
  const RunnerDetailIdentity({
    super.key,
    required this.errand,
    required this.requester,
  });
  final Errand errand;
  final UserProfile requester;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        errand.title,
        style: const TextStyle(
          fontSize: 20,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: homeInk,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.person_outline, size: 18, color: homeGreen),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Requester: ${requester.name}',
              style: const TextStyle(fontSize: 12, color: homeMuted),
            ),
          ),
          if (requester.verified)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Tooltip(
                message: 'Verified requester',
                child: Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: homeGreen,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: StatusPill(
          errand.cancellationPending
              ? 'Cancellation pending'
              : switch (errand.status) {
                  ErrandStatus.waiting => 'Awaiting confirmation',
                  ErrandStatus.ongoing => 'In progress',
                  ErrandStatus.posted => 'Posted',
                  ErrandStatus.accepted => 'Accepted',
                  ErrandStatus.completed => 'Completed',
                  ErrandStatus.cancelled => 'Cancelled',
                  ErrandStatus.expired => 'Expired',
                },
        ),
      ),
    ],
  );
}

class RunnerProgressSummary extends StatelessWidget {
  const RunnerProgressSummary({super.key, required this.errand});
  final Errand errand;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Current step',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: homeMuted,
        ),
      ),
      const SizedBox(height: 4),
      Semantics(
        header: true,
        child: Text(
          runnerDetailStage(errand),
          key: const ValueKey('runner-current-stage'),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: homeInk,
          ),
        ),
      ),
      const SizedBox(height: 10),
      LinearProgressIndicator(
        value: (errand.progress + 1).clamp(0, 8) / 8,
        minHeight: 4,
        color: homeGreen,
        backgroundColor: homeSage,
        semanticsLabel: 'Job progress: ${runnerDetailStage(errand)}',
        borderRadius: BorderRadius.circular(8),
      ),
    ],
  );
}

class RunnerProgressHistory extends StatelessWidget {
  const RunnerProgressHistory({super.key, required this.errand});
  final Errand errand;
  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: const ValueKey('runner-progress-history'),
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: 12),
    shape: const Border(),
    collapsedShape: const Border(),
    title: const Text(
      'View progress history',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: homeGreen,
      ),
    ),
    children: [
      for (var i = 0; i < progressLabels.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                i <= errand.progress
                    ? Icons.check_circle_outline
                    : Icons.radio_button_unchecked,
                size: 18,
                color: i <= errand.progress ? homeGreen : homeMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: Text(
                  progressLabels[i],
                  style: const TextStyle(fontSize: 12, color: homeInk),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  errand.history[i] == null
                      ? '\u2014'
                      : timeLabel(errand.history[i]!),
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 10, color: homeMuted),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class RunnerRouteCard extends StatelessWidget {
  const RunnerRouteCard({super.key, required this.errand, this.onMap});
  final Errand errand;
  final VoidCallback? onMap;
  Widget stop(String label, String address, IconData icon) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: homeGreen),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: homeMuted,
              ),
            ),
            const SizedBox(height: 3),
            Text(address, style: const TextStyle(fontSize: 13, color: homeInk)),
          ],
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => HomeSurface(
    key: const ValueKey('runner-route-card'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        stop('Pickup', errand.pickup, Icons.location_on_outlined),
        const Padding(
          padding: EdgeInsets.only(left: 9, top: 4, bottom: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              height: 16,
              child: VerticalDivider(width: 1, color: homeBorder),
            ),
          ),
        ),
        stop('Drop-off', errand.destination, Icons.flag_outlined),
        const Divider(height: 24),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.schedule_outlined, size: 16, color: homeMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Due ${deadlineLabel(errand.deadline)}',
                    style: const TextStyle(fontSize: 11, color: homeMuted),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.route_outlined, size: 16, color: homeMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${distanceLabel(errand.distance)} ${errand.distanceSource == 'osrm_driving' ? 'road estimate' : 'trip estimate'}',
                    style: const TextStyle(fontSize: 11, color: homeMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (onMap != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onMap,
            icon: const Icon(Icons.map_outlined, size: 18),
            label: const Text('View map pins'),
          ),
        ],
        const Divider(height: 24),
        const Text(
          'Requester instructions',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: homeInk,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          errand.instructions,
          key: const ValueKey('runner-instructions'),
          style: const TextStyle(fontSize: 12, height: 1.5, color: homeMuted),
        ),
      ],
    ),
  );
}

Widget runnerDetailAmount(String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 6),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, color: homeMuted),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.right,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: homeInk,
          ),
        ),
      ),
    ],
  ),
);

class RunnerPaymentSummary extends StatelessWidget {
  const RunnerPaymentSummary({super.key, required this.errand});
  final Errand errand;
  @override
  Widget build(BuildContext context) => HomeSurface(
    key: const ValueKey('runner-payment-summary'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        runnerDetailAmount('Your earnings', '${money(errand.fee)} CY'),
        runnerDetailAmount('Coins secured', '${money(errand.total)} CY'),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: const Text(
            'Payment details',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: homeGreen,
            ),
          ),
          children: [
            runnerDetailAmount(
              'Purchase budget',
              errand.purchaseAmount(errand.budget),
            ),
            runnerDetailAmount(
              'Errandly service fee',
              '${money(errand.serviceFee)} CY',
            ),
            if (errand.promoDiscount > 0)
              runnerDetailAmount(
                'Promo discount',
                '-${money(errand.promoDiscount)} credits',
              ),
            runnerDetailAmount(
              'Runner cash-out value',
              '\u20b1${money(WalletRates.pesosForCashOut(errand.fee))}',
            ),
            if (errand.actualCost != null) ...[
              runnerDetailAmount(
                'Actual purchase cost',
                errand.purchaseAmount(errand.actualCost!),
              ),
              runnerDetailAmount(
                'Unused purchase funds',
                errand.purchaseAmount(errand.refund),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                errand.pesoPurchase
                    ? 'Actual purchase costs are reimbursed in pesos. Coin earnings are released after requester confirmation. Unused purchase funds are refunded separately in pesos.'
                    : 'This older errand uses its original coin purchase budget and refund terms.',
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: homeMuted,
                ),
              ),
            ),
            if (errand.status == ErrandStatus.cancelled) ...[
              runnerDetailAmount(
                'Coin refund',
                '${money(errand.cancelRefundCoins ?? errand.total)} CY',
              ),
              if (errand.pesoPurchase && errand.budget > 0)
                runnerDetailAmount(
                  'Purchase refund',
                  errand.purchaseAmount(
                    errand.cancelRefundPurchase ?? errand.budget,
                  ),
                ),
              if (errand.cancelRunnerPayment != null)
                runnerDetailAmount(
                  'Runner compensation',
                  '${money(errand.cancelRunnerPayment!)} CY',
                ),
            ],
            if (errand.status == ErrandStatus.expired)
              const Text(
                'No runner accepted before the deadline. Secured funds were refunded.',
                style: TextStyle(fontSize: 11, color: homeMuted),
              ),
          ],
        ),
      ],
    ),
  );
}
