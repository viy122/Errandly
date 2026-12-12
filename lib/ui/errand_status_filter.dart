import 'package:flutter/material.dart';

import '../state/errand_store.dart';
import 'components.dart' show sheet;
import 'requester_home.dart';
import 'role_dashboard.dart' show roleStage;

List<String> errandStatuses(bool runner) => runner
    ? const [
        'Active Jobs',
        'Accepted',
        'In Progress',
        'Awaiting Payment',
        'Completed',
        'Cancelled',
      ]
    : const [
        'Posted',
        'In Progress',
        'Awaiting Confirmation',
        'Completed',
        'Cancelled',
      ];

int _count(ErrandStore store, String status, bool runner) {
  if (store.currentId == null) return 0;
  final source = runner ? store.jobs : store.requests;
  return source
      .where(
        (errand) => status == 'Active Jobs'
            ? !errand.terminal
            : roleStage(errand, runner) == status,
      )
      .length;
}

class ErrandStatusFilter extends StatelessWidget {
  const ErrandStatusFilter({
    super.key,
    required this.store,
    required this.selected,
    required this.onSelected,
  });
  final ErrandStore store;
  final String selected;
  final ValueChanged<String> onSelected;

  Future<void> _open(BuildContext context) async {
    final runner = store.runnerMode;
    final account = store.currentId;
    final result = await sheet<String>(
      context,
      _StatusOptions(store: store, runner: runner, selected: selected),
    );
    if (context.mounted &&
        result != null &&
        store.currentId == account &&
        store.runnerMode == runner) {
      onSelected(result);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => OutlinedButton(
      key: const ValueKey('errand-status'),
      onPressed: () => _open(context),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: homeInk,
        side: const BorderSide(color: homeBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        minimumSize: const Size(double.infinity, 64),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: homeMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$selected (${_count(store, selected, store.runnerMode)})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.expand_more, size: 20),
        ],
      ),
    ),
  );
}

class _StatusOptions extends StatefulWidget {
  const _StatusOptions({
    required this.store,
    required this.runner,
    required this.selected,
  });
  final ErrandStore store;
  final bool runner;
  final String selected;

  @override
  State<_StatusOptions> createState() => _StatusOptionsState();
}

class _StatusOptionsState extends State<_StatusOptions> {
  final scroll = ScrollController();

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('errand-status-options'),
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Status',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: homeInk,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Close status options',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: homeInk),
            ),
          ],
        ),
      ),
      Flexible(
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) {
            final statuses = errandStatuses(widget.runner);
            return ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: Scrollbar(
                controller: scroll,
                thumbVisibility: true,
                thickness: 4,
                radius: const Radius.circular(8),
                child: ListView.separated(
                  controller: scroll,
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: statuses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final status = statuses[index];
                    final selected = widget.selected == status;
                    return Semantics(
                      key: ValueKey('status-option-$status'),
                      selected: selected,
                      child: Material(
                        color: selected ? homeSage : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).pop(status),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$status (${_count(widget.store, status, widget.runner)})',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: homeInk,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 20,
                                    child: selected
                                        ? const Icon(
                                            Icons.check,
                                            size: 20,
                                            color: homeGreen,
                                          )
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
