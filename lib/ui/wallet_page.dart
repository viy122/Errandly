import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../models/wallet_rates.dart';
import '../state/errand_store.dart';
import 'account.dart' show openWalletAction;
import 'components.dart';
import 'page_widgets.dart';
import 'requester_home.dart';
import 'transaction_receipt.dart';
import 'wallet_surface.dart';
import 'design_tokens.dart';

List<WalletEntry> walletEntries(ErrandStore store, {bool all = false}) => store
    .transactions
    .where(
      (entry) =>
          entry.userId == store.currentId &&
          (all ||
              entry.currency == 'PRM' ||
              (store.runnerMode
                      ? const {
                          'Runner Earnings',
                          'Purchase Reimbursement',
                          'Cash Out',
                          'Top Up',
                        }
                      : const {
                          'Errand Payment',
                          'Purchase Budget',
                          'Purchase Funding',
                          'Service Fee',
                          'Refund',
                          'Top Up',
                        })
                  .contains(entry.type)),
    )
    .toList();

class WalletPage extends StatelessWidget {
  const WalletPage({super.key, required this.store});
  final ErrandStore store;
  @override
  Widget build(BuildContext context) {
    final s = store;
    final entries = walletEntries(s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageTitle('Wallet', ''),
        BalanceBanner(value: '${money(s.wallet.available)} CY', expanded: true),
        const SizedBox(height: 12),
        WalletActions(store: s),
        const SizedBox(height: 16),
        HomeSurface(
          child: Column(
            children: [
              _GroupHeading(
                s.runnerMode ? 'Job earnings' : 'Secured funds',
                Icons.lock_outline,
              ),
              if (s.runnerMode) ...[
                walletInfoRow('Pending earnings', '${money(s.pending)} CY'),
                walletInfoRow(
                  'Total earnings',
                  '${money(s.wallet.totalEarnings)} CY',
                ),
                walletInfoRow('Active jobs', '${s.activeJobs.length}'),
                walletInfoRow(
                  'Purchase reimbursements sent',
                  '\u20b1${money(s.reimbursements)}',
                ),
              ] else ...[
                walletInfoRow(
                  'Secured payments',
                  '${money(s.securedPayments)} CY',
                ),
                walletInfoRow(
                  'Separate purchase funds secured',
                  '\u20b1${money(s.purchaseBudget)}',
                ),
                const Divider(height: 18),
                const _GroupHeading('Refunds', Icons.replay_rounded),
                walletInfoRow(
                  'Coin refunds received',
                  '${money(s.wallet.refunds)} CY',
                ),
                walletInfoRow(
                  'Peso refunds sent',
                  '\u20b1${money(s.pesoRefunds)}',
                ),
              ],
              const Divider(height: 18),
              const _GroupHeading("Earnings & credits", Icons.savings_outlined),
              walletInfoRow(
                'Withdrawable earnings',
                '${money(s.wallet.withdrawable)} CY',
              ),
              if (s.runnerMode)
                walletInfoRow(
                  'Peso value of withdrawable earnings',
                  '\u20b1${money(WalletRates.pesosForCashOut(s.wallet.withdrawable))}',
                ),
              walletInfoRow(
                'Promo credits (service fees only)',
                '${money(s.wallet.activePromo)} credits',
              ),
              if (s.wallet.promoExpiresAt != null && s.wallet.activePromo > 0)
                walletInfoRow(
                  'Promo expires',
                  '${s.wallet.promoExpiresAt!.month}/${s.wallet.promoExpiresAt!.day}/${s.wallet.promoExpiresAt!.year}',
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        HomeSurface(
          padding: 0,
          child: ExpansionTile(
            key: const PageStorageKey('wallet-rules'),
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            expansionAnimationStyle: MediaQuery.disableAnimationsOf(context)
                ? AnimationStyle.noAnimation
                : const AnimationStyle(
                    duration: Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                  ),
            leading: const Icon(Icons.info_outline, color: homeGreen),
            title: const Text(
              'Fees and wallet rules',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            shape: const Border(),
            collapsedShape: const Border(),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: const [
              Text(
                '1 CY = \u20b11. Minimum top-up and cash-out: \u20b1100. Service fee: 10% of runner fee, minimum 5 CY. Purchase budgets stay separate.\n\n'
                'Only withdrawable earnings can be cashed out. Top-ups and promo credits cannot be cashed out; existing unclassified balances remain spendable. Earnings become withdrawable after confirmation.\n\n'
                'Coins secure runner payment and service fees. Purchase reimbursements and unused purchase-fund refunds are separate simulated peso transfers. Purchase and service-fee entries allocate already secured funds; they do not deduct the balance twice. The balance is shared across roles.\n\n'
                'Processing fee is \u20b10 in test mode. Live provider fees will be shown before confirmation. All transfers and payments are simulated.\n\n'
                'Welcome reward: 5 promo credits for the first 200 eligible verified new accounts, valid for 30 days. Promo credits apply to service fees only, up to 5 credits per errand.',
                style: TextStyle(fontSize: 12, height: 1.6, color: homeMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            const heading = Text(
              'Recent transactions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            );
            final action = TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => WalletHistoryPage(store: s),
                ),
              ),
              child: const Text('All activity'),
            );
            if (MediaQuery.textScalerOf(context).scale(13) > 18) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  Align(alignment: Alignment.centerRight, child: action),
                ],
              );
            }
            return Row(
              children: [
                const Expanded(child: heading),
                action,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          const PageEmptyState(
            'No transactions yet',
            'Your wallet activity will appear here.',
            icon: Icons.receipt_long_outlined,
          ),
        for (final entry in entries.take(5)) ...[
          WalletEntryCard(store: s, entry: entry),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class WalletEntryCard extends StatelessWidget {
  const WalletEntryCard({super.key, required this.store, required this.entry});
  final ErrandStore store;
  final WalletEntry entry;
  @override
  Widget build(BuildContext context) {
    final t = entry;
    final amount =
        '${t.amount > 0
            ? '+'
            : t.amount < 0
            ? '\u2212'
            : ''}${t.currency == 'PHP' ? '\u20b1${money(t.amount.abs())} PHP' : '${money(t.amount.abs())} ${t.currency == 'PRM' ? 'promo credits' : 'CY'}'}';
    final incoming = t.amount > 0;
    final icon = switch (t.type) {
      'Top Up' => Icons.add_rounded,
      'Cash Out' => Icons.north_east_rounded,
      'Refund' => Icons.replay_rounded,
      'Runner Earnings' => Icons.directions_run_rounded,
      'Purchase Budget' ||
      'Purchase Funding' ||
      'Purchase Reimbursement' => Icons.shopping_bag_outlined,
      'Service Fee' => Icons.receipt_long_outlined,
      _ => incoming ? Icons.south_west_rounded : Icons.north_east_rounded,
    };
    final statusColor = switch (t.status.toLowerCase()) {
      'pending' || 'processing' => AppColors.ochre,
      'failed' || 'cancelled' => AppColors.danger,
      _ => homeGreen,
    };
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.type,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        Text(
          '${MaterialLocalizations.of(context).formatShortDate(t.date.toLocal())} · ${timeLabel(t.date)}',
          style: AppText.caption,
        ),
      ],
    );
    final values = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          amount,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: incoming ? homeGreen : homeInk,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          t.status,
          textAlign: TextAlign.end,
          style: AppText.caption.copyWith(color: statusColor),
        ),
      ],
    );
    return Material(
      key: ValueKey('receipt-${t.id}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: () => sheet(context, TransactionReceipt(store: store, entry: t)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: homeBorder)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: incoming ? homeSage : AppColors.honey,
                child: Icon(
                  icon,
                  size: 18,
                  color: incoming ? homeGreen : AppColors.ochre,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    if (box.maxWidth <
                            MediaQuery.textScalerOf(context).scale(210) ||
                        amount.length > 18) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          description,
                          const SizedBox(height: 4),
                          values,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: description),
                        const SizedBox(width: 8),
                        Expanded(child: values),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.label, this.icon);
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Icon(icon, size: 18, color: homeGreen),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: AppText.section)),
      ],
    ),
  );
}

class WalletHistoryPage extends StatefulWidget {
  const WalletHistoryPage({super.key, required this.store});
  final ErrandStore store;
  @override
  State<WalletHistoryPage> createState() => _WalletHistoryPageState();
}

class _WalletHistoryPageState extends State<WalletHistoryPage> {
  bool all = true;
  @override
  Widget build(BuildContext context) => ActivityListPage<WalletEntry>(
    title: 'All wallet activity',
    rowGap: 0,
    listenable: widget.store,
    items: () => walletEntries(widget.store, all: all),
    filters: PageFilterRow(
      children: [
        ChoiceChip(
          label: const Text('All activity'),
          selected: all,
          showCheckmark: false,
          onSelected: (_) => setState(() => all = true),
        ),
        ChoiceChip(
          label: const Text('This mode'),
          selected: !all,
          showCheckmark: false,
          onSelected: (_) => setState(() => all = false),
        ),
      ],
    ),
    itemBuilder: (context, entry) =>
        WalletEntryCard(store: widget.store, entry: entry),
  );
}

Widget walletInfoRow(String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 5),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: 3,
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, color: homeMuted),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        flex: 2,
        child: Text(
          value,
          key: ValueKey('wallet-value-$label'),
          textAlign: TextAlign.right,
          style: const TextStyle(
            fontFeatures: [FontFeature.tabularFigures()],
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: homeInk,
          ),
        ),
      ),
    ],
  ),
);

class WalletActions extends StatelessWidget {
  const WalletActions({super.key, required this.store});
  final ErrandStore store;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final primary = FilledButton.icon(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        ),
        onPressed: () =>
            openWalletAction(context, store, cashout: store.runnerMode),
        icon: Icon(store.runnerMode ? Icons.north_east : Icons.add, size: 18),
        label: Text(store.runnerMode ? 'Cash out' : 'Top up'),
      );
      final secondary = OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        ),
        onPressed: () =>
            openWalletAction(context, store, cashout: !store.runnerMode),
        icon: Icon(store.runnerMode ? Icons.add : Icons.north_east, size: 18),
        label: Text(store.runnerMode ? 'Top up' : 'Cash out'),
      );
      if (box.maxWidth < MediaQuery.textScalerOf(context).scale(276)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [primary, const SizedBox(height: 8), secondary],
        );
      }
      return Row(
        children: [
          Expanded(child: primary),
          const SizedBox(width: 10),
          Expanded(child: secondary),
        ],
      );
    },
  );
}
