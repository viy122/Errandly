import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/entities.dart';
import '../models/geo.dart';
import '../models/proof_image.dart';
import '../state/presentation_controller.dart';
import 'app.dart';
import 'bottom_navigation.dart';
import 'components.dart';
import 'details.dart';
import 'errand_card.dart';
import 'motion.dart';
import 'page_widgets.dart';
import 'pin_input.dart';
import 'proof_uploads.dart';
import 'task_progress.dart';
import 'theme.dart';
import 'transaction_receipt.dart';
import 'wallet_page.dart';
import 'wallet_surface.dart';

part 'presentation_sequence.dart';

class PresentationButton extends StatelessWidget {
  const PresentationButton({super.key});

  Future<void> _start(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final start = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Live Presentation Demo'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Experience how an errand goes from posting to delivery and completed payment.',
              ),
              SizedBox(height: 16),
              Text(
                'Duration: 1 minute and 10 seconds.',
                style: TextStyle(fontWeight: FontWeight.w700, color: teal),
              ),
              SizedBox(height: 8),
              Text(
                'Payments and identity verification are simulated. No real money moves.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start Demo'),
          ),
        ],
      ),
    );
    if (start == true && context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const LivePresentation(),
          fullscreenDialog: true,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Entrance(
    offset: 5,
    duration: const Duration(milliseconds: 260),
    child: IconButton.filledTonal(
      tooltip: 'Live Presentation Demo',
      style: IconButton.styleFrom(
        backgroundColor: pale,
        foregroundColor: teal,
        minimumSize: const Size.square(44),
      ),
      onPressed: () => _start(context),
      icon: const Icon(Icons.play_arrow_rounded, size: 25),
    ),
  );
}

class LivePresentation extends StatefulWidget {
  const LivePresentation({super.key});
  @override
  State<LivePresentation> createState() => _LivePresentationState();
}

class _LivePresentationState extends State<LivePresentation>
    with WidgetsBindingObserver {
  late final playback = PresentationController(_prepare, _cues);
  GlobalKey<NavigatorState> nav = GlobalKey();
  final stage = GlobalKey();
  ParcelRun? session;
  ParcelRun get run => session!;
  late SelectedProof photo;
  String? handoffCode;
  bool collapsed = false;
  Rect? highlight;
  String? feedback;
  Timer? clearHighlight, clearFeedback;
  Widget? _sessionView;

  void _update(VoidCallback change) => setState(change);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(playback.seek(0));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      playback.pause();
    }
  }

  Future<void> _prepare() async {
    clearHighlight?.cancel();
    clearFeedback?.cancel();
    final data = await rootBundle.load('assets/parcel.jpg');
    photo = SelectedProof(
      name: 'MIA-P-025.jpg',
      bytes: Uint8List.sublistView(data),
    );
    if (!mounted) return;
    Object? imageError;
    await precacheImage(
      MemoryImage(photo.bytes),
      context,
      onError: (error, _) => imageError = error,
    );
    if (imageError != null) {
      throw StateError('Could not load the parcel photo.');
    }
    final next = ParcelRun();
    await next.prepare();
    if (!mounted) {
      next.store.dispose();
      return;
    }
    final old = session;
    setState(() {
      session = next;
      handoffCode = feedback = null;
      highlight = null;
      nav = GlobalKey();
      _sessionView = _screen(context);
    });
    await WidgetsBinding.instance.endOfFrame;
    old?.store.dispose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    playback.dispose();
    clearHighlight?.cancel();
    clearFeedback?.cancel();
    session?.store.dispose();
    super.dispose();
  }

  void _success(String message) {
    if (playback.preparing || !mounted) return;
    clearFeedback?.cancel();
    setState(() => feedback = message);
    clearFeedback = Timer(const Duration(milliseconds: 1650), () {
      if (mounted) setState(() => feedback = null);
    });
  }

  void _exit() => Navigator.pop(context);

  Widget _screen(BuildContext context) {
    final store = run.store;
    return Theme(
      data: errandlyTheme(),
      child: ScaffoldMessenger(
        key: ObjectKey(nav),
        child: Entrance(
          offset: 4,
          duration: const Duration(milliseconds: 210),
          child: Navigator(
            key: nav,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => ListenableBuilder(
                listenable: store,
                builder: (_, _) => store.currentId == null
                    ? Center(
                        child: FilledButton(
                          onPressed: () => playback.seek(0),
                          child: const Text('Restart demo'),
                        ),
                      )
                    : Shell(store: store),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    color: canvas,
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListenableBuilder(
            listenable: playback,
            builder: (context, _) => Column(
              children: [
                _controls(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        size: box.biggest,
                        disableAnimations:
                            playback.preparing ||
                            MediaQuery.disableAnimationsOf(context),
                      ),
                      child: Stack(
                        key: stage,
                        fit: StackFit.expand,
                        clipBehavior: Clip.hardEdge,
                        children: [
                          if (session != null)
                            Listener(
                              onPointerDown: (_) {
                                if (!playback.playing) playback.manual = true;
                              },
                              child: AbsorbPointer(
                                absorbing: playback.playing || playback.busy,
                                child: _sessionView,
                              ),
                            ),
                          if (highlight case final rect?)
                            Positioned.fromRect(
                              rect: rect,
                              child: IgnorePointer(
                                child: TweenAnimationBuilder<double>(
                                  key: ObjectKey(rect),
                                  tween: Tween(begin: 0, end: 1),
                                  duration: const Duration(milliseconds: 740),
                                  builder: (_, t, _) => Opacity(
                                    opacity: (1 - t * t),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: teal.withValues(alpha: .08),
                                        border: Border.all(
                                          color: teal,
                                          width: 2,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Center(
                                        child: Transform.scale(
                                          scale: .55 + t,
                                          child: const CircleAvatar(
                                            radius: 13,
                                            backgroundColor: Color(0x5577CBA8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (feedback != null && !playback.preparing)
                            Positioned(
                              top: 8,
                              left: 18,
                              right: 18,
                              child: IgnorePointer(
                                child: Center(
                                  child: Entrance(
                                    key: ValueKey(feedback),
                                    offset: 5,
                                    child: Material(
                                      color: forest,
                                      borderRadius: BorderRadius.circular(20),
                                      elevation: 3,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        child: Text(
                                          '✓  $feedback',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (playback.preparing)
                            const ColoredBox(
                              color: canvas,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          if (playback.error != null)
                            ColoredBox(
                              color: const Color(0x66142C22),
                              child: Center(
                                child: AlertDialog(
                                  title: const Text('Demo paused'),
                                  content: SingleChildScrollView(
                                    child: Text(playback.error!),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: _exit,
                                      child: const Text('Exit'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          playback.seek(playback.elapsed),
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _controls() {
    final p = playback;
    final seconds = p.elapsed ~/ 10;
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final role = session?.store.runnerMode == true ? 'Runner' : 'Requester';
    Widget button(String label, IconData icon, VoidCallback? onTap) =>
        IconButton(
          tooltip: label,
          onPressed: onTap,
          icon: Icon(icon, size: 21),
          constraints: const BoxConstraints.tightFor(width: 42, height: 44),
          padding: EdgeInsets.zero,
          color: Colors.white,
          disabledColor: Colors.white38,
        );
    final toggle = button(
      p.done
          ? 'Replay'
          : p.playing
          ? 'Pause'
          : 'Resume',
      p.done
          ? Icons.replay
          : p.playing
          ? Icons.pause_rounded
          : Icons.play_arrow_rounded,
      p.preparing || p.error != null
          ? null
          : p.done
          ? () => p.seek(0)
          : p.playing
          ? p.pause
          : p.resume,
    );
    return SizedBox(
      width: collapsed ? 178 : double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
        child: Material(
          color: forest,
          elevation: 2,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (!collapsed) ...[
                    button(
                      'Previous phase',
                      Icons.skip_previous_rounded,
                      p.busy || p.phase == 0
                          ? null
                          : () => p.seek(
                              PresentationController.starts[p.phase - 1],
                              play: p.playing || p.done,
                            ),
                    ),
                    toggle,
                    button(
                      'Next phase',
                      Icons.skip_next_rounded,
                      p.busy || p.phase == 2
                          ? null
                          : () => p.seek(
                              PresentationController.starts[p.phase + 1],
                              play: p.playing,
                            ),
                    ),
                  ] else
                    toggle,
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          Text(
                            role,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '$time / 1:10',
                            style: const TextStyle(
                              color: Color(0xFFBCEAD7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!collapsed)
                    button(
                      'Restart demo',
                      Icons.restart_alt,
                      p.busy ? null : () => p.seek(0),
                    ),
                  button(
                    collapsed ? 'Expand controls' : 'Collapse controls',
                    collapsed ? Icons.unfold_more : Icons.unfold_less,
                    () => setState(() => collapsed = !collapsed),
                  ),
                  if (!collapsed) button('Exit demo', Icons.close, _exit),
                ],
              ),
              LinearProgressIndicator(
                value: p.elapsed / 700,
                minHeight: 3,
                color: amber,
                backgroundColor: Colors.white12,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
