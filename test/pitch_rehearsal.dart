import 'package:errandly/ui/presentation.dart';
import 'package:errandly/ui/transaction_receipt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = LiveTestWidgetsFlutterBinding();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('one real-time rehearsal', (tester) async {
    await binding.setSurfaceSize(const Size(375, 812));
    await tester.pumpWidget(const MaterialApp(home: LivePresentation()));
    final clock = Stopwatch()..start();
    while (find.byTooltip('Pause').evaluate().isEmpty &&
        clock.elapsed.inSeconds < 8) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byTooltip('Pause'), findsOneWidget);
    clock.reset();
    while (find.byTooltip('Replay').evaluate().isEmpty &&
        clock.elapsed.inSeconds < 75) {
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Demo paused'), findsNothing);
    }
    clock.stop();
    debugPrint('Elapsed playback: ${clock.elapsedMilliseconds} ms');
    expect(find.byType(TransactionReceipt), findsOneWidget);
    expect(clock.elapsedMilliseconds, inInclusiveRange(69500, 71300));
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 2)));
}
