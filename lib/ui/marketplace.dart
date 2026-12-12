import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'runner_widgets.dart';
import 'requester_home.dart';
import 'location_picker.dart';
import 'role_dashboard.dart';
import 'errand_card.dart';
import 'feed_sort.dart';
import 'details.dart';
import 'map_point_picker.dart';
import '../models/geo.dart';
import 'errand_map.dart';
import 'location_status.dart';
import 'page_widgets.dart';
import 'errand_status_filter.dart';
import 'design_tokens.dart';
import 'motion.dart';

class Marketplace extends StatefulWidget {
  const Marketplace({
    super.key,
    required this.store,
    required this.onPost,
    required this.onWallet,
    required this.onJobs,
    this.savedOnly = false,
    this.showModeSwitcher = false,
    this.onModeChanged,
  });
  final ErrandStore store;
  final VoidCallback onPost, onWallet, onJobs;
  final bool savedOnly, showModeSwitcher;
  final ValueChanged<bool>? onModeChanged;
  @override
  State<Marketplace> createState() => _MarketplaceState();
}

class _MarketplaceState extends State<Marketplace> {
  String category = 'All', sort = 'Newest', query = '';
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  bool refreshing = false;
  bool locating = false;
  String? locationError;
  int locationRevision = 0;
  late bool previousNearby;
  @override
  void initState() {
    super.initState();
    previousNearby = s.browseNearby;
    if (s.browsingPosition != null) sort = 'Nearest to me';
  }

  Future<bool> readPosition() async {
    if (locating) return false;
    final account = s.currentId;
    setState(() {
      locating = true;
      locationError = null;
    });
    try {
      final position = await s.maps.currentPosition();
      if (!mounted || account != s.currentId) return false;
      s.setBrowsingPosition(position);
      locationRevision++;
      return true;
    } on StateError catch (e) {
      if (mounted && account == s.currentId) {
        setState(() => locationError = e.message);
      }
      return false;
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> changeSort(String value) async {
    if (value == 'Nearest to me' &&
        s.browsingPosition == null &&
        !await readPosition()) {
      return;
    }
    if (mounted) setState(() => sort = value);
  }

  void showAllLocations() {
    s.setBrowseNearby(false);
    setState(() => locationError = null);
  }

  Future<void> viewLocation() async {
    final account = s.currentId;
    final point = s.browsingPosition;
    final place = await sheet<MapPlace>(
      context,
      MapPointPicker(
        services: s.maps,
        title: 'Your location',
        forBrowsing: true,
        initial: point,
        initialAddress: s.browsingPositionLabel ?? '',
      ),
    );
    if (!mounted || account != s.currentId || place == null) return;
    s.setBrowsingPosition(place.point, label: place.label);
    setState(() => locationRevision++);
  }

  Future<void> chooseNearby({bool changeLocation = false}) async {
    if (locating) return;
    final account = s.currentId;
    if (s.browsingPosition == null || changeLocation) {
      final choice = await sheet<String>(
        context,
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Find nearby errands',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close nearby location',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Text(
                'Choose where to search. Nearby uses distance to pickup pins, not the errand trip length.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, 'gps'),
                icon: const Icon(Icons.my_location),
                label: const Text('Use my location'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, 'map'),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Choose location on map'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || account != s.currentId || choice == null) return;
      if (choice == 'gps') {
        if (!await readPosition()) return;
      } else {
        final place = await sheet<MapPlace>(
          context,
          MapPointPicker(
            services: s.maps,
            title: 'Nearby search location',
            forBrowsing: true,
            initial: s.browsingPosition,
          ),
        );
        if (!mounted || account != s.currentId || place == null) return;
        s.setBrowsingPosition(place.point, label: place.label);
      }
    }
    if (!mounted || account != s.currentId) return;
    s.setBrowseNearby(true);
    setState(() {
      sort = 'Nearest to me';
      locationError = null;
    });
  }

  Widget browseScope() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(
            value: true,
            label: Text('Nearby', key: ValueKey('feed-scope-nearby')),
          ),
          ButtonSegment(
            value: false,
            label: Text('All locations', key: ValueKey('feed-scope-all')),
          ),
        ],
        showSelectedIcon: false,
        emptySelectionAllowed: true,
        selected: s.browseNearby
            ? {true}
            : s.browseArea == 'All locations'
            ? {false}
            : <bool>{},
        onSelectionChanged: locating
            ? null
            : (selection) {
                if (selection.isEmpty) return;
                if (selection.first) {
                  chooseNearby();
                } else {
                  showAllLocations();
                }
              },
      ),
      if (locating) const LinearProgressIndicator(),
      if (s.browseNearby) ...[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Within ', style: TextStyle(fontSize: 12)),
                DropdownButton<double>(
                  key: const ValueKey('nearby-radius'),
                  value: s.nearbyRadiusKm,
                  items: [
                    for (final km in [5.0, 10.0, 25.0])
                      DropdownMenuItem(
                        value: km,
                        child: Text('${km.toInt()} km'),
                      ),
                  ],
                  onChanged: locating ? null : (v) => s.setNearbyRadius(v!),
                ),
              ],
            ),
            TextButton(
              onPressed: locating
                  ? null
                  : () => chooseNearby(changeLocation: true),
              child: const Text('Change location'),
            ),
          ],
        ),
        Text(
          'Near ${s.browsingPositionLabel} · straight-line distance to pickup',
          style: const TextStyle(fontSize: 11, color: homeMuted),
        ),
        if (s.browsingPosition case final GeoPoint point) ...[
          LocationStatus(point: point),
          const SizedBox(height: 8),
          SizedBox(
            height: 170,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ErrandMap(
                key: ValueKey('browse-position-$locationRevision'),
                points: [point],
                deviceLocation: point is DeviceLocation ? point : null,
                focusZoom: 17,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: locating ? null : viewLocation,
            icon: const Icon(Icons.my_location, size: 16),
            label: const Text('View or refine my location'),
          ),
        ],
        if (s.runnerListingsEverywhere.any((e) => e.pickupPoint == null))
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Posts without pickup pins are available in All locations.',
              style: TextStyle(fontSize: 11, color: muted),
            ),
          ),
      ],
      const SizedBox(height: 12),
    ],
  );

  Future<void> refreshFeed() async {
    setState(() => refreshing = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    await s.reload();
    if (!mounted) return;
    setState(() => refreshing = false);
    s.refresh();
  }

  ErrandStore get s => widget.store;
  Widget livePostPreview() => Panel(
    key: const ValueKey('live-post-preview'),
    padding: 16,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Your live posts',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        for (final e in s.liveRequests) ...[
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final identity = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    e.area,
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              );
              final action = TextButton(
                onPressed: () => openDetails(context, s, e),
                child: const Text('View request'),
              );
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(13) > 18) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [identity, action],
                );
              }
              return Row(
                children: [
                  Expanded(child: identity),
                  action,
                ],
              );
            },
          ),
        ],
      ],
    ),
  );
  @override
  void didUpdateWidget(covariant Marketplace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (s.browseNearby && !previousNearby) sort = 'Nearest to me';
    previousNearby = s.browseNearby;
    if (sort == 'Nearest to me' && s.browsingPosition == null && !locating) {
      sort = 'Newest';
    }
  }

  List<Errand> get filtered {
    final list =
        (widget.savedOnly
                ? s.errands.where((e) => s.savedIds.contains(e.id))
                : s.runnerOpportunities)
            .where(
              (e) =>
                  (category == 'All' || category == e.category) &&
                  (e.title.toLowerCase().contains(query.trim().toLowerCase()) ||
                      e.description.toLowerCase().contains(
                        query.trim().toLowerCase(),
                      ) ||
                      e.pickup.toLowerCase().contains(
                        query.trim().toLowerCase(),
                      )),
            )
            .toList();
    list.sort(
      (a, b) => switch (sort) {
        'Highest Pay' => b.fee.compareTo(a.fee),
        'Newest' => b.postedAt.compareTo(a.postedAt),
        'Urgent' => (b.urgent ? 1 : 0).compareTo(a.urgent ? 1 : 0),
        'Nearest to me' => comparePickupDistance(a, b, s.browsingPosition),
        _ => a.distance.compareTo(b.distance),
      },
    );
    return list;
  }

  int get appliedFilters =>
      (category == 'All' ? 0 : 1) + (sort == 'Newest' ? 0 : 1);
  bool get hasFilters =>
      appliedFilters > 0 ||
      query.trim().isNotEmpty ||
      s.browseNearby ||
      s.browseArea != 'All locations';

  Future<void> openFilters() async {
    final account = s.currentId;
    final choice = await sheet<(String, String)>(
      context,
      RunnerFiltersSheet(category: category, sort: sort),
    );
    if (!mounted || choice == null || account != s.currentId) return;
    setState(() => category = choice.$1);
    await changeSort(choice.$2);
  }

  void clearFilters() {
    search.clear();
    setState(() {
      query = '';
      category = 'All';
      sort = 'Newest';
      locationError = null;
    });
    if (!widget.savedOnly) s.setBrowseNearby(false);
  }

  @override
  Widget build(BuildContext context) {
    final list = filtered;
    final unavailable = !widget.savedOnly && s.runnerListingsEverywhere.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.savedOnly) const PageTitle('Your saved errands', ''),
        if (!widget.savedOnly) ...[
          if (widget.showModeSwitcher) ...[
            Text('Hi, ${s.user.firstName}', style: AppText.heading),
            const SizedBox(height: AppSpace.sm),
            RoleModeSwitch(store: s, onChanged: widget.onModeChanged),
            const SizedBox(height: AppSpace.lg),
          ],
          RunnerFeedSummary(
            store: s,
            onJobs: widget.onJobs,
            onWallet: widget.onWallet,
          ),
          const SizedBox(height: 14),
        ],
        TextField(
          key: const ValueKey('feed-search'),
          controller: search,
          onChanged: (value) => setState(() => query = value),
          decoration: const InputDecoration(
            hintText: 'Search errands',
            prefixIcon: Icon(Icons.search),
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        if (!widget.savedOnly)
          AnimatedSize(
            alignment: Alignment.topCenter,
            duration: AppMotion.duration(context),
            curve: AppMotion.curve,
            child: browseScope(),
          ),
        Row(
          children: [
            if (!widget.savedOnly)
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: LocationPicker(store: s),
                ),
              ),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                key: const ValueKey('feed-filters'),
                onPressed: locating ? null : openFilters,
                icon: const Icon(Icons.tune_outlined, size: 18),
                label: Text(
                  appliedFilters == 0 ? 'Filters' : 'Filters ($appliedFilters)',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Refresh errands',
              onPressed: refreshing ? null : refreshFeed,
              icon: refreshing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, color: homeGreen),
            ),
          ],
        ),
        if (locationError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              locationError!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFAD5743)),
            ),
          ),
        if (sort == 'Nearest to me' && !s.browseNearby) ...[
          const SizedBox(height: 8),
          Text(
            'Closest pickups first, near ${s.browsingPositionLabel}. Posts without pins appear last.',
            style: const TextStyle(fontSize: 11, color: homeMuted),
          ),
          TextButton.icon(
            onPressed: locating
                ? null
                : () async {
                    if (await readPosition() && mounted) {
                      setState(() => sort = 'Nearest to me');
                    }
                  },
            icon: const Icon(Icons.my_location, size: 16),
            label: const Text('Update my location'),
          ),
          TextButton.icon(
            onPressed: locating ? null : viewLocation,
            icon: const Icon(Icons.map_outlined, size: 16),
            label: const Text('View location on map'),
          ),
        ],
        const SizedBox(height: 16),
        if (!widget.savedOnly && s.liveRequests.isNotEmpty) ...[
          livePostPreview(),
          const SizedBox(height: 16),
        ],
        Entrance(
          key: ValueKey((
            category,
            sort,
            refreshing,
            s.browseArea,
            s.browseNearby,
            s.nearbyRadiusKm,
            list.isEmpty,
          )),
          offset: 5,
          duration: AppSize.motion,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (list.isEmpty && !refreshing) ...[
                PageEmptyState(
                  widget.savedOnly && !hasFilters
                      ? 'No saved errands yet'
                      : unavailable
                      ? 'No errands available right now.'
                      : 'No matching errands',
                  hasFilters
                      ? 'Try a different search or clear your filters.'
                      : widget.savedOnly
                      ? 'Save an errand to revisit it here.'
                      : 'Check back for new requests.',
                  compact: true,
                  icon: Icons.search_outlined,
                ),
                if (hasFilters)
                  TextButton(
                    key: const ValueKey('clear-feed-filters'),
                    onPressed: clearFilters,
                    child: const Text('Clear filters'),
                  ),
              ],
              if (refreshing)
                const FeedSkeleton()
              else
                for (final errand in list) ...[
                  ErrandCard(store: s, errand: errand),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class MyErrands extends StatefulWidget {
  const MyErrands({super.key, required this.store, this.onFind});
  final ErrandStore store;
  final VoidCallback? onFind;
  @override
  State<MyErrands> createState() => _MyErrandsState();
}

List<Errand> filteredErrands(ErrandStore store, String stage) {
  if (store.currentId == null) return [];
  final runner = store.runnerMode;
  final source = runner ? store.jobs : store.requests;
  return source
      .where(
        (e) => stage == 'Active Jobs'
            ? !e.terminal
            : roleStage(e, runner) == stage,
      )
      .toList();
}

class _MyErrandsState extends State<MyErrands> {
  late String tab;
  late bool runner;
  @override
  void initState() {
    super.initState();
    runner = widget.store.runnerMode;
    tab = runner ? 'Active Jobs' : 'Posted';
  }

  @override
  void didUpdateWidget(covariant MyErrands oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (runner != widget.store.runnerMode) {
      runner = widget.store.runnerMode;
      tab = runner ? 'Active Jobs' : 'Posted';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final list = filteredErrands(s, tab);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageTitle('My Errands', ''),
        ErrandStatusFilter(
          store: s,
          selected: tab,
          onSelected: (status) => setState(() => tab = status),
        ),
        const SizedBox(height: 12),
        Entrance(
          key: ValueKey(tab),
          duration: AppSize.motion,
          offset: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (list.isEmpty) ...[
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .13).clamp(
                    12.0,
                    116.0,
                  ),
                ),
                PageEmptyState(
                  runner && tab == 'Active Jobs'
                      ? 'No active jobs yet'
                      : !runner && tab == 'Posted'
                      ? 'No posted errands yet'
                      : 'No ${tab.toLowerCase()} ${runner ? 'jobs' : 'errands'}',
                  runner && tab == 'Active Jobs'
                      ? 'Accepted errands will appear here.'
                      : runner
                      ? 'Jobs in this status will appear here.'
                      : 'Your requests will appear here as their status changes.',
                  compact: true,
                ),
                if (runner &&
                    tab == 'Active Jobs' &&
                    widget.onFind != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    child: FilledButton.icon(
                      onPressed: widget.onFind,
                      icon: const Icon(Icons.search),
                      label: const Text('Find an Errand'),
                    ),
                  ),
                ],
              ],
              for (final errand in list.take(10)) ...[
                CompactErrandCard(
                  store: s,
                  errand: errand,
                  runner: runner,
                  status: roleStage(errand, runner),
                ),
                const SizedBox(height: 12),
              ],
              if (list.length > 10)
                TextButton(
                  onPressed: () {
                    final stage = tab;
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ActivityListPage<Errand>(
                          title: stage,
                          listenable: s,
                          items: () => filteredErrands(s, stage),
                          itemBuilder: (_, errand) => CompactErrandCard(
                            store: s,
                            errand: errand,
                            runner: s.runnerMode,
                            status: roleStage(errand, s.runnerMode),
                          ),
                        ),
                      ),
                    );
                  },
                  child: Text('View all (${list.length})'),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }
}
