import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/proof_picker.dart';
import '../models/entities.dart';
import '../models/proof_image.dart';
import '../state/errand_store.dart';
import 'components.dart';
import 'motion.dart';
import 'requester_home.dart';

class ProofUploadPanel extends StatefulWidget {
  const ProofUploadPanel({
    super.key,
    required this.store,
    required this.errand,
    this.delivery = false,
    this.picker,
    this.compact = false,
  });
  final ErrandStore store;
  final Errand errand;
  final bool delivery;
  final ProofPicker? picker;
  final bool compact;
  @override
  State<ProofUploadPanel> createState() => _ProofUploadPanelState();
}

class _ProofUploadPanelState extends State<ProofUploadPanel> {
  final selected = <String, SelectedProof>{};
  late final TextEditingController cost;
  bool picking = false, saving = false;
  String? error;
  String? costError, savedNotice;
  Errand get e => widget.errand;
  @override
  void initState() {
    super.initState();
    cost = TextEditingController(
      text: e.actualCost == null ? '' : money(e.actualCost!),
    );
  }

  @override
  void dispose() {
    cost.dispose();
    super.dispose();
  }

  Future<void> choose(String kind) async {
    setState(() {
      picking = true;
      error = null;
      savedNotice = null;
    });
    try {
      final image = await (widget.picker ?? pickProofImage)();
      if (image != null && mounted) setState(() => selected[kind] = image);
    } on StateError catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not open that image. Choose a valid JPG, PNG or WebP file.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
      costError = null;
    });
    try {
      if (widget.delivery) {
        await widget.store.uploadDeliveryProof(e, selected['delivery']!);
      } else {
        final value = double.tryParse(cost.text.trim());
        if (value == null || !value.isFinite || value < 0 || value > e.budget) {
          costError =
              'Enter the actual cost between 0 and ${e.purchaseAmount(e.budget)}.';
          throw StateError(costError!);
        }
        await widget.store.uploadProof(
          e,
          value,
          receipt: true,
          photo: true,
          receiptFile: selected['receipt'],
          itemFile: selected['item'],
        );
      }
      if (mounted) {
        setState(() {
          selected.clear();
          savedNotice = widget.delivery
              ? 'Delivery photo saved.'
              : 'Purchase proof saved.';
        });
        toast(
          context,
          widget.delivery ? 'Delivery photo saved.' : 'Purchase proof saved.',
        );
      }
    } on StateError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget compactUploadRow(String kind, bool working) => LayoutBuilder(
    builder: (context, box) {
      final attached =
          selected.containsKey(kind) ||
          e.proof(kind) != null ||
          (kind == 'receipt' && e.receipt) ||
          (kind == 'item' && e.itemPhoto);
      final details = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Icon(
              kind == 'receipt'
                  ? Icons.receipt_long_outlined
                  : Icons.image_outlined,
              size: 20,
              color: homeGreen,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kind == 'receipt'
                      ? 'Receipt'
                      : kind == 'item'
                      ? 'Item photo'
                      : 'Delivery photo',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: homeInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  selected.containsKey(kind)
                      ? 'Selected \u00b7 Save to upload'
                      : e.proof(kind) != null
                      ? 'Attached'
                      : attached
                      ? 'Legacy sample attached'
                      : 'Not attached',
                  style: const TextStyle(fontSize: 10, color: homeMuted),
                ),
                if (selected[kind]?.name ?? e.proof(kind)?.name
                    case final String name)
                  Text(
                    name,
                    style: const TextStyle(fontSize: 10, color: homeMuted),
                  ),
              ],
            ),
          ),
        ],
      );
      final chooseButton = TextButton(
        key: ValueKey('choose-$kind'),
        onPressed: working ? null : () => choose(kind),
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        child: Text(
          attached ? 'Replace' : 'Choose',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
      );
      final enlarged = MediaQuery.textScalerOf(context).scale(12) > 18;
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: homeBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        child: enlarged || box.maxWidth < 220
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  details,
                  Align(alignment: Alignment.centerRight, child: chooseButton),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: details),
                  const SizedBox(width: 4),
                  chooseButton,
                ],
              ),
      );
    },
  );

  Widget compactPanel(
    List<String> kinds,
    bool ready,
    bool working,
  ) => HomeSurface(
    key: const ValueKey('runner-proof-panel'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.delivery ? 'Delivery photo (optional)' : 'Proof of purchase',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: homeInk,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'JPG, PNG, WebP \u00b7 Up to 2 MB each',
          style: TextStyle(fontSize: 10, color: homeMuted),
        ),
        const SizedBox(height: 14),
        if (!widget.delivery) ...[
          Text(
            e.pesoPurchase ? 'Actual cost (\u20b1)' : 'Actual cost (CY)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: homeInk,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: const ValueKey('proof-actual-cost'),
            controller: cost,
            enabled: !working,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            scrollPadding: const EdgeInsets.all(24),
            onChanged: (_) => setState(() {
              costError = null;
              error = null;
              savedNotice = null;
            }),
            decoration: InputDecoration(
              hintText: 'Enter actual cost',
              helperText: 'Budget: ${e.purchaseAmount(e.budget)}',
              helperMaxLines: 3,
              errorText: costError,
              errorMaxLines: 4,
            ),
          ),
          const SizedBox(height: 14),
        ],
        for (final kind in kinds) ...[
          compactUploadRow(kind, working),
          if (widget.delivery &&
              widget.picker != null &&
              selected[kind] != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                selected[kind]!.bytes,
                height: 148,
                fit: BoxFit.cover,
              ),
            ),
          if (selected.containsKey(kind))
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: working
                    ? null
                    : () => setState(() => selected.remove(kind)),
                child: Text(
                  'Remove selected ${kind == 'receipt'
                      ? 'receipt'
                      : kind == 'item'
                      ? 'item photo'
                      : 'delivery photo'}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ),
          const SizedBox(height: 10),
        ],
        if (picking)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (error != null && error != costError)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              error!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFA32828)),
            ),
          ),
        AsyncActionButton(
          key: const ValueKey('proof-save'),
          label: widget.delivery
              ? 'Save delivery photo'
              : e.actualCost == null
              ? 'Save purchase proof'
              : 'Update purchase proof',
          loadingLabel: 'Uploading\u2026',
          enabled: ready && !working,
          onPressed: save,
        ),
        if (savedNotice != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              savedNotice!,
              style: const TextStyle(fontSize: 12, color: homeGreen),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final kinds = widget.delivery ? ['delivery'] : ['receipt', 'item'];
    final ready =
        kinds.every(
          (kind) => selected.containsKey(kind) || e.proof(kind) != null,
        ) &&
        (!widget.delivery || selected.containsKey('delivery'));
    final working = picking || saving || widget.store.busy;
    if (widget.compact) return compactPanel(kinds, ready, working);
    return Panel(
      color: canvas,
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.delivery ? 'Delivery photo (optional)' : 'Proof of purchase',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            widget.delivery
                ? 'Show the requester what arrived. Add a photo before verifying handoff.'
                : 'Upload a clear receipt and a photo of the purchased items. The requester can open both.',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
          const SizedBox(height: 8),
          const Text(
            'JPG, PNG or WebP · Up to 2 MB each',
            style: TextStyle(fontSize: 10, color: muted),
          ),
          const SizedBox(height: 14),
          if (!widget.delivery)
            field(
              e.pesoPurchase ? 'Actual item cost (₱)' : 'Actual item cost (CY)',
              cost,
              type: const TextInputType.numberWithOptions(decimal: true),
            ),
          for (final kind in kinds) ...[
            if (selected[kind] case final file?) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  file.bytes,
                  height: 150,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Text(
                    'Could not preview this image. Choose another file.',
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                file.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Text(
                'Selected · Save to upload',
                style: TextStyle(fontSize: 10, color: muted),
              ),
            ] else if (e.proof(kind) case final file?) ...[
              Text(
                '${file.label} saved: ${file.name}',
                style: const TextStyle(fontSize: 11, color: teal),
              ),
            ],
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  key: ValueKey('choose-$kind'),
                  onPressed: working ? null : () => choose(kind),
                  icon: Icon(
                    kind == 'receipt'
                        ? Icons.receipt_long_outlined
                        : Icons.add_a_photo_outlined,
                    size: 18,
                  ),
                  label: Text(
                    '${selected.containsKey(kind) || e.proof(kind) != null ? 'Change' : 'Choose'} ${kind == 'receipt'
                        ? 'receipt'
                        : kind == 'item'
                        ? 'item photo'
                        : 'delivery photo'}',
                  ),
                ),
                if (selected.containsKey(kind))
                  TextButton(
                    onPressed: working
                        ? null
                        : () => setState(() => selected.remove(kind)),
                    child: const Text('Remove selected'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (picking) const LinearProgressIndicator(minHeight: 2),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error!,
              style: const TextStyle(color: Color(0xFFA32828), fontSize: 12),
            ),
            const SizedBox(height: 8),
          ],
          AsyncActionButton(
            label: widget.delivery
                ? 'Save delivery photo'
                : e.actualCost == null
                ? 'Save purchase proof'
                : 'Update purchase proof',
            loadingLabel: 'Uploading…',
            enabled: ready && !working,
            onPressed: save,
          ),
          if (!widget.delivery && e.actualCost != null) ...[
            const SizedBox(height: 12),
            note(
              '${e.purchaseAmount(e.refund)} will be refunded to ${widget.store.users[e.ownerId]!.firstName} on completion.',
            ),
          ],
        ],
      ),
    );
  }
}

class ProofGallery extends StatelessWidget {
  const ProofGallery({super.key, required this.store, required this.errand});
  final ErrandStore store;
  final Errand errand;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 16),
      const Text(
        'Saved proof',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, box) => Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final file in errand.proofFiles)
              SizedBox(
                width: box.maxWidth >= 280
                    ? (box.maxWidth - 10) / 2
                    : box.maxWidth,
                child: ProofThumbnail(
                  key: ValueKey(file.id),
                  store: store,
                  file: file,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class ProofThumbnail extends StatefulWidget {
  const ProofThumbnail({super.key, required this.store, required this.file});
  final ErrandStore store;
  final ProofImage file;
  @override
  State<ProofThumbnail> createState() => _ProofThumbnailState();
}

class _ProofThumbnailState extends State<ProofThumbnail> {
  late Future<Uint8List> image;
  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    image = widget.file.bytes != null
        ? Future.value(widget.file.bytes!)
        : widget.store.api!.proofBytes(widget.file.id);
  }

  void open(Uint8List bytes) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Text(
                    widget.file.label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close proof image',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Flexible(
            child: InteractiveViewer(
              minScale: .5,
              maxScale: 5,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              widget.file.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Panel(
    padding: 8,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.file.label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        FutureBuilder<Uint8List>(
          future: image,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return SizedBox(
                height: 110,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Image unavailable',
                      style: TextStyle(fontSize: 11),
                    ),
                    TextButton(
                      onPressed: () => setState(load),
                      child: const Text('Retry image'),
                    ),
                  ],
                ),
              );
            }
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 110,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return InkWell(
              onTap: () => open(snapshot.data!),
              child: Column(
                children: [
                  Image.memory(
                    snapshot.data!,
                    height: 110,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 110,
                      child: Center(child: Text('Invalid image')),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Open ${widget.file.label.toLowerCase()}',
                    style: const TextStyle(fontSize: 11, color: teal),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          widget.file.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, color: muted),
        ),
      ],
    ),
  );
}
