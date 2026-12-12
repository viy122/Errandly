import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/entities.dart';
import '../models/geo.dart';
import 'errand_store.dart';
import 'personal_preferences.dart';

/// Each run owns both its session and its preference storage. No shared
/// preferences, tokens, API calls or existing local fixtures are involved.
class _Memory implements PreferenceStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async {
    this.value = value;
  }
}

class ParcelRun {
  static const requester = 'pitch-mia', runner = 'pitch-nico';
  static const label = 'MIA • P-025';
  static const title = 'Deliver parcel P-025';
  static const pickup = 'UP Diliman, Quezon Hall';
  static const destination = 'Gonzalez Hall, Library desk';
  static const reward = 80.0;
  static const startingBalance = 120.0;
  final store = ErrandStore.presentation(
    preferences: PersonalPreferences(storage: _Memory()),
  );
  Errand get parcel => store.errands.single;

  Future<void> prepare() async {
    store.users[requester] = UserProfile(
      id: requester,
      name: 'Mia Reyes',
      email: 'mia@example.invalid',
      location: 'Quezon City',
      completed: 0,
    );
    store.users[runner] = UserProfile(
      id: runner,
      name: 'Nico Cruz',
      email: 'nico@example.invalid',
      location: 'Quezon City',
      completed: 0,
    );
    store.wallets[requester] = Wallet(500);
    store.wallets[runner] = Wallet(startingBalance);
    await store.preferences.setRole(runner, true);
    await store.demo(requester);
    final now = DateTime.now();
    // Use the next safe local 3 PM, including pitches just before 3 PM.
    final deadline = DateTime(
      now.year,
      now.month,
      now.day + (now.hour >= 14 ? 1 : 0),
      15,
    );
    await store.preferences.saveDraft(requester, {
      'postId': 'pitch-p025',
      'fields': [
        title,
        'Pick up the box labeled $label. I’m in class until 3 PM.',
        'Leave at the library desk and send a photo.',
        pickup,
        destination,
        'Quezon City',
        '0.8',
        '0',
        money(reward),
      ],
      'category': 'Delivery',
      'transport': 'On foot',
      'deadline': 'Choose date & time',
      'deadlineAt': deadline.toIso8601String(),
      'pickupPoint': const GeoPoint(14.6549, 121.0647).toJson(),
      'destinationPoint': const GeoPoint(14.6546, 121.0714).toJson(),
    });
  }

  WalletEntry get earning => store.transactions.singleWhere(
    (t) =>
        t.errandId == parcel.id &&
        t.userId == runner &&
        t.type == 'Runner Earnings',
  );

  void checkHold() {
    if (store.errands.length != 1 ||
        store.transactions.where((t) => t.type == 'Errand Payment').length !=
            1) {
      throw StateError(
        'Could not secure the wallet payment and publish the parcel.',
      );
    }
    final hold = store.transactions.singleWhere(
      (t) => t.type == 'Errand Payment',
    );
    if (hold.errandId != parcel.id ||
        hold.userId != requester ||
        hold.amount != -parcel.total ||
        store.wallets[requester]!.available != 500 - parcel.total ||
        parcel.fee != reward ||
        parcel.title != title ||
        parcel.deadline.hour != 15) {
      throw StateError('Check the parcel and secured payment.');
    }
  }

  void checkRelease() {
    checkHold();
    final wallet = store.wallets[runner]!;
    if (parcel.status != ErrandStatus.completed ||
        !parcel.handoffVerified ||
        parcel.proof('delivery') == null ||
        earning.amount != reward ||
        wallet.available != startingBalance + reward ||
        wallet.withdrawable != reward ||
        wallet.totalEarnings != reward ||
        earning.status != 'Completed') {
      throw StateError('The reward could not be verified.');
    }
  }
}

typedef Cue = (int, FutureOr<void> Function());

/// Absolute tenths of a second avoid accumulating animation/operation latency.
/// A single queue serializes actions. Rehearsal seeks replay the same validated
/// commands into a fresh run, with rendering transitions hidden during catch-up.
class PresentationController extends ChangeNotifier {
  PresentationController(this.prepare, this.cues);
  final Future<void> Function() prepare;
  final List<Cue> cues;
  Timer? _timer;
  int elapsed = 0, _next = 0;
  bool preparing = true, busy = false, _disposed = false, manual = false;
  String? error;
  bool get playing => _timer != null;
  bool get done => elapsed == 700 && _next == cues.length;
  int get phase => elapsed < 200
      ? 0
      : elapsed < 430
      ? 1
      : 2;
  static const starts = [0, 200, 430];

  void pause() {
    _timer?.cancel();
    _timer = null;
    if (!_disposed) notifyListeners();
  }

  void resume() {
    if (_disposed || playing || preparing || done || error != null) return;
    if (manual) {
      unawaited(seek(elapsed));
      return;
    }
    final base = elapsed;
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      elapsed = (base + timer.tick).clamp(0, 700);
      if (!busy && _next < cues.length && cues[_next].$1 <= elapsed) {
        unawaited(_run());
      }
      if (done) pause();
      if (!_disposed) notifyListeners();
    });
    notifyListeners();
  }

  Future<void> seek(int target, {bool play = true}) async {
    if (_disposed || busy) return;
    pause();
    busy = preparing = true;
    error = null;
    manual = false;
    elapsed = target;
    _next = 0;
    notifyListeners();
    try {
      await prepare();
      if (!_disposed) await _drain();
    } catch (e) {
      _fail(e);
    } finally {
      busy = preparing = false;
      if (!_disposed) {
        notifyListeners();
        if (play && error == null) resume();
      }
    }
  }

  Future<void> _run() async {
    busy = true;
    try {
      await _drain();
    } catch (e) {
      _fail(e);
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _drain() async {
    while (!_disposed &&
        (preparing || playing) &&
        _next < cues.length &&
        cues[_next].$1 <= elapsed) {
      await cues[_next].$2();
      _next++;
    }
  }

  void _fail(Object e) {
    error = e is StateError
        ? e.message
        : 'Unable to finish this step. Please retry.';
    debugPrint('Presentation cue $_next failed: $e');
    pause();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
