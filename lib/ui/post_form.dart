import 'dart:async';

import 'package:flutter/material.dart';

import '../models/entities.dart';
import '../models/wallet_rates.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'motion.dart';
import '../models/geo.dart';
import 'map_point_picker.dart';
import 'errand_map.dart';
import 'payment_choices.dart';
import 'onboarding_scaffold.dart';
import 'design_tokens.dart';
import 'design_components.dart';
import 'wizard_widgets.dart';
import 'account.dart' show openWalletAction;

class PostForm extends StatefulWidget {
  const PostForm({
    super.key,
    required this.store,
    required this.onPublished,
    this.onExit,
  });
  final ErrandStore store;
  final VoidCallback onPublished;
  final VoidCallback? onExit;
  @override
  State<PostForm> createState() => _PostFormState();
}

class _PostFormState extends State<PostForm> {
  Timer? _draftTimer;
  bool _edited = false,
      _restoring = false,
      _published = false,
      _publishing = false;
  String? _draftMessage, _postError;
  late final String _draftOwner;
  String _postId = 'e${DateTime.now().microsecondsSinceEpoch}';
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  bool _restored = false, _leaving = false, _reviewEditing = false;
  static const stages = [
    'Errand details',
    'Pickup and delivery',
    'Schedule and instructions',
    'Budget',
    'Review and secure payment',
  ];
  final title = TextEditingController(),
      description = TextEditingController(),
      instructions = TextEditingController(),
      pickup = TextEditingController(),
      destination = TextEditingController(),
      area = TextEditingController(),
      distance = TextEditingController(text: '5'),
      budget = TextEditingController(text: '50'),
      fee = TextEditingController(text: '40');
  int step = 0;
  String category = 'Purchase',
      deadline = 'In 4 hours',
      transport = 'Motorcycle',
      payment = 'Errandly Wallet';
  String budgetPayment = 'GCash Simulation';
  DateTime deadlineAt = DateTime.now().add(const Duration(hours: 4));
  bool urgent = false;
  GeoPoint? pickupPoint, destinationPoint;
  String distanceSource = 'manual';
  double? routeSeconds;
  List<GeoPoint> routeLine = [];
  bool routeWorking = false;
  String? routeError;
  int routeVersion = 0;
  List<TextEditingController> get _controllers => [
    title,
    description,
    instructions,
    pickup,
    destination,
    area,
    distance,
    budget,
    fee,
  ];
  Map<String, dynamic> get _snapshot => {
    'wizardVersion': 2,
    'postId': _postId,
    'fields': _controllers.map((c) => c.text).toList(),
    'step': step,
    'category': category,
    'deadline': deadline,
    'deadlineAt': deadlineAt.toIso8601String(),
    'transport': transport,
    'payment': payment,
    'budgetPayment': budgetPayment,
    'urgent': urgent,
    'pickupPoint': pickupPoint?.toJson(),
    'destinationPoint': destinationPoint?.toJson(),
    'distanceSource': distanceSource,
    'routeSeconds': routeSeconds,
    'routeLine': routeLine.map((p) => p.toJson()).toList(),
    'preferredRunnerId': widget.store.preferredRunnerId,
  };
  @override
  void initState() {
    super.initState();
    _draftOwner = widget.store.currentId!;
    for (final c in _controllers) {
      c.addListener(_changed);
    }
    unawaited(_restoreDraft());
  }

  Future<void> _restoreDraft() async {
    await widget.store.preferences.load();
    if (!mounted || _edited || _published) return;
    final data = widget.store.preferences.draftFor(_draftOwner);
    if (data == null) return;
    _restoring = true;
    final fields = data['fields'];
    if (fields is List && fields.length == _controllers.length) {
      for (var i = 0; i < fields.length; i++) {
        _controllers[i].text = fields[i].toString();
      }
    }
    _postId = data['postId'] as String? ?? _postId;
    final savedStep = (data['step'] as int?) ?? 0;
    step = data['wizardVersion'] == 2
        ? savedStep.clamp(0, 4)
        : [0, 3, 4][savedStep.clamp(0, 2)];
    category = categories.contains(data['category'])
        ? data['category']
        : 'Purchase';
    transport = travelMethods.contains(data['transport'])
        ? data['transport']
        : 'Motorcycle';
    deadline = data['deadline'] as String? ?? 'In 4 hours';
    deadlineAt = DateTime.tryParse(data['deadlineAt'] ?? '') ?? deadlineAt;
    budgetPayment = data['budgetPayment'] as String? ?? budgetPayment;
    urgent = data['urgent'] == true;
    pickupPoint = GeoPoint.parse(data['pickupPoint']);
    destinationPoint = GeoPoint.parse(data['destinationPoint']);
    distanceSource = data['distanceSource'] as String? ?? 'manual';
    routeSeconds = (data['routeSeconds'] as num?)?.toDouble();
    routeLine = (data['routeLine'] as List? ?? [])
        .map(GeoPoint.parse)
        .whereType<GeoPoint>()
        .toList();
    final preferred = data['preferredRunnerId'];
    if (preferred is String && widget.store.users.containsKey(preferred)) {
      widget.store.preferredRunnerId = preferred;
    }
    _restoring = false;
    setState(() => _restored = true);
    if (_roadMethod &&
        pickupPoint != null &&
        destinationPoint != null &&
        distanceSource != 'osrm_driving') {
      unawaited(calculateRoute());
    }
  }

  void _changed() {
    if (_restoring || _published) return;
    _edited = true;
    _draftTimer?.cancel();
    final snapshot = _snapshot;
    _draftTimer = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_saveDraft(snapshot)),
    );
  }

  Future<bool> _saveDraft(Map<String, dynamic> data) async {
    try {
      await widget.store.preferences.saveDraft(_draftOwner, data);
      if (mounted && !_published) {
        setState(() => _draftMessage = null);
      }
      return true;
    } on StateError {
      if (mounted) {
        setState(
          () => _draftMessage =
              'Could not save this draft on your device. Keep this form open.',
        );
      }
      return false;
    }
  }

  Future<void> _discardDraft() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this draft?'),
        content: const Text(
          'This clears the current form. Published errands are unaffected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep draft'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard draft'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    _draftTimer?.cancel();
    try {
      await widget.store.preferences.saveDraft(_draftOwner, null);
    } on StateError {
      if (mounted) {
        setState(
          () => _draftMessage =
              'Could not discard the saved draft. Please try again.',
        );
      }
      return;
    }
    _published =
        true; // Suppress the dispose-time draft save after explicit discard.
    if (mounted) _exit();
  }

  void _exit() {
    if (widget.onExit != null) {
      widget.onExit!();
    } else {
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    }
  }

  Future<void> saveAndExit() async {
    if (_working) return;
    FocusScope.of(context).unfocus();
    if (!_edited && widget.store.preferences.draftFor(_draftOwner) == null) {
      _exit();
      return;
    }
    _draftTimer?.cancel();
    setState(() => _leaving = true);
    final saved = await _saveDraft(_snapshot);
    if (!mounted) return;
    setState(() => _leaving = false);
    if (saved) {
      _edited = false;
      _exit();
    }
  }

  void goTo(int target, {bool editing = false}) {
    if (_working) return;
    FocusScope.of(context).unfocus();
    setState(() {
      step = target;
      _reviewEditing = editing;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    _changed();
  }

  void back() {
    if (_working) return;
    if (step > 0) {
      goTo(_reviewEditing ? 4 : step - 1);
    } else {
      unawaited(saveAndExit());
    }
  }

  bool get _working => _publishing || _leaving || widget.store.busy;
  bool get _roadMethod => ['Car', 'Motorcycle'].contains(transport);

  double parsedAmount(String text) {
    final value = double.tryParse(text);
    return value != null && value.isFinite && value >= 0 ? value : 0;
  }

  double get service => WalletRates.serviceFee(parsedAmount(fee.text));
  double get promo => widget.store.wallet.activePromo.clamp(0, 5).toDouble();
  double get total => parsedAmount(fee.text) + service - promo;
  @override
  void dispose() {
    _draftTimer?.cancel();
    if (_edited && !_published) unawaited(_saveDraft(_snapshot));
    for (final c in [
      title,
      description,
      instructions,
      budget,
      fee,
      pickup,
      destination,
      area,
      distance,
    ]) {
      c.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  void next() {
    if (_working || (step == 1 && routeWorking)) return;
    if (!validateAndReveal(form)) return;
    if (step == 2 && !deadlineAt.isAfter(DateTime.now())) {
      toast(context, 'Choose a future deadline.');
      return;
    }
    goTo(_reviewEditing ? 4 : step + 1);
  }

  int? get _invalidStep {
    if (title.text.trim().isEmpty || description.text.trim().isEmpty) return 0;
    final km = double.tryParse(distance.text);
    if (pickup.text.trim().isEmpty ||
        destination.text.trim().isEmpty ||
        area.text.trim().isEmpty ||
        km == null ||
        !km.isFinite ||
        km <= 0) {
      return 1;
    }
    if (!deadlineAt.isAfter(DateTime.now())) return 2;
    final cost = double.tryParse(budget.text), pay = double.tryParse(fee.text);
    if (cost == null ||
        !cost.isFinite ||
        cost < 0 ||
        pay == null ||
        !pay.isFinite ||
        pay <= 0) {
      return 3;
    }
    return null;
  }

  Future<void> publish() async {
    if (routeWorking ||
        _working ||
        _published ||
        widget.store.currentId != _draftOwner) {
      return;
    }
    final invalid = _invalidStep;
    if (invalid != null) {
      goTo(invalid, editing: true);
      toast(
        context,
        invalid == 2
            ? 'Choose a future deadline.'
            : 'Check the highlighted step before posting.',
      );
      return;
    }
    if (widget.store.wallet.available < total) {
      toast(context, 'Add funds to your wallet before posting.');
      return;
    }
    setState(() {
      _publishing = true;
      _postError = null;
    });
    _draftTimer?.cancel();
    await _saveDraft(_snapshot);
    if (!mounted || widget.store.currentId != _draftOwner) {
      _publishing = false;
      return;
    }
    final e = Errand(
      id: _postId,
      ownerId: widget.store.currentId!,
      title: title.text.trim(),
      category: category,
      description: description.text.trim(),
      pickup: pickup.text.trim(),
      destination: destination.text.trim(),
      area: area.text.trim(),
      transport: transport,
      budget: double.parse(budget.text),
      fee: double.parse(fee.text),
      distance: double.parse(distance.text) * 1000,
      pickupPoint: pickupPoint,
      destinationPoint: destinationPoint,
      distanceSource: distanceSource,
      routeSeconds: routeSeconds,
      deadline: deadlineAt,
      urgent: urgent,
      instructions: instructions.text.trim().isEmpty
          ? 'Message me on arrival, please.'
          : instructions.text.trim(),
    )..promoDiscount = promo;
    try {
      await widget.store.post(e, payment, budgetMethod: budgetPayment);
      _published = true;
      try {
        await widget.store.preferences.saveDraft(_draftOwner, null);
      } on StateError {
        /* The saved post ID prevents a retry from charging twice. */
      }
      if (mounted) {
        toast(
          context,
          'Published! Runners can now find and accept your errand.',
        );
        widget.onPublished();
      }
    } on StateError catch (error) {
      if (mounted) {
        setState(() => _postError = error.message);
        if (scroll.hasClients) scroll.jumpTo(0);
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void invalidateRoute({bool clearDistance = true}) {
    routeVersion++;
    routeWorking = false;
    if (clearDistance && distanceSource == 'osrm_driving') distance.clear();
    distanceSource = 'manual';
    routeSeconds = null;
    routeLine = [];
    routeError = null;
  }

  Future<void> choosePin(bool isPickup) async {
    final place = await sheet<MapPlace>(
      context,
      MapPointPicker(
        services: widget.store.maps,
        title: isPickup ? 'Choose pickup pin' : 'Choose drop-off pin',
        initial: isPickup ? pickupPoint : destinationPoint,
        initialAddress: isPickup ? pickup.text : destination.text,
      ),
    );
    if (place == null || !mounted || widget.store.currentId != _draftOwner) {
      return;
    }
    setState(() {
      invalidateRoute();
      if (isPickup) {
        pickupPoint = place.point;
        pickup.text = place.label;
      } else {
        destinationPoint = place.point;
        destination.text = place.label;
      }
    });
    _changed();
    if (_roadMethod) unawaited(calculateRoute());
  }

  Future<void> calculateRoute() async {
    if (!_roadMethod ||
        routeWorking ||
        pickupPoint == null ||
        destinationPoint == null) {
      return;
    }
    final version = routeVersion;
    setState(() {
      routeWorking = true;
      routeError = null;
    });
    try {
      final route = await widget.store.maps.route(
        pickupPoint!,
        destinationPoint!,
      );
      if (!mounted ||
          version != routeVersion ||
          widget.store.currentId != _draftOwner) {
        return;
      }
      setState(() {
        distance.text = (route.meters / 1000).toStringAsFixed(6);
        distanceSource = 'osrm_driving';
        routeSeconds = route.seconds;
        routeLine = route.points;
      });
      _changed();
    } on StateError catch (e) {
      if (mounted && version == routeVersion) {
        setState(() => routeError = e.message);
      }
    } finally {
      if (mounted && version == routeVersion) {
        setState(() => routeWorking = false);
      }
    }
  }

  Future<void> chooseDeadline(String choice) async {
    if (choice == 'Choose date & time') {
      final now = DateTime.now();
      final date = await showDatePicker(
        context: context,
        initialDate: deadlineAt.isAfter(now) ? deadlineAt : now,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: now.add(const Duration(days: 365)),
      );
      if (date == null || !mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(deadlineAt),
      );
      if (time == null || !mounted) return;
      final selected = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (!selected.isAfter(DateTime.now())) {
        toast(context, 'Choose a future deadline.');
        return;
      }
      setState(() {
        deadline = choice;
        deadlineAt = selected;
      });
    } else {
      final minutes = {
        'In 30 minutes': 30,
        'In 1 hour': 60,
        'In 4 hours': 240,
        'Tomorrow': 1440,
        'In 3 days': 4320,
        'In 1 week': 10080,
      }[choice]!;
      setState(() {
        deadline = choice;
        deadlineAt = DateTime.now().add(Duration(minutes: minutes));
      });
    }
    _changed();
  }

  Widget input(
    String label,
    TextEditingController controller, {
    String? hint,
    int lines = 1,
    int? minLines,
    TextInputType? type,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    Widget? suffixIcon,
  }) => field(
    label,
    controller,
    hint: hint,
    lines: lines,
    minLines: minLines,
    alwaysLabel: true,
    type: type,
    validator: validator,
    onChanged: onChanged,
    suffixIcon: suffixIcon,
    scrollPadding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
  );

  Widget choices(
    List<String> values,
    String selected,
    ValueChanged<String> onChanged, {
    bool icons = false,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = MediaQuery.textScalerOf(context).scale(12) > 18 ? 1 : 2;
      final width =
          (constraints.maxWidth - AppSpace.sm * (columns - 1)) / columns;
      return Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final value in values)
            SizedBox(
              width: width,
              child: WizardChoice(
                key: ValueKey('post-choice-$value'),
                label: value,
                selected: value == selected,
                icon: icons ? categoryIcon(value) : null,
                onTap: _working ? null : () => onChanged(value),
              ),
            ),
        ],
      );
    },
  );

  List<Widget> detailsStep() => [
    if (widget.store.preferredRunnerId case final String id)
      if (widget.store.users[id] case final UserProfile user)
        WizardInlineNotice(
          message:
              '${user.firstName} will receive an invitation when you post. Other Runners can also accept.',
        ),
    const Text(
      'Errand category',
      key: ValueKey('post-essentials'),
      style: AppText.section,
    ),
    const SizedBox(height: AppSpace.sm),
    choices(categories.skip(1).toList(), category, (value) {
      setState(() => category = value);
      _changed();
    }, icons: true),
    const SizedBox(height: AppSpace.xl),
    input('Errand title', title, hint: 'e.g. Pick up a parcel'),
    input(
      'Description',
      description,
      hint: 'What needs to be done?',
      lines: 5,
      minLines: 2,
    ),
    const Text(
      'Include quantities, item details or any requirements that will help your Runner.',
      style: AppText.caption,
    ),
  ];

  Widget addressField(bool isPickup) {
    final point = isPickup ? pickupPoint : destinationPoint;
    final action = point == null
        ? 'Choose ${isPickup ? 'pickup' : 'drop-off'} on map'
        : 'Change ${isPickup ? 'pickup' : 'drop-off'} pin';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Icon(
                  isPickup ? Icons.trip_origin : Icons.location_on_outlined,
                  size: AppSize.iconSmall,
                  color: AppColors.primary,
                ),
                if (isPickup) ...[
                  const SizedBox(height: AppSpace.xs),
                  Expanded(child: Container(width: 1, color: AppColors.border)),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: input(
              isPickup ? 'Pickup address' : 'Delivery address',
              isPickup ? pickup : destination,
              hint: isPickup
                  ? 'Street, landmark, city'
                  : 'Where should it arrive?',
              lines: 3,
              minLines: 1,
              suffixIcon: IconButton(
                tooltip: action,
                onPressed: _working ? null : () => choosePin(isPickup),
                icon: const Icon(Icons.map_outlined, size: 20),
              ),
              onChanged: (_) {
                setState(() {
                  if (isPickup) {
                    pickupPoint = null;
                  } else {
                    destinationPoint = null;
                  }
                  invalidateRoute();
                });
                _changed();
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> locationsStep() => [
    const SizedBox(key: ValueKey('post-stops')),
    addressField(true),
    addressField(false),
    const Text(
      'Type an address or use the map icon to search and select a pin.',
      style: AppText.caption,
    ),
    const SizedBox(height: AppSpace.lg),
    input('Listing area / city', area, hint: 'e.g. Nasugbu, Batangas'),
    select('Travel / delivery method', transport, travelMethods, (value) {
      setState(() {
        transport = value!;
        invalidateRoute();
      });
      _changed();
      if (_roadMethod) unawaited(calculateRoute());
    }, key: ValueKey('post-transport-$transport')),
    input(
      'Estimated distance (km)',
      distance,
      type: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        final km = double.tryParse(value ?? '');
        return km == null || !km.isFinite || km <= 0
            ? 'Enter a distance greater than zero'
            : null;
      },
      onChanged: (_) {
        setState(() => invalidateRoute(clearDistance: false));
        _changed();
      },
    ),
    if (routeWorking)
      const Padding(
        padding: EdgeInsets.only(bottom: AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(minHeight: 3),
            SizedBox(height: AppSpace.sm),
            Text('Calculating road route…', style: AppText.caption),
          ],
        ),
      ),
    if (routeError != null)
      WizardInlineNotice(
        message: '$routeError You can retry or enter a distance manually.',
      ),
    if (distanceSource == 'osrm_driving' && routeSeconds != null) ...[
      AppSurface(
        padding: AppSpace.md,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Route estimate', style: AppText.section),
            const SizedBox(height: AppSpace.xs),
            Text(
              '${distanceLabel(parsedAmount(distance.text) * 1000)} · $transport',
              style: AppText.body,
            ),
            Text(
              'About ${(routeSeconds! / 60).ceil()} min by car',
              style: AppText.caption,
            ),
            if (routeLine.isNotEmpty &&
                pickupPoint != null &&
                destinationPoint != null)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Route preview', style: AppText.caption),
                children: [
                  SizedBox(
                    height: 150,
                    child: ErrandMap(
                      points: [pickupPoint!, destinationPoint!],
                      route: routeLine,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.sm),
    ],
    if (_roadMethod && pickupPoint != null && destinationPoint != null)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: routeWorking ? null : calculateRoute,
          icon: const Icon(Icons.refresh, size: 18),
          label: Text(
            routeError != null ? 'Retry road route' : 'Recalculate route',
          ),
        ),
      ),
    ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('About distance estimates', style: AppText.caption),
      children: [
        Text(
          _roadMethod
              ? 'Road routes calculate automatically when both pins are set. OSRM estimates use car roads; traffic and motorcycle restrictions may differ. Manual addresses remain available in All locations. Add a pickup pin for Nearby discovery.'
              : 'Enter your estimated trip distance for walking, cycling, transit or shipping. Automatic road estimates support Car and Motorcycle only. Manual addresses remain available in All locations.',
          style: AppText.caption,
        ),
      ],
    ),
  ];

  List<Widget> scheduleStep() => [
    const Text(
      'Deadline',
      key: ValueKey('post-deadline'),
      style: AppText.section,
    ),
    const SizedBox(height: AppSpace.sm),
    choices(
      const [
        'In 30 minutes',
        'In 1 hour',
        'In 4 hours',
        'Tomorrow',
        'In 3 days',
        'In 1 week',
        'Choose date & time',
      ],
      deadline,
      chooseDeadline,
    ),
    const SizedBox(height: AppSpace.md),
    Text(
      'Due ${deadlineAt.year}/${deadlineAt.month}/${deadlineAt.day} · ${timeLabel(deadlineAt)}',
      key: const ValueKey('post-due-date'),
      style: AppText.body,
    ),
    if (!deadlineAt.isAfter(DateTime.now()))
      const Text('Choose a future deadline.', style: AppText.caption),
    const SizedBox(height: AppSpace.md),
    AppSurface(
      padding: AppSpace.sm,
      color: urgent ? AppColors.sage : AppColors.surface,
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
        title: const Text('Urgent errand', style: AppText.section),
        subtitle: const Text(
          'Let Runners know this is time-sensitive.',
          style: AppText.caption,
        ),
        value: urgent,
        onChanged: (value) {
          setState(() => urgent = value);
          _changed();
        },
      ),
    ),
    const SizedBox(height: AppSpace.xl),
    input(
      'Special instructions (optional)',
      instructions,
      lines: 5,
      minLines: 2,
      hint: 'e.g. Message me when you arrive',
      validator: (_) => null,
    ),
  ];

  Widget breakdown() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      infoRow('Purchase budget', '₱${money(parsedAmount(budget.text))}'),
      infoRow('Runner earnings', '${money(parsedAmount(fee.text))} CY'),
      infoRow(
        'Runner cash-out value',
        '₱${money(WalletRates.pesosForCashOut(parsedAmount(fee.text)))}',
      ),
      infoRow('Service fee (10%, min 5 CY)', '${money(service)} CY'),
      if (promo > 0)
        infoRow('Welcome promo discount', '-${money(promo)} credits'),
      const Divider(),
      infoRow('Coins to secure', '${money(total)} CY', strong: true),
      infoRow(
        'Peso budget to secure separately',
        '₱${money(parsedAmount(budget.text))}',
        strong: true,
      ),
    ],
  );

  List<Widget> budgetStep() => [
    const SizedBox(key: ValueKey('post-pricing')),
    input(
      'Item / purchase budget (₱)',
      budget,
      type: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        final amount = double.tryParse(value ?? '');
        return amount == null || !amount.isFinite || amount < 0
            ? 'Enter a non-negative budget'
            : null;
      },
      onChanged: (_) => setState(() {}),
    ),
    const Text(
      'Enter 0 when your errand does not need a purchase.',
      style: AppText.caption,
    ),
    const SizedBox(height: AppSpace.lg),
    input(
      'Runner payment (CY)',
      fee,
      type: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        final amount = double.tryParse(value ?? '');
        return amount == null || !amount.isFinite || amount <= 0
            ? 'Enter a runner fee greater than zero'
            : null;
      },
      onChanged: (_) => setState(() {}),
    ),
    AppSurface(padding: AppSpace.md, child: breakdown()),
    const SizedBox(height: AppSpace.md),
    const Text(
      'Purchase funds stay in pesos, separate from CY. Unused purchase funds return to you after completion.',
      style: AppText.caption,
    ),
  ];

  List<Widget> reviewStep() => [
    WizardReviewSection(
      title: 'Errand details',
      onEdit: () => goTo(0, editing: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title.text.trim(), style: AppText.section),
          Text(category, style: AppText.caption),
          const SizedBox(height: AppSpace.sm),
          Text(description.text.trim(), style: AppText.body),
        ],
      ),
    ),
    WizardReviewSection(
      title: 'Pickup and delivery',
      onEdit: () => goTo(1, editing: true),
      child: Column(
        children: [
          infoRow('Pickup', pickup.text.trim()),
          infoRow('Drop-off', destination.text.trim()),
          infoRow('Listing area', area.text.trim()),
          infoRow(
            distanceSource == 'osrm_driving'
                ? 'Road distance estimate'
                : 'Manual distance estimate',
            distanceLabel(parsedAmount(distance.text) * 1000),
          ),
          infoRow('Delivery method', transport),
          if (distanceSource == 'osrm_driving' && routeSeconds != null)
            infoRow(
              'Car travel estimate',
              '${(routeSeconds! / 60).ceil()} min',
            ),
        ],
      ),
    ),
    WizardReviewSection(
      title: 'Schedule and instructions',
      onEdit: () => goTo(2, editing: true),
      child: Column(
        children: [
          infoRow(
            'Due',
            '${deadlineAt.year}/${deadlineAt.month}/${deadlineAt.day} · ${timeLabel(deadlineAt)}',
          ),
          infoRow('Urgency', urgent ? 'Urgent' : 'Standard'),
          infoRow(
            'Instructions',
            instructions.text.trim().isEmpty
                ? 'Message me on arrival, please.'
                : instructions.text.trim(),
          ),
        ],
      ),
    ),
    WizardReviewSection(
      title: 'Budget',
      onEdit: () => goTo(3, editing: true),
      child: breakdown(),
    ),
    AppSurface(
      padding: AppSpace.md,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Errandly Wallet',
            key: ValueKey('post-payment'),
            style: AppText.section,
          ),
          infoRow(
            'Available balance',
            '${money(widget.store.wallet.available)} CY',
          ),
          infoRow('Required amount', '${money(total)} CY'),
          if (widget.store.wallet.available >= total)
            infoRow(
              'Balance after posting',
              '${money(widget.store.wallet.available - total)} CY',
              strong: true,
            )
          else ...[
            Text(
              'You need ${money(total - widget.store.wallet.available)} more CY to post.',
              style: AppText.caption,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _working
                    ? null
                    : () => openWalletAction(context, widget.store),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add funds'),
              ),
            ),
          ],
        ],
      ),
    ),
    const SizedBox(height: AppSpace.lg),
    if (parsedAmount(budget.text) > 0)
      PurchasePaymentChoices(
        value: budgetPayment,
        amount: parsedAmount(budget.text),
        onChanged: (value) {
          setState(() => budgetPayment = value);
          _changed();
        },
      ),
    const WizardInlineNotice(
      icon: Icons.shield_outlined,
      message: 'Confirming secures your CY payment. Funds are released after verified handoff and your confirmation. Purchase-budget payments are simulated; no real money moves.',
    ),
  ];

  Widget _footer() {
    final primary = step == 4
        ? AsyncActionButton(
            key: const ValueKey('post-publish'),
            icon: Icons.lock_outline_rounded,
            label: 'Confirm and post errand',
            loadingLabel: 'Posting\u2026',
            enabled:
                !_working &&
                !routeWorking &&
                widget.store.wallet.available >= total,
            onPressed: publish,
          )
        : FilledButton(
            key: const ValueKey('post-continue'),
            onPressed: _working || (step == 1 && routeWorking) ? null : next,
            child: Text(
              _reviewEditing
                  ? 'Return to review'
                  : step == 3
                  ? 'Review errand'
                  : 'Continue',
            ),
          );
    if (step == 0) return primary;
    final previous = OutlinedButton(
      onPressed: _working ? null : back,
      child: const Text('Back'),
    );
    if (MediaQuery.textScalerOf(context).scale(13) > 18) {
      // The fixed header retains Back when enlarged text needs the full footer.
      return primary;
    }
    return Row(
      children: [
        previous,
        const SizedBox(width: AppSpace.sm),
        Expanded(child: primary),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) back();
      },
      child: OnboardingScaffold(
        controller: scroll,
        onBack: _working ? null : back,
        backKey: const ValueKey('post-back'),
        backLabel: step == 0
            ? 'Save draft and return Home'
            : 'Previous posting step',
        headerTitle: const Text('Post an errand', style: AppText.section),
        headerAction: TextButton(
          key: const ValueKey('post-save-exit'),
          onPressed: _working ? null : saveAndExit,
          child: Text(_leaving ? 'Saving…' : 'Save and exit'),
        ),
        headerLabel: 'Step ${step + 1} of 5 · ${stages[step]}',
        progress: (step + 1) / 5,
        action: _footer(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_restored)
              WizardInlineNotice(
                message: 'Your saved draft has been restored.',
                icon: Icons.restore,
                onDismiss: () => setState(() => _restored = false),
              ),
            if (_postError != null) WizardInlineNotice(message: _postError!),
            if (_draftMessage != null)
              WizardInlineNotice(message: _draftMessage!),
            Text(
              const [
                'What do you need?',
                'Where should we go?',
                'When do you need it?',
                'Set your budget',
                'Ready to post?',
              ][step],
              style: AppText.heading,
            ),
            if ([0, 1, 3].contains(step)) ...[
              const SizedBox(height: AppSpace.sm),
              Text(
                {
                  0: 'Tell nearby Runners what you need help with.',
                  1: 'Set the locations for your errand.',
                  3: "Let Runners know how much you're willing to spend.",
                }[step]!,
                style: AppText.caption,
              ),
            ],
            const SizedBox(height: AppSpace.xl),
            AbsorbPointer(
              absorbing: _working,
              child: Form(
                key: form,
                child: KeyedSubtree(
                  key: ValueKey('post-step-$step'),
                  child: Entrance(
                    duration: AppSize.motion,
                    offset: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: switch (step) {
                        0 => detailsStep(),
                        1 => locationsStep(),
                        2 => scheduleStep(),
                        3 => budgetStep(),
                        _ => reviewStep(),
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _working ? null : _discardDraft,
                child: const Text('Discard draft'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
