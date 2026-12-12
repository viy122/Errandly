import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../models/wallet_rates.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'details.dart';
import 'wallet_top_up.dart';
import 'notification_settings.dart';
import 'onboarding.dart';
import 'page_widgets.dart';
import 'requester_home.dart';
import 'theme.dart';

export 'wallet_page.dart';
export 'safety_page.dart';

Future<void> openWalletAction(
  BuildContext context,
  ErrandStore store, {
  bool cashout = false,
}) async {
  if (cashout) {
    await sheet(
      context,
      Theme(
        data: errandlyPageTheme(),
        child: WalletAction(store: store, cashout: true),
      ),
    );
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Theme(
        data: errandlyPageTheme(),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(child: WalletAction(store: store)),
        ),
      ),
    ),
  );
}

class WalletAction extends StatefulWidget {
  const WalletAction({super.key, required this.store, this.cashout = false});
  final ErrandStore store;
  final bool cashout;
  @override
  State<WalletAction> createState() => _WalletActionState();
}

class _WalletActionState extends State<WalletAction> {
  final amount = TextEditingController(text: '100'),
      phone = TextEditingController();
  bool confirm = false;

  @override
  void dispose() {
    amount.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.cashout) return WalletTopUp(store: widget.store);
    final enteredCoins = double.tryParse(amount.text) ?? 0;
    final coins = enteredCoins.isFinite && enteredCoins > 0
        ? enteredCoins
        : 0.0;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageTitle(
            'Your effort, cashed out.',
            '${money(WalletRates.cashOutCoins)} CY → ₱${money(WalletRates.cashOutPesos)}. Simulated GCash transfer.',
          ),
          infoRow(
            'Withdrawable earnings',
            '${money(widget.store.wallet.withdrawable)} CY',
          ),
          const SizedBox(height: 14),
          if (!confirm) ...[
            field(
              'Amount to cash out (CY)',
              amount,
              type: TextInputType.number,
              onChanged: (_) => setState(() {}),
            ),
            field('GCash number', phone, type: TextInputType.phone),
          ],
          infoRow('Processing fee (test mode)', '₱0'),
          infoRow('Minimum cash out', '100 CY (₱100)'),
          infoRow('Cash out', '${money(coins)} CY'),
          infoRow(
            'You receive in pesos',
            '₱${money(WalletRates.pesosForCashOut(coins))}',
            strong: true,
          ),
          if (confirm)
            note(
              'Confirm simulated transfer to ${phone.text}. Your available balance will decrease by ${money(coins)} CY.',
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              if (!confirm) {
                if (!coins.isFinite ||
                    coins < 100 ||
                    coins > widget.store.wallet.withdrawable ||
                    coins > widget.store.wallet.available) {
                  toast(
                    context,
                    'Cash out at least 100 CY, within your withdrawable earnings.',
                  );
                  return;
                }
                if (!RegExp(r'^09\d{9}$').hasMatch(phone.text)) {
                  toast(
                    context,
                    'Enter a valid 11-digit GCash number starting with 09.',
                  );
                  return;
                }
                setState(() => confirm = true);
                return;
              }
              if (await attempt(
                context,
                () => widget.store.cashOut(coins, phone.text),
                'Cash out successfully simulated.',
              )) {
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: Text(confirm ? 'Confirm cash out' : 'Review cash out'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.store, this.modal = false});
  final ErrandStore store;
  final bool modal;
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  String tab = 'All';
  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final list = s.notifications
        .where(
          (n) => n.userId == s.currentId && (tab == 'All' || n.type == tab),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.modal) ...[
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Notifications',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Notification settings',
                onPressed: () => openNotificationSettings(context, s),
                icon: const Icon(Icons.settings_outlined),
              ),
              IconButton(
                tooltip: 'Close notifications',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => s.quietly(() => s.markRead()),
              child: const Text('Mark all read'),
            ),
          ),
        ] else
          PageTitle(
            'Keeping you posted',
            'The little updates that keep everything moving.',
            trailing: TextButton(
              onPressed: () => s.quietly(() => s.markRead()),
              child: const Text(
                'Mark all read',
                style: TextStyle(fontSize: 11),
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          children: ['All', 'Errands', 'Wallet', 'Messages']
              .map(
                (v) => ChoiceChip(
                  label: Text(v),
                  selected: tab == v,
                  onSelected: (_) => setState(() => tab = v),
                ),
              )
              .toList(),
        ),
        if (!widget.modal)
          TextButton.icon(
            onPressed: () => openNotificationSettings(context, s),
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: const Text('Notification settings'),
          ),
        const SizedBox(height: 22),
        if (list.isEmpty)
          const Empty(
            'You’re all caught up',
            'Updates will appear here as your errands move along.',
          ),
        for (final n in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              color: n.read ? Colors.white : pale,
              padding: 4,
              child: ListTile(
                leading: Icon(
                  n.type == 'Wallet'
                      ? Icons.account_balance_wallet_outlined
                      : n.type == 'Messages'
                      ? Icons.chat_bubble_outline
                      : Icons.bolt_outlined,
                  color: teal,
                ),
                title: Text(n.text, style: const TextStyle(fontSize: 13)),
                subtitle: Text(
                  timeLabel(n.date),
                  style: const TextStyle(fontSize: 10, color: muted),
                ),
                trailing: n.read
                    ? null
                    : const Icon(Icons.circle, size: 7, color: teal),
                onTap: () {
                  s.quietly(() => s.markRead(n));
                  if (n.type == 'Messages') {
                    sheet(
                      context,
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(18),
                        child: MessagesPage(store: s, modal: true),
                      ),
                    );
                    return;
                  }
                  final found = s.errands.where((e) => e.id == n.errandId);
                  if (found.isNotEmpty) {
                    openDetails(context, s, found.first);
                  }
                },
              ),
            ),
          ),
      ],
    );
  }
}

class NotificationsSheet extends StatelessWidget {
  const NotificationsSheet({super.key, required this.store});
  final ErrandStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: NotificationsPage(store: store, modal: true),
    ),
  );
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.store,
    this.onSaved,
    this.onFriends,
    this.onSafety,
  });
  final ErrandStore store;
  final VoidCallback? onSaved, onFriends, onSafety;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late bool runner;
  late String tab;
  @override
  void initState() {
    super.initState();
    runner = widget.store.runnerMode;
    tab = runner ? 'Completed' : 'Posts';
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (runner != widget.store.runnerMode) {
      runner = widget.store.runnerMode;
      tab = runner ? 'Completed' : 'Posts';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store, u = s.user;
    final reviews = s.reviewsInMode;
    final rating = s.ratingInMode;
    final modeLabel = runner ? 'Runner' : 'Requester';
    final errands = profileErrands(s, tab);
    final count = tab == 'Reviews' ? reviews.length : errands.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageTitle('My profile', ''),
        HomeSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: homeSage,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      foregroundColor: homeInk,
                      child: u.photo
                          ? const Icon(Icons.face_outlined)
                          : Text(
                              u.initials,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.name,
                          style: const TextStyle(
                            fontSize: 21,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: homeInk,
                          ),
                        ),
                        const SizedBox(height: 8),
                        StatusPill(
                          u.verified ? 'Verified User' : 'Verification pending',
                          icon: u.verified
                              ? Icons.verified_outlined
                              : Icons.shield_outlined,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: homeGreen,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      u.location,
                      style: const TextStyle(fontSize: 12, color: homeMuted),
                    ),
                  ),
                ],
              ),
              if (u.bio.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  u.bio,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: homeMuted,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  Text(
                    rating == null
                        ? 'No ${modeLabel.toLowerCase()} ratings yet'
                        : '${rating.toStringAsFixed(1)} \u2605 \u00b7 ${reviews.length} ${modeLabel.toLowerCase()} reviews',
                    style: const TextStyle(fontSize: 12, color: homeGreen),
                  ),
                  Text(
                    '${s.completedInMode} completed ${runner ? 'jobs' : 'requests'}',
                    style: const TextStyle(fontSize: 12, color: homeMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => sheet(context, EditProfile(store: s)),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit profile'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HomeSurface(
          padding: 0,
          child: Column(
            children: [
              for (final entry in [
                (
                  'Settings',
                  Icons.settings_outlined,
                  () => openNotificationSettings(context, s),
                ),
                if (widget.onSaved != null)
                  ('Saved errands', Icons.bookmark_border, widget.onSaved!),
                if (widget.onFriends != null)
                  (
                    'Friends & favorites',
                    Icons.people_outline,
                    widget.onFriends!,
                  ),
                if (widget.onSafety != null)
                  ('Safety center', Icons.shield_outlined, widget.onSafety!),
              ])
                ListTile(
                  key: ValueKey('profile-${entry.$1}'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 3,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: homeSage,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(entry.$2, color: homeGreen, size: 19),
                  ),
                  title: Text(
                    entry.$1,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: homeGreen,
                  ),
                  onTap: entry.$3,
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        PageFilterRow(
          children: [
            for (final value
                in runner
                    ? ['Completed', 'Reviews', 'Posts']
                    : ['Posts', 'Completed', 'Reviews'])
              ChoiceChip(
                label: Text(value),
                selected: tab == value,
                showCheckmark: false,
                onSelected: (_) => setState(() => tab = value),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (count == 0)
          PageEmptyState(
            tab == 'Reviews' ? 'No reviews yet' : 'No ${tab.toLowerCase()} yet',
            tab == 'Reviews'
                ? 'Reviews from completed errands will appear here.'
                : 'Your errands will appear here.',
            icon: tab == 'Reviews'
                ? Icons.reviews_outlined
                : Icons.assignment_outlined,
          ),
        if (tab == 'Reviews') ...[
          for (final review in reviews.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ProfileReviewCard(store: s, review: review),
            ),
        ] else ...[
          for (final errand in errands.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ProfileErrandCard(store: s, errand: errand),
            ),
        ],
        if (count > 4)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('profile-view-all'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ProfileActivityPage(store: s, tab: tab),
                ),
              ),
              child: Text('View all ($count)'),
            ),
          ),
        const SizedBox(height: 14),
        HomeSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Privacy',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Email and phone are private by default.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 18),
              select(
                'Phone visibility',
                u.phonePrivacy,
                ['Private', 'Friends Only', 'Public'],
                s.busy
                    ? null
                    : (v) => s.quietly(
                        () => s.saveProfile(changes: {'phonePrivacy': v!}),
                      ),
                key: ValueKey('phone-privacy-${s.busy}-${u.phonePrivacy}'),
              ),
              select(
                'Email visibility',
                u.emailPrivacy,
                ['Private', 'Friends Only', 'Public'],
                s.busy
                    ? null
                    : (v) => s.quietly(
                        () => s.saveProfile(changes: {'emailPrivacy': v!}),
                      ),
                key: ValueKey('email-privacy-${s.busy}-${u.emailPrivacy}'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => openGuide(context),
          icon: const Icon(Icons.auto_stories_outlined, size: 18),
          label: const Text('How Errandly works'),
        ),
        TextButton.icon(
          onPressed: () => attempt(context, s.logout),
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Log out'),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

List<Errand> profileErrands(ErrandStore store, String tab) =>
    store.currentId == null
    ? []
    : (tab == 'Posts'
              ? store.requests
              : store.runnerMode
              ? store.jobs
              : store.requests)
          .where(
            (errand) => tab == 'Posts'
                ? errand.ownerId == store.currentId
                : errand.status == ErrandStatus.completed,
          )
          .toList();

class ProfileErrandCard extends StatelessWidget {
  const ProfileErrandCard({
    super.key,
    required this.store,
    required this.errand,
  });
  final ErrandStore store;
  final Errand errand;
  @override
  Widget build(BuildContext context) => HomeSurface(
    key: ValueKey('profile-errand-${errand.id}'),
    onTap: () => openDetails(context, store, errand),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(categoryIcon(errand.category), color: homeGreen, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                errand.title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                errand.label,
                style: const TextStyle(fontSize: 11, color: homeMuted),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, size: 18, color: homeGreen),
      ],
    ),
  );
}

class ProfileReviewCard extends StatelessWidget {
  const ProfileReviewCard({
    super.key,
    required this.store,
    required this.review,
  });
  final ErrandStore store;
  final Review review;
  @override
  Widget build(BuildContext context) => HomeSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${store.users[review.fromId]?.name ?? 'Member'} \u00b7 ${review.stars} \u2605',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(review.text, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final score in review.scores.entries)
              StatusPill('${score.key} ${score.value}/5'),
          ],
        ),
      ],
    ),
  );
}

class ProfileActivityPage extends StatelessWidget {
  const ProfileActivityPage({
    super.key,
    required this.store,
    required this.tab,
  });
  final ErrandStore store;
  final String tab;
  @override
  Widget build(BuildContext context) => tab == 'Reviews'
      ? ActivityListPage<Review>(
          title: 'All reviews',
          listenable: store,
          items: () => store.reviewsInMode,
          itemBuilder: (_, review) =>
              ProfileReviewCard(store: store, review: review),
        )
      : ActivityListPage<Errand>(
          title: 'All ${tab.toLowerCase()}',
          listenable: store,
          items: () => profileErrands(store, tab),
          itemBuilder: (_, errand) =>
              ProfileErrandCard(store: store, errand: errand),
        );
}

class EditProfile extends StatefulWidget {
  const EditProfile({super.key, required this.store});
  final ErrandStore store;
  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final form = GlobalKey<FormState>();
  late TextEditingController name, email, phone, bio, area;
  late bool photo;
  @override
  void initState() {
    super.initState();
    final u = widget.store.user;
    name = TextEditingController(text: u.name);
    email = TextEditingController(text: u.email);
    phone = TextEditingController(text: u.phone);
    bio = TextEditingController(text: u.bio);
    area = TextEditingController(text: u.location);
    photo = u.photo;
  }

  @override
  void dispose() {
    for (final c in [name, email, phone, bio, area]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(26),
    child: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageTitle(
            'Make yourself at home',
            'A little about the person behind the errands.',
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() => photo = !photo),
            icon: Icon(photo ? Icons.check_circle : Icons.add_a_photo_outlined),
            label: Text(
              photo
                  ? 'Sample profile photo selected'
                  : 'Change profile photo (sample)',
            ),
          ),
          const SizedBox(height: 18),
          field('Full name', name),
          field(
            'Email',
            email,
            validator: (v) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v ?? '')
                ? null
                : 'Enter a valid email',
          ),
          field(
            'Phone',
            phone,
            validator: (v) => RegExp(r'^\+?\d{7,15}$').hasMatch(v ?? '')
                ? null
                : 'Use 7-15 digits, with an optional + country code',
          ),
          field('Home area / city', area),
          field('Bio', bio, lines: 3, validator: (_) => null),
          FilledButton(
            onPressed: () async {
              if (!form.currentState!.validate()) {
                return;
              }
              final s = widget.store;
              if (s.users.values.any(
                (u) =>
                    u.id != s.currentId &&
                    u.email.toLowerCase() == email.text.trim().toLowerCase(),
              )) {
                toast(context, 'That email belongs to another account.');
                return;
              }
              if (!await attempt(
                    context,
                    () => s.saveProfile(
                      changes: {
                        'name': name.text.trim(),
                        'email': email.text.trim(),
                        'phone': phone.text.trim(),
                        'bio': bio.text,
                        'location': area.text.trim(),
                        'photo': photo,
                      },
                    ),
                  ) ||
                  !context.mounted) {
                return;
              }
              Navigator.pop(context);
              toast(context, 'Profile updated.');
            },
            child: const Text('Save changes'),
          ),
        ],
      ),
    ),
  );
}

class FriendsPage extends StatelessWidget {
  const FriendsPage({super.key, required this.store, required this.onHire});
  final ErrandStore store;
  final VoidCallback onHire;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PageTitle(
        'Your trusted people',
        'Keep your trusted runners close.',
      ),
      for (final u in store.users.values.where(
        (u) =>
            u.id != store.currentId &&
            !(store.blocked[store.currentId] ?? {}).contains(u.id),
      ))
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Panel(
            child: Column(
              children: [
                Row(
                  children: [
                    Avatar(u, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${u.rating.toStringAsFixed(1)} ★ · ${u.completed} completed · ${u.location}',
                            style: const TextStyle(color: muted, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Favorite runner',
                      onPressed: () =>
                          store.quietly(() => store.toggleFavorite(u.id)),
                      icon: Icon(
                        store.favoriteIds.contains(u.id)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: teal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => sheet(
                        context,
                        MemberProfile(store: store, student: u),
                      ),
                      child: const Text('View profile'),
                    ),
                    if (store.friendIds.contains(u.id))
                      OutlinedButton(
                        onPressed: () =>
                            store.quietly(() => store.toggleFriend(u.id)),
                        child: const Text('Remove friend'),
                      )
                    else if (store.mine.any(
                      (e) =>
                          e.status == ErrandStatus.completed &&
                          (e.ownerId == u.id || e.runnerId == u.id),
                    ))
                      OutlinedButton(
                        onPressed: () =>
                            store.quietly(() => store.toggleFriend(u.id)),
                        child: const Text('Add friend'),
                      ),
                    if (store.friendIds.contains(u.id) && !store.runnerMode)
                      FilledButton(
                        onPressed: () async {
                          store.preferredRunnerId = u.id;
                          onHire();
                        },
                        child: const Text('Hire again'),
                      ),
                    OutlinedButton(
                      onPressed: () async {
                        final tasks = store.errands.where(
                          (e) => e.ownerId == u.id || e.runnerId == u.id,
                        );
                        if (tasks.isNotEmpty) {
                          openChat(context, store, tasks.first);
                        } else {
                          toast(
                            context,
                            'Chat is available from a shared errand.',
                          );
                        }
                      },
                      child: const Text('Message'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 12),
      note(
        'Add trusted friends after a completed transaction. Favorite a runner to keep them on your list.',
        icon: Icons.people_outline,
      ),
    ],
  );
}

class MemberProfile extends StatelessWidget {
  const MemberProfile({super.key, required this.store, required this.student});
  final ErrandStore store;
  final UserProfile student;
  @override
  Widget build(BuildContext context) {
    final u = student;
    bool canSee(String p) =>
        p == 'Public' || p == 'Friends Only' && store.friendIds.contains(u.id);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(u, size: 80),
          const SizedBox(height: 18),
          Text(
            u.name,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (u.verified) const Tag('Verified User', icon: Icons.verified),
          const SizedBox(height: 12),
          Text(
            '${u.rating.toStringAsFixed(1)} ★ · ${u.completed} completed errands',
          ),
          const SizedBox(height: 12),
          Text(
            u.bio,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.6),
          ),
          const SizedBox(height: 14),
          infoRow('Home area', u.location),
          infoRow('Phone', canSee(u.phonePrivacy) ? u.phone : 'Private'),
          infoRow('Email', canSee(u.emailPrivacy) ? u.email : 'Private'),
          for (final r in store.reviews.where((r) => r.toId == u.id))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('${r.stars} ★ · ${r.text}'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
