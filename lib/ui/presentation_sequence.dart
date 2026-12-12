part of 'presentation.dart';

/// Resolve actions only in this presentation's nested Navigator. Stable keys
/// let automation use the enabled callbacks and the same validators as a tap.
extension _Sequence on _LivePresentationState {
  Element _find(bool Function(Widget) matches, Object name) {
    Element? result;
    void visit(Element node) {
      if (result != null) return;
      if (matches(node.widget)) {
        result = node;
        return;
      }
      node.visitChildElements(visit);
    }

    nav.currentContext?.visitChildElements(visit);
    if (result == null) throw StateError('Could not open $name.');
    return result!;
  }

  Element _key(String name) =>
      _find((widget) => widget.key == ValueKey(name), name);
  Element _type<T extends Widget>() => _find((widget) => widget is T, T);
  Future<void> _frame() => WidgetsBinding.instance.endOfFrame;

  Future<void> _focus(Element target, [double alignment = .45]) async {
    await Scrollable.ensureVisible(
      target,
      alignment: alignment,
      duration: playback.preparing || MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
    if (!mounted ||
        playback.preparing ||
        !target.mounted ||
        !playback.playing) {
      return;
    }
    final box = target.findRenderObject() as RenderBox;
    final surface = stage.currentContext!.findRenderObject() as RenderBox;
    final rect = (box.localToGlobal(Offset.zero, ancestor: surface) & box.size)
        .inflate(2)
        .intersect(Offset.zero & surface.size);
    if (rect.isEmpty) return;
    clearHighlight?.cancel();
    _update(() => highlight = rect);
    clearHighlight = Timer(const Duration(milliseconds: 770), () {
      if (mounted) _update(() => highlight = null);
    });
  }

  Future<void> _press(String name) async {
    final button = _key(name).widget;
    if (button is AsyncActionButton && button.enabled) {
      await button.onPressed();
    } else if (button is ButtonStyleButton && button.onPressed != null) {
      button.onPressed!();
    } else {
      throw StateError('This action is not available yet.');
    }
    await _frame();
  }

  Future<void> _navigate(int page) async {
    final bar =
        _type<ErrandlyBottomNavigation>().widget as ErrandlyBottomNavigation;
    bar.onNavigate(page);
    await _frame();
    if (page == 2) await _frame(); // Restore the session's saved draft.
  }

  Future<void> _account(String id) async {
    await run.store.demo(id);
    if (!mounted) return;
    if (id == ParcelRun.runner && run.parcel.available) {
      run.store.setBrowsingPosition(
        const GeoPoint(14.6555, 121.065),
        label: 'UP Diliman',
      );
    }
    if (run.store.currentId != id ||
        run.store.runnerMode != (id == ParcelRun.runner)) {
      throw StateError('Could not switch demo accounts.');
    }
    clearHighlight?.cancel();
    clearFeedback?.cancel();
    _update(() {
      nav = GlobalKey();
      _sessionView = _screen(context);
      highlight = null;
      feedback = null;
    });
    await _frame();
  }

  Future<void> _details() async {
    unawaited(
      sheet<void>(
        _type<Shell>(),
        TaskDetails(
          store: run.store,
          errand: run.parcel,
          proofPicker: () async => photo,
        ),
        showDragHandle: !run.store.runnerMode,
      ),
    );
    await _frame();
  }

  Future<void> _switchDetails(String id) async {
    await _account(id);
    if (mounted) await _details();
  }

  Future<void> _advance(int expected) async {
    await _press('job-advance');
    if (run.parcel.progress != expected) {
      throw StateError('Could not update this job.');
    }
    if (expected == 3) _success('Parcel picked up');
  }

  void _dismiss() {
    if (nav.currentState?.canPop() != true) {
      throw StateError('Could not return to the errand.');
    }
    nav.currentState!.pop();
  }

  void _openPhoto() {
    final proof = run.parcel.proof('delivery');
    if (run.store.currentId != ParcelRun.requester || proof?.bytes == null) {
      throw StateError('No delivery photo to review.');
    }
    unawaited(
      sheet<void>(
        _type<ProofThumbnail>(),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  proof!.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(proof.bytes!),
                ),
                const SizedBox(height: 12),
                Text(run.parcel.destination),
                Text(
                  proof.name,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _readCode() {
    if (run.store.currentId != ParcelRun.requester ||
        run.parcel.proof('delivery') == null ||
        run.parcel.pin?.length != 6) {
      throw StateError('Please review the handoff.');
    }
    handoffCode = run.parcel.pin;
  }

  void _digit(int n) {
    final field = _type<CompletionPinInput>().widget as CompletionPinInput;
    field.controller.text = handoffCode!.substring(0, n);
  }

  List<Cue> get _cues => [
    // 0:00–0:20. Validate each of the five posting-wizard steps.
    (12, () => _focus(_key('nav-2'))),
    (19, () => _navigate(2)),
    (26, () => _focus(_key('post-essentials'), .05)),
    (40, () => _press('post-continue')),
    (47, () => _focus(_key('post-stops'), .05)),
    (65, () => _press('post-continue')),
    (72, () => _focus(_key('post-deadline'), .5)),
    (91, () => _focus(_key('post-continue'))),
    (97, () => _press('post-continue')),
    (104, () => _focus(_key('post-pricing'))),
    (126, () => _focus(_key('post-continue'))),
    (132, () => _press('post-continue')),
    (139, () => _focus(_key('post-payment'))),
    (156, () => _focus(_key('post-publish'))),
    (
      163,
      () async {
        await _press('post-publish');
        run.checkHold();
        _success('Published · ${money(run.parcel.total)} CY secured');
      },
    ),
    (174, () => _navigate(1)),
    (178, () => _focus(_type<CompactErrandCard>())),
    (183, _details),
    (189, () => _focus(_key('secured-summary'), .65)),

    // 0:20–0:43. The same job stays in memory across authenticated demo roles.
    (200, () => _account(ParcelRun.runner)),
    (210, () => _focus(_type<ErrandCard>())),
    (230, _details),
    (236, () => _focus(_key('runner-route-card'), .72)),
    (253, () => _focus(_key('job-accept'))),
    (260, () => _press('job-accept')),
    (271, () => _focus(_key('job-confirm-accept'))),
    (
      278,
      () async {
        await _press('job-confirm-accept');
        if (run.parcel.runnerId != ParcelRun.runner) {
          throw StateError('Could not accept this errand.');
        }
        _success('Errand accepted');
      },
    ),
    (284, () => _focus(_key('job-advance'), .65)),
    (290, () => _advance(1)),
    (295, () => _focus(_key('job-advance'), .65)),
    (301, () => _advance(2)),
    (306, () => _focus(_key('job-advance'), .65)),
    (312, () => _advance(3)),
    (329, () => _switchDetails(ParcelRun.requester)),
    (334, () => _focus(_type<TaskProgress>())),
    (352, () => _switchDetails(ParcelRun.runner)),
    (357, () => _focus(_key('job-advance'), .65)),
    (363, () => _advance(4)),
    (367, () => _focus(_key('job-advance'), .65)),
    (373, () => _advance(5)),
    (379, () => _focus(_key('choose-delivery'))),
    (386, () => _press('choose-delivery')),
    (389, () => _focus(_type<ProofUploadPanel>())),
    (407, () => _focus(_key('proof-save'))),
    (
      414,
      () async {
        await _press('proof-save');
        if (run.parcel.proof('delivery')?.bytes == null) {
          throw StateError('Photo upload failed.');
        }
        _success('Photo saved · Awaiting handoff');
      },
    ),

    // 0:43–1:10. The requester sees the code. Only the assigned runner
    // can verify it, then only the requester can authorize the release.
    (430, () => _switchDetails(ParcelRun.requester)),
    (436, () => _focus(_type<ProofThumbnail>())),
    (444, _openPhoto),
    (488, _dismiss),
    (494, () => _focus(_key('handoff-code'))),
    (509, _readCode),
    (515, () => _switchDetails(ParcelRun.runner)),
    (521, () => _focus(_type<CompletionPinInput>())),
    for (var n = 1; n <= 6; n++) (525 + n * 2, () => _digit(n)),
    (541, () => _focus(_key('handoff-verify'))),
    (
      548,
      () async {
        await _press('handoff-verify');
        if (!run.parcel.handoffVerified ||
            run.parcel.status != ErrandStatus.waiting) {
          throw StateError('Handoff verification failed.');
        }
      },
    ),
    (565, () => _switchDetails(ParcelRun.requester)),
    (571, () => _focus(_key('handoff-complete'), .75)),
    (
      587,
      () async {
        await _press('handoff-complete');
        run.checkRelease();
      },
    ),
    (612, _dismiss),
    (618, () => _focus(_type<TaskProgress>())),
    (631, () => _account(ParcelRun.runner)),
    (635, () => _focus(_key('nav-3'))),
    (641, () => _navigate(3)),
    (646, () => _focus(_type<BalanceBanner>())),
    (664, () => _focus(_type<WalletEntryCard>())),
    (
      681,
      () {
        run.checkRelease();
        unawaited(
          sheet<void>(
            _type<WalletEntryCard>(),
            TransactionReceipt(store: run.store, entry: run.earning),
          ),
        );
      },
    ),
    (690, () => _focus(_key('receipt-amount'), .3)),
  ];
}
