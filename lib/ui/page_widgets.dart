import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../state/errand_store.dart';
import 'details.dart';
import 'requester_home.dart';
import 'theme.dart';
import 'design_components.dart';
import 'design_tokens.dart';

class StatusPill extends AppStatusBadge {
  const StatusPill(super.label, {super.key, super.icon});
}

class PageFilterRow extends StatelessWidget {
  const PageFilterRow({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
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
          Text(
            e.title,
            style: const TextStyle(
              fontSize: 17,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: homeInk,
            ),
          ),
          if (!runner || e.terminal) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: StatusPill(status)),
          ],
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
          if (runner && !e.terminal) ...[
            const SizedBox(height: 4),
            Text(
              status,
              style: const TextStyle(fontSize: 11, color: homeMuted),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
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
    this.filters,
  });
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
                              const SizedBox(height: 12),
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
