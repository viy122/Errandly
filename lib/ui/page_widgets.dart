import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'details.dart';
import 'components.dart' show categoryIcon;
import 'requester_home.dart';
import 'theme.dart';
import 'design_components.dart';
import 'design_tokens.dart';

class StatusPill extends StageBadge {
  const StatusPill(super.label, {super.key, super.icon});
}

class PageFilterRow extends StatelessWidget {
  const PageFilterRow({
    super.key,
    required this.children,
    this.distribute = false,
  });
  final bool distribute;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) =>
        distribute &&
            box.maxWidth >= MediaQuery.textScalerOf(context).scale(310)
        ? Row(children: [for (final child in children) Expanded(child: child)])
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 24),
            child: Row(
              children: [
                for (final child in children)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(120, box.maxWidth - 24),
                      ),
                      child: child,
                    ),
                  ),
              ],
            ),
          ),
  );
}

class PageEmptyState extends AppEmptyState {
  const PageEmptyState(
    super.title,
    super.message, {
    super.key,
    super.icon,
    super.compact,
  });
}

class CompactErrandCard extends StatelessWidget {
  const CompactErrandCard({
    super.key,
    required this.store,
    required this.errand,
    required this.runner,
    required this.status,
  });
  final ErrandStore store;
  final Errand errand;
  final bool runner;
  final String status;
  @override
  Widget build(BuildContext context) {
    final e = errand;
    final person = store.users[runner ? e.ownerId : e.runnerId];
    final action = e.terminal
        ? 'View details'
        : runner
        ? 'Continue job'
        : e.status == ErrandStatus.waiting
        ? 'Confirm receipt'
        : 'Track request';
    return HomeSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryMark(categoryIcon(e.category)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        Text(e.category, style: AppText.caption),
                        Text(
                          MaterialLocalizations.of(context)
                              .formatShortDate(e.postedAt.toLocal()),
                          style: AppText.caption,
                        ),
                      ],
                    ),
                    Text(e.title, style: AppText.section),
                  ],
                ),
              ),
            ],
          ),
          if (person != null) ...[
            const SizedBox(height: 8),
            Text(
              '${runner ? 'Requester' : 'Runner'}: ${person.name}',
              style: const TextStyle(fontSize: 12, color: homeMuted),
            ),
          ],
          if (!e.terminal &&
              e.progress >= 0 &&
              e.progress < progressLabels.length) ...[
            const SizedBox(height: 8),
            Text(
              runner
                  ? switch (e.progress) {
                      1 => 'Going to pickup',
                      2 => 'At pickup',
                      3 => 'Picked up',
                      4 => 'On the way',
                      5 => 'Arrived',
                      6 => 'Awaiting confirmation',
                      _ => progressLabels[e.progress],
                    }
                  : progressLabels[e.progress],
              key: ValueKey('job-step-${e.id}'),
              style: TextStyle(
                fontSize: runner ? 16 : 12,
                fontWeight: runner ? FontWeight.w600 : FontWeight.w400,
                color: homeGreen,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusPill(e.status == ErrandStatus.expired ? 'Expired' : status),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide.none,
                  foregroundColor: homeGreen,
                  backgroundColor: homeSage,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  textStyle: const TextStyle(
                    fontFamily: AppText.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onPressed: () => openDetails(context, store, e),
                icon: Icon(
                  e.terminal
                      ? Icons.article_outlined
                      : Icons.location_searching_outlined,
                  size: 18,
                ),
                label: Text(action),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Own route and controller for long histories; rows are built lazily.
class ActivityListPage<T> extends StatefulWidget {
  const ActivityListPage({
    super.key,
    required this.title,
    required this.listenable,
    required this.items,
    required this.itemBuilder,
    this.rowGap = 12,
    this.filters,
  });
  final double rowGap;
  final String title;
  final Listenable listenable;
  final List<T> Function() items;
  final Widget Function(BuildContext, T) itemBuilder;
  final Widget? filters;
  @override
  State<ActivityListPage<T>> createState() => _ActivityListPageState<T>();
}

class _ActivityListPageState<T> extends State<ActivityListPage<T>> {
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: errandlyPageTheme(),
    child: Builder(
      builder: (context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: homeInk,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: math.max(
            64,
            MediaQuery.textScalerOf(context).scale(18) * 2.4 + 16,
          ),
          title: Text(
            widget.title,
            maxLines: 2,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              if (widget.filters != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: widget.filters!,
                ),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.listenable,
                  builder: (context, _) {
                    final items = widget.items();
                    return ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context)
                          .copyWith(scrollbars: false),
                      child: Scrollbar(
                        controller: scroll,
                        thumbVisibility: true,
                        child: ListView.separated(
                          controller: scroll,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          itemCount: items.isEmpty ? 1 : items.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: widget.rowGap),
                          itemBuilder: (context, index) => items.isEmpty
                              ? const PageEmptyState(
                                  'Nothing here yet',
                                  'New activity will appear here.',
                                )
                              : widget.itemBuilder(context, items[index]),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
