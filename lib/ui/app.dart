import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../state/errand_store.dart';
import 'components.dart';
import 'auth.dart';
import 'marketplace.dart';
import 'post_form.dart';
import 'account.dart';
import 'details.dart';
import 'location_picker.dart';
import 'role_dashboard.dart';
import 'mobile_header.dart';
import 'page_header.dart';
import 'bottom_navigation.dart';
import 'intro.dart';
import 'mascot_splash.dart';
import '../data/public_entry.dart';
import 'onboarding.dart';
import 'in_app_alerts.dart';
import 'notification_settings.dart';
import 'theme.dart';
import 'web_app_viewport.dart';
import 'runner_widgets.dart';
import 'design_tokens.dart';

class ErrandlyApp extends StatelessWidget {
  const ErrandlyApp({super.key, required this.store, this.showIntro = false});
  final ErrandStore store;
  final bool showIntro;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Errandly — Everyday help, anywhere',
    debugShowCheckedModeBanner: false,
    theme: errandlyTheme(),
    builder: kIsWeb ? (context, child) => WebAppViewport(child: child!) : null,
    home: PublicIntroGate(
      enabled:
          kIsWeb &&
          showIntro &&
          isPublicEntry() &&
          store.currentId == null &&
          store.api?.token == null,
      child: IntroGate(
        enabled: showIntro && !kIsWeb,
        child: OnboardingGate(
          preferences: store.preferences,
          enabled: showIntro && !kIsWeb,
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) => Theme(
              data: kIsWeb && store.currentId == null
                  ? loginTheme()
                  : errandlyTheme(),
              child: Column(
                children: [
                  if (store.databaseBacked && store.busy)
                    const LinearProgressIndicator(minHeight: 3),
                  if (store.api?.storageWarning != null)
                    Material(
                      color: const Color(0xFFFFE7AB),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            store.api!.storageWarning!,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  if (store.databaseBacked && store.connectionError != null)
                    Material(
                      color: const Color(0xFFFFE7AB),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  store.connectionError!,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              TextButton(
                                onPressed: store.busy
                                    ? null
                                    : () => store.currentId == null
                                          ? store.initialize()
                                          : store.reload(),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child:
                        store.currentId == null &&
                            store.initializing &&
                            (!kIsWeb || store.api?.token != null)
                        ? const Scaffold(
                            body: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 18),
                                  Text('Connecting to Errandly…'),
                                  SizedBox(height: 8),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    child: Text(
                                      'Restoring your session. The first connection may take a minute.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : store.currentId == null
                        ? kIsWeb
                              ? PublicLogin(store: store)
                              : Welcome(store: store)
                        : !store.user.verified
                        ? Verification(store: store)
                        : InAppAlerts(
                            store: store,
                            child: Shell(store: store),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.store});
  final ErrandStore store;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int page = 0;
  final scroll = ScrollController();
  Timer? expiry;
  bool foreground = true;
  late bool previousRunnerMode;
  String? previousAccount;
  ErrandStore get s => widget.store;
  List<String> get names => [
    s.runnerMode ? 'Find errands' : 'Home',
    'My Errands',
    'Post an errand',
    'Wallet',
    'My profile',
    'Messages',
    'Saved errands',
    'Friends & favorites',
    'Notifications',
    'Safety center',
  ];
  List<IconData> get icons => [
    s.runnerMode ? Icons.explore_outlined : Icons.grid_view_outlined,
    Icons.assignment_outlined,
    s.runnerMode ? Icons.route_outlined : Icons.add,
    Icons.account_balance_wallet_outlined,
    Icons.person_outline,
    Icons.chat_bubble_outline,
    Icons.bookmark_border,
    Icons.people_outline,
    Icons.notifications_none,
    Icons.shield_outlined,
  ];
  @override
  void initState() {
    super.initState();
    previousRunnerMode = s.runnerMode;
    previousAccount = s.currentId;
    WidgetsBinding.instance.addObserver(this);
    expiry = Timer.periodic(const Duration(seconds: 5), (_) {
      if (foreground) unawaited(s.reload());
    });
  }

  @override
  void dispose() {
    expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground) unawaited(s.reload());
  }

  @override
  void didUpdateWidget(covariant Shell oldWidget) {
    super.didUpdateWidget(oldWidget);
    var resetScroll = previousAccount != s.currentId;
    if (s.runnerMode != previousRunnerMode) {
      page = 0;
      resetScroll = true;
    }
    previousRunnerMode = s.runnerMode;
    previousAccount = s.currentId;
    if (resetScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && scroll.hasClients) scroll.jumpTo(0);
      });
    }
  }

  void navigate(int v) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => page = v);
  }

  String get headerTitle => switch (page) {
    1 => 'My Errands',
    2 => 'Post an errand',
    3 => 'Wallet',
    4 => 'My profile',
    5 => 'Messages',
    6 => 'Your saved errands',
    7 => 'Friends & favorites',
    8 => 'Notifications',
    9 => 'Safety center',
    _ => s.runnerMode ? 'Find errands' : 'Home',
  };
  String get backLabel => page == 2 ? 'Back to My Errands' : 'Back to Profile';

  int get parentPage => page == 2
      ? 1
      : page >= 6
      ? 4
      : 0;
  int get selectedTab => page == 2
      ? 2
      : page >= 6
      ? 4
      : page;

  void switchMode(bool runner) {
    if (s.busy || !s.user.verified || s.runnerMode == runner) return;
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => page = 0);
    s.setMode(runner);
  }

  void postRequest() {
    if (s.runnerMode) {
      toast(context, 'Switch to Requester mode on Home to post an errand.');
      return;
    }
    navigate(2);
  }

  Widget navigation(int i) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Material(
      color: page == i ? pale : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        key: ValueKey('nav-$i'),
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(icons[i], size: 21, color: page == i ? forest : muted),
        title: Text(
          names[i],
          style: TextStyle(
            fontSize: 13,
            color: page == i ? forest : muted,
            fontWeight: page == i ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        trailing: i == 0
            ? Tag(
                '${s.runnerMode ? s.runnerOpportunities.length : s.requests.where((e) => !e.terminal).length}',
              )
            : null,
        onTap: () => navigate(i),
      ),
    ),
  );
  Widget sidebar() => Container(
    width: 228,
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(right: BorderSide(color: line)),
    ),
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 30, 24, 32),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Brand(),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 0, 12),
                    child: Text(
                      'YOUR ERRANDLY SPACE',
                      style: TextStyle(
                        color: muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                  navigation(0),
                  navigation(1),
                  navigation(5),
                  navigation(3),
                  navigation(4),
                  navigation(6),
                  navigation(7),
                  const SizedBox(height: 22),
                  if (!s.runnerMode)
                    FilledButton.icon(
                      onPressed: postRequest,
                      icon: const Icon(Icons.add, size: 19),
                      label: const Text('Post an errand'),
                    ),
                  const SizedBox(height: 34),
                  const Padding(
                    padding: EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'GOOD TO KNOW',
                      style: TextStyle(
                        color: muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                  navigation(9),
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      leading: const Icon(
                        Icons.settings_outlined,
                        color: muted,
                        size: 21,
                      ),
                      title: const Text(
                        'Settings',
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                      onTap: () {
                        openNotificationSettings(context, s);
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  Panel(
                    padding: 16,
                    color: const Color(0xFFFAF5E9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.volunteer_activism_outlined,
                          color: teal,
                          size: 26,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'A little help.\nA big difference.',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Make someone’s day a little easier.',
                          style: TextStyle(
                            color: muted,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                        TextButton(
                          onPressed: () => navigate(s.runnerMode ? 0 : 2),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          child: Text(
                            s.runnerMode
                                ? 'Find an errand →'
                                : 'Post a request →',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              contentPadding: const EdgeInsets.all(18),
              leading: Avatar(s.user),
              title: Text(
                s.user.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text(
                'View your profile',
                style: TextStyle(fontSize: 11, color: muted),
              ),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => navigate(4),
            ),
          ),
        ],
      ),
    ),
  );
  Widget content() => switch (page) {
    0 =>
      s.runnerMode
          ? Marketplace(
              key: ValueKey('runner-feed-${s.currentId}'),
              store: s,
              showModeSwitcher: true,
              onModeChanged: switchMode,
              onPost: postRequest,
              onWallet: () => navigate(3),
              onJobs: () => navigate(1),
            )
          : RequesterDashboard(
              store: s,
              onPost: postRequest,
              onRequests: () => navigate(1),
              onWallet: () => navigate(3),
              onMessages: () => navigate(5),
              onNotifications: () =>
                  sheet(context, NotificationsSheet(store: s)),
              onTrack: (errand) => openDetails(context, s, errand),
              onModeChanged: switchMode,
            ),
    1 => MyErrands(store: s, onFind: () => navigate(0), onPost: postRequest),
    2 => PostForm(
      key: ValueKey('post-${s.currentId}'),
      store: s,
      onPublished: () => navigate(1),
    ),
    3 => WalletPage(store: s),
    4 => ProfilePage(
      store: s,
      onSaved: () => navigate(6),
      onFriends: () => navigate(7),
      onSafety: () => navigate(9),
    ),
    5 => MessagesPage(store: s),
    6 => Marketplace(
      key: ValueKey('saved-feed-${s.currentId}'),
      store: s,
      onPost: postRequest,
      onWallet: () => navigate(3),
      onJobs: () => navigate(1),
      savedOnly: true,
    ),
    7 => FriendsPage(store: s, onHire: postRequest),
    8 => NotificationsPage(store: s),
    _ => SafetyPage(store: s),
  };
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (!s.user.verified) return Verification(store: s);
      final desktop = box.maxWidth >= 980;
      final requesterHome = page == 0 && !s.runnerMode && s.user.verified;
      final runnerHome = page == 0 && s.runnerMode && s.user.verified;
      final styledPage = s.user.verified;
      return Theme(
        data: styledPage ? errandlyPageTheme() : Theme.of(context),
        child: PopScope(
          canPop: page == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) navigate(parentPage);
          },
          child: Scaffold(
            backgroundColor: styledPage ? AppColors.background : null,
            bottomNavigationBar: desktop
                ? null
                : ErrandlyBottomNavigation(
                    runnerMode: s.runnerMode,
                    selected: selectedTab,
                    onNavigate: (target) =>
                        target == 2 ? postRequest() : navigate(target),
                  ),
            body: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  if (desktop) sidebar(),
                  Expanded(
                    child: Column(
                      children: [
                        if (!desktop && runnerHome)
                          RunnerFindHeader(
                            store: s,
                            onNotifications: () =>
                                sheet(context, NotificationsSheet(store: s)),
                          ),
                        if (!desktop &&
                            page == 0 &&
                            !requesterHome &&
                            !runnerHome)
                          MobileHeader(
                            store: s,
                            onProfile: () => navigate(4),
                            onMessages: s.runnerMode ? null : () => navigate(5),
                            onNotifications: () =>
                                sheet(context, NotificationsSheet(store: s)),
                            onWallet: () => navigate(3),
                          ),
                        if (!desktop && page != 0)
                          SectionPageHeader(
                            usePageTheme: styledPage,
                            title: headerTitle,
                            icon: icons[page],
                            store: s,
                            onBack: page == 2 || page >= 6
                                ? () => navigate(parentPage)
                                : null,
                            backLabel: backLabel,
                            onMessages: s.runnerMode ? null : () => navigate(5),
                            onNotifications: () =>
                                sheet(context, NotificationsSheet(store: s)),
                            onAction: page == 4 && !s.runnerMode
                                ? () => openNotificationSettings(context, s)
                                : page == 3 && !s.runnerMode
                                ? () => openWalletAction(
                                    context,
                                    s,
                                    cashout: s.runnerMode,
                                  )
                                : null,
                            actionIcon: page == 4
                                ? Icons.settings_outlined
                                : s.runnerMode
                                ? Icons.north_east
                                : Icons.add,
                            actionLabel: page == 4
                                ? 'Settings'
                                : s.runnerMode
                                ? 'Cash out'
                                : 'Top up',
                          ),
                        if (desktop && !requesterHome)
                          Container(
                            height: 82,
                            padding: EdgeInsets.symmetric(
                              horizontal: desktop ? 32 : 16,
                            ),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              border: Border(bottom: BorderSide(color: line)),
                            ),
                            child: Row(
                              children: [
                                if (page == 2 || page >= 6)
                                  IconButton(
                                    tooltip: backLabel,
                                    onPressed: () => navigate(parentPage),
                                    icon: const Icon(Icons.arrow_back),
                                  ),
                                if (page == 0 && s.runnerMode)
                                  LocationPicker(store: s),
                                if (page == 0 && !s.runnerMode)
                                  const Tag('REQUESTER'),
                                if (page != 0)
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      headerTitle,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                const Spacer(),
                                const Tag(
                                  'LIVE DEMO',
                                  icon: Icons.circle,
                                  color: muted,
                                ),
                                const SizedBox(width: 20),
                                IconButton(
                                  tooltip: 'Notifications',
                                  onPressed: () => sheet(
                                    context,
                                    NotificationsSheet(store: s),
                                  ),
                                  icon: Badge(
                                    isLabelVisible: s.hasUnreadAlerts,
                                    smallSize: 7,
                                    child: const Icon(
                                      Icons.notifications_none,
                                      size: 23,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                InkWell(
                                  onTap: () => navigate(4),
                                  child: Avatar(s.user, size: 36),
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context)
                                .copyWith(scrollbars: false),
                            child: Scrollbar(
                              controller: scroll,
                              thumbVisibility: true,
                              thickness: 4,
                              radius: const Radius.circular(8),
                              child: SingleChildScrollView(
                                controller: scroll,
                                padding: EdgeInsets.all(
                                  styledPage
                                      ? 16
                                      : desktop
                                      ? 32
                                      : 18,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 1240,
                                    ),
                                    child: AnimatedSwitcher(
                                      transitionBuilder: (child, animation) =>
                                          FadeTransition(
                                            opacity: animation,
                                            child: SlideTransition(
                                              position:
                                                  Tween<Offset>(
                                                    begin:
                                                        MediaQuery.disableAnimationsOf(
                                                          context,
                                                        )
                                                        ? Offset.zero
                                                        : const Offset(0, .012),
                                                    end: Offset.zero,
                                                  ).animate(
                                                    CurvedAnimation(
                                                      parent: animation,
                                                      curve:
                                                          Curves.easeOutCubic,
                                                    ),
                                                  ),
                                              child: child,
                                            ),
                                          ),
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      child: KeyedSubtree(
                                        key: ValueKey((
                                          s.currentId,
                                          s.runnerMode,
                                          page,
                                        )),
                                        child: PageHeadingScope(
                                          compact: page != 0,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [content()],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
