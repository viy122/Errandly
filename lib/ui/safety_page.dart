import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'details.dart';
import 'motion.dart';
import 'page_widgets.dart';
import 'requester_home.dart';

class SafetyPage extends StatefulWidget {
  const SafetyPage({super.key, required this.store});
  final ErrandStore store;

  @override
  State<SafetyPage> createState() => _SafetyPageState();
}

class _SafetyPageState extends State<SafetyPage> {
  final search = TextEditingController();
  bool changingBlock = false, confirmingBlock = false;
  String? blockError;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> changeBlock(UserProfile user, {required bool unblock}) async {
    final store = widget.store;
    if (changingBlock || confirmingBlock || store.busy) return;
    final account = store.currentId;
    confirmingBlock = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        icon: Icon(unblock ? Icons.person_add_alt : Icons.block_outlined),
        title: Text('${unblock ? 'Unblock' : 'Block'} ${user.name}?'),
        content: Text(
          unblock
              ? 'Their available errands can appear again, and messaging can resume if neither of you has blocked the other.'
              : 'Their available errands will be hidden from your feed, and messaging between you will be unavailable. You can unblock them here anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(unblock ? 'Unblock user' : 'Block user'),
          ),
        ],
      ),
    );
    confirmingBlock = false;
    if (!mounted || confirmed != true || account != store.currentId) return;
    // The existing API toggles the link. Avoid reversing a newer state change.
    if ((store.blocked[account] ?? {}).contains(user.id) != unblock) return;
    setState(() {
      changingBlock = true;
      blockError = null;
    });
    try {
      if (unblock && !store.databaseBacked) {
        store.blocked[account]?.remove(user.id);
        store.refresh();
      } else {
        await store.block(user.id);
      }
      if (mounted && account == store.currentId) {
        toast(context, '${user.name} ${unblock ? 'unblocked' : 'blocked'}.');
      }
    } on StateError catch (error) {
      if (mounted && account == store.currentId) {
        setState(() => blockError = error.message);
      }
    } finally {
      if (mounted) setState(() => changingBlock = false);
    }
  }

  Widget userRow(UserProfile user, {required bool unblock}) {
    final identity = Row(
      children: [
        Avatar(user, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            user.name,
            style: const TextStyle(fontSize: 13, color: homeInk),
          ),
        ),
      ],
    );
    final action = TextButton(
      key: ValueKey('${unblock ? 'unblock' : 'block'}-${user.id}'),
      onPressed: changingBlock || widget.store.busy
          ? null
          : () => changeBlock(user, unblock: unblock),
      child: Text(
        unblock ? 'Unblock' : 'Block',
        semanticsLabel: '${unblock ? 'Unblock' : 'Block'} ${user.name}',
      ),
    );
    final stackAction = MediaQuery.textScalerOf(context).scale(13) > 20;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: stackAction
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                identity,
                Align(alignment: Alignment.centerRight, child: action),
              ],
            )
          : Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: 4),
                action,
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final blockedIds = store.blocked[store.currentId] ?? <String>{};
      final blockedUsers =
          store.users.values
              .where((user) => blockedIds.contains(user.id))
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));
      final query = search.text.trim().toLowerCase();
      final matches =
          store.users.values
              .where(
                (user) =>
                    user.id != store.currentId &&
                    !blockedIds.contains(user.id) &&
                    query.isNotEmpty &&
                    user.name.toLowerCase().contains(query),
              )
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));
      final reports = store.reports
          .where((report) => report.userId == store.currentId)
          .toList()
          .reversed
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageTitle(
            'A community that looks out for you',
            'A few good habits. A safer community.',
          ),
          const HomeSurface(
            padding: 0,
            child: ColoredBox(
              color: homeSage,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shield_outlined, size: 24, color: homeGreen),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Near or far. Shared trust.',
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                              color: homeInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _SafetyReminder(
                      Icons.account_balance_wallet_outlined,
                      'Keep active transaction payments inside Errandly.',
                    ),
                    SizedBox(height: 8),
                    _SafetyReminder(
                      Icons.location_on_outlined,
                      'Meet in public, well-lit places.',
                    ),
                    SizedBox(height: 8),
                    _SafetyReminder(
                      Icons.pin_outlined,
                      'Share your completion PIN after receiving your item.',
                    ),
                  ],
                ),
              ),
            ),
          ),
          const _SafetyHeading('Safety resources'),
          const HomeSurface(
            padding: 0,
            child: Column(
              children: [
                _SafetyResource(
                  icon: Icons.verified_user_outlined,
                  title: 'Verified Users',
                  summary: 'Know who you are meeting.',
                  details: 'Look for the verified badge on a user’s profile. Identity, email and phone verification help build trust. Always follow safe meeting and payment practices.',
                ),
                Divider(height: 1, indent: 14, endIndent: 14),
                _SafetyResource(
                  icon: Icons.receipt_long_outlined,
                  title: 'Transaction Records',
                  summary: 'Keep track of payments and progress.',
                  details: 'Check your wallet for secured payments and refunds, and your errand tracker for status updates. Use these records when describing a problem.',
                ),
                Divider(height: 1, indent: 14, endIndent: 14),
                _SafetyResource(
                  icon: Icons.people_outline,
                  title: 'Community Guidelines',
                  summary: 'Respect each other on every errand.',
                  details: 'Be respectful, be on time and communicate changes. Do not accept unsafe or prohibited tasks. Report harassment, suspicious activity or payment concerns.',
                ),
                Divider(height: 1, indent: 14, endIndent: 14),
                _SafetyResource(
                  icon: Icons.local_police_outlined,
                  title: 'Local Emergency Support',
                  summary: 'Find urgent help in your area.',
                  details: 'If you are in immediate danger, move to a safe place if you can and contact your local emergency services or the nearest police or barangay office. An in-app report is not a substitute for emergency help.',
                ),
              ],
            ),
          ),
          const _SafetyHeading('Report a problem'),
          HomeSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SafetyReminder(
                  Icons.flag_outlined,
                  'Report harassment, suspicious activity, unsafe behavior or a problem with an errand.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: store.busy
                      ? null
                      : () => reportDialog(context, store),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: const Text('Report a user / problem'),
                ),
              ],
            ),
          ),
          const _SafetyHeading('Blocked users'),
          HomeSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Find someone to block or manage your blocked users.',
                  style: TextStyle(fontSize: 12, color: homeMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('safety-user-search'),
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Search users by name',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear user search',
                            onPressed: () => setState(search.clear),
                            icon: const Icon(Icons.close, size: 20),
                          ),
                  ),
                ),
                if (changingBlock) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(
                    semanticsLabel: 'Updating blocked users',
                  ),
                ],
                if (blockError != null) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      blockError!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  const Text(
                    'Try the same action again to confirm the result.',
                    style: TextStyle(fontSize: 12, color: homeMuted),
                  ),
                ],
                if (query.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  if (matches.isEmpty)
                    const Text(
                      'No eligible users found. Try another name.',
                      style: TextStyle(fontSize: 12, color: homeMuted),
                    ),
                  for (final user in matches.take(5))
                    userRow(user, unblock: false),
                  if (matches.length > 5)
                    const Text(
                      'Showing the first 5 matches. Refine your search to find someone else.',
                      style: TextStyle(fontSize: 12, color: homeMuted),
                    ),
                ],
                const Divider(height: 24),
                if (blockedUsers.isEmpty)
                  const Text(
                    'No blocked users. Users you block will appear here.',
                    style: TextStyle(fontSize: 12, color: homeMuted),
                  )
                else
                  ExpansionTile(
                    key: ValueKey('blocked-users-${store.currentId}'),
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    shape: const Border(),
                    collapsedShape: const Border(),
                    expansionAnimationStyle: _safetyExpansionAnimation(context),
                    title: Text(
                      'Blocked users (${blockedUsers.length})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    initiallyExpanded: true,
                    children: [
                      for (final user in blockedUsers)
                        userRow(user, unblock: true),
                    ],
                  ),
              ],
            ),
          ),
          const _SafetyHeading('Your reports'),
          if (reports.isEmpty)
            const PageEmptyState(
              'No reports yet',
              'Reports you submit will appear here with their status.',
              icon: Icons.shield_outlined,
              compact: true,
            )
          else
            HomeSurface(
              padding: 0,
              child: Column(
                children: [
                  for (var i = 0; i < reports.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, indent: 14, endIndent: 14),
                    _SafetyReport(store: store, report: reports[i]),
                  ],
                ],
              ),
            ),
          if (store.isSupport) ...[
            const _SafetyHeading('Pending cancellation reviews'),
            HomeSurface(
              padding: 0,
              child: Column(
                children: [
                  if (!store.errands.any((e) => e.cancellationPending))
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No pending cancellation reviews.',
                        style: TextStyle(fontSize: 12, color: homeMuted),
                      ),
                    ),
                  for (final errand in store.errands.where(
                    (e) => e.cancellationPending,
                  ))
                    ListTile(
                      title: Text(errand.title),
                      subtitle: Text(
                        errand.cancellationReason ?? 'Cancellation requested',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openDetails(context, store, errand),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      );
    },
  );
}

AnimationStyle _safetyExpansionAnimation(BuildContext context) =>
    AnimationStyle(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
    );

class _SafetyHeading extends StatelessWidget {
  const _SafetyHeading(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: homeInk,
        ),
      ),
    ),
  );
}

class _SafetyReminder extends StatelessWidget {
  const _SafetyReminder(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: homeGreen),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, height: 1.5, color: homeInk),
        ),
      ),
    ],
  );
}

class _SafetyResource extends StatelessWidget {
  const _SafetyResource({
    required this.icon,
    required this.title,
    required this.summary,
    required this.details,
  });
  final IconData icon;
  final String title, summary, details;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: ValueKey('safety-resource-$title'),
    tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
    shape: const Border(),
    collapsedShape: const Border(),
    iconColor: homeGreen,
    collapsedIconColor: homeGreen,
    expansionAnimationStyle: _safetyExpansionAnimation(context),
    leading: Icon(icon, size: 22, color: homeGreen),
    title: Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: homeInk,
      ),
    ),
    subtitle: Text(
      summary,
      style: const TextStyle(fontSize: 12, color: homeMuted),
    ),
    children: [
      Text(
        details,
        style: const TextStyle(fontSize: 12, height: 1.6, color: homeMuted),
      ),
    ],
  );
}

class _SafetyReport extends StatelessWidget {
  const _SafetyReport({required this.store, required this.report});
  final ErrandStore store;
  final Report report;

  @override
  Widget build(BuildContext context) {
    final cancellation = report.reason.startsWith('Cancellation request:');
    final errands = store.errands.where(
      (errand) => errand.id == report.errandId,
    );
    return ExpansionTile(
      key: ValueKey(report.id ?? report),
      tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      shape: const Border(),
      collapsedShape: const Border(),
      expansionAnimationStyle: _safetyExpansionAnimation(context),
      title: Text(
        report.reason,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: homeInk,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: StatusPill(report.status),
        ),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            report.description,
            style: const TextStyle(fontSize: 12, color: homeMuted),
          ),
        ),
        if (report.evidence) ...[
          const SizedBox(height: 8),
          const _SafetyReminder(Icons.attach_file, 'Sample evidence attached'),
        ],
        if (cancellation && errands.isNotEmpty)
          TextButton(
            onPressed: () => openDetails(context, store, errands.first),
            child: const Text('Open cancellation details'),
          )
        else if (!cancellation && report.status != 'Resolved') ...[
          const SizedBox(height: 12),
          AsyncActionButton(
            enabled: !store.busy,
            label: report.status == 'Submitted'
                ? 'Simulate support review'
                : 'Simulate resolved status',
            loadingLabel: 'Updating…',
            onPressed: () async {
              await attempt(
                context,
                () => store.reportStatus(
                  report,
                  report.status == 'Submitted' ? 'Under Review' : 'Resolved',
                ),
                'Report status updated.',
              );
            },
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'Support status is simulated. Resolution does not automatically move funds.',
          style: TextStyle(fontSize: 11, color: homeMuted),
        ),
      ],
    );
  }
}
