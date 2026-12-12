import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/proof_picker.dart';
import '../models/entities.dart';
import '../models/proof_image.dart';
import '../state/errand_store.dart';
import 'auth_input.dart';
import 'components.dart';
import 'motion.dart';
import 'requester_home.dart';
import 'design_tokens.dart';
import 'onboarding_scaffold.dart';

Future<void> openRegistration(
  BuildContext context,
  ErrandStore store, {
  bool closeLogin = false,
  ProofPicker? picker,
}) async {
  final created = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => RegistrationPage(store: store, picker: picker),
    ),
  );
  if (created == true && closeLogin && context.mounted) Navigator.pop(context);
}

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key, required this.store, this.picker});
  final ErrandStore store;
  final ProofPicker? picker;

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final detailsForm = GlobalKey<FormState>(),
      profileForm = GlobalKey<FormState>();
  final identityField = GlobalKey<FormFieldState<SelectedProof>>();
  final errorAnchor = GlobalKey();
  final name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController(),
      area = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  final scroll = ScrollController();
  int step = 0;
  bool agreed = false,
      saving = false,
      picking = false,
      allowExit = false,
      leaving = false;
  SelectedProof? photo, identity;
  String? error, imageError;

  @override
  void initState() {
    super.initState();
    password.addListener(passwordChanged);
  }

  void passwordChanged() => setState(() {});

  @override
  void dispose() {
    password.removeListener(passwordChanged);
    for (final controller in [name, email, phone, area, password, confirm]) {
      controller.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  bool get working => saving || picking;
  bool get dirty =>
      agreed ||
      photo != null ||
      identity != null ||
      [
        name,
        email,
        phone,
        area,
        password,
        confirm,
      ].any((controller) => controller.text.isNotEmpty);

  void goTo(int next) {
    FocusScope.of(context).unfocus();
    setState(() {
      step = next;
      error = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void finish(bool created) {
    setState(() => allowExit = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, created);
    });
  }

  Future<void> back() async {
    if (working || leaving) return;
    if (step > 0) {
      goTo(step - 1);
      return;
    }
    if (!Navigator.canPop(context)) return;
    if (!dirty) {
      finish(false);
      return;
    }
    leaving = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Leave registration?'),
        content: const Text(
          'Your entered details and selected image previews will be discarded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard and leave'),
          ),
        ],
      ),
    );
    leaving = false;
    if (mounted && discard == true) finish(false);
  }

  Future<void> advance() async {
    if (working || widget.store.busy) return;
    FocusScope.of(context).unfocus();
    if (step == 0) {
      if (validateAndReveal(detailsForm)) goTo(1);
      return;
    }
    if (!validateAndReveal(profileForm)) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      // Registration only accepts the existing photo flag. Image bytes remain
      // local previews; there is no profile/identity upload API or ID verification.
      await widget.store.register(
        UserProfile(
          id: 'u${DateTime.now().microsecondsSinceEpoch}',
          name: name.text.trim(),
          email: email.text.trim(),
          phone: phone.text.trim(),
          location: area.text.trim(),
          password: password.text,
          verified: false,
          rating: 0,
          completed: 0,
        )..photo = photo != null,
      );
      if (!mounted) return;
      toast(context, 'Account created. Continue with verification.');
      finish(true);
    } on StateError catch (failure) {
      if (mounted) {
        setState(() => error = failure.message);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = errorAnchor.currentContext;
          if (target != null && target.mounted) {
            unawaited(
              Scrollable.ensureVisible(
                target,
                alignment: .5,
                duration: MediaQuery.disableAnimationsOf(target)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
              ),
            );
          }
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> chooseImage({required bool document}) async {
    if (working) return;
    setState(() {
      picking = true;
      imageError = null;
    });
    try {
      final selected = await (widget.picker ?? pickProofImage)();
      if (!mounted || selected == null) return;
      setState(() {
        if (document) {
          identity = selected;
        } else {
          photo = selected;
        }
      });
      if (document) identityField.currentState?.didChange(selected);
    } on StateError catch (failure) {
      if (mounted) setState(() => imageError = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => imageError = 'Could not open that image. Choose a valid JPG, PNG or WebP file.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> preview(SelectedProof image, String title) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.memory(image.bytes, fit: BoxFit.contain, semanticLabel: title),
          const SizedBox(height: 8),
          const Text(
            'Local preview only. This image has not been uploaded.',
            style: TextStyle(fontSize: 12, color: homeMuted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  void legal({required bool privacy}) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(privacy ? 'Privacy Policy' : 'Terms of Service'),
      content: Text(
        privacy
            ? 'Contact details are private by default. The connected app saves account data in its database through an authenticated API. Receipt, item and delivery proof photos are saved.\n\nProfile and identity images selected during registration are local previews only. Their files are not sent or stored. Identity checks and payments are simulated.'
            : 'Use your own identity. Meet in public, well-lit places. Keep payments inside Errandly. Treat other users with respect.\n\nIdentity checks and payments are currently simulated. Creating an account does not verify your identity.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  String? requiredText(String? value, String label, int max) {
    if (value == null || value.trim().isEmpty) return 'Please enter $label';
    if (value.trim().runes.length > max) return 'Use at most $max characters';
    return null;
  }

  Widget details() => Form(
    key: detailsForm,
    child: AutofillGroup(
      child: Column(
        children: [
          AuthInput(
            label: 'Full name',
            controller: name,
            fieldKey: const ValueKey('registration-name'),
            icon: Icons.person_outline,
            keyboardType: TextInputType.name,
            autofillHints: const [AutofillHints.name],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => requiredText(v, 'Full name', 120),
          ),
          AuthInput(
            label: 'Email address',
            controller: email,
            fieldKey: const ValueKey('registration-email'),
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) =>
                v != null &&
                    v.trim().length <= 254 &&
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())
                ? null
                : 'Enter a valid email',
          ),
          AuthInput(
            label: 'Phone number',
            controller: phone,
            fieldKey: const ValueKey('registration-phone'),
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => RegExp(r'^\+?\d{7,15}$').hasMatch(v?.trim() ?? '')
                ? null
                : 'Use 7–15 digits, with an optional + country code',
          ),
          AuthInput(
            label: 'Home area / city',
            controller: area,
            fieldKey: const ValueKey('registration-area'),
            icon: Icons.location_on_outlined,
            keyboardType: TextInputType.streetAddress,
            autofillHints: const [AutofillHints.addressCity],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => requiredText(v, 'Home area / city', 255),
          ),
          AuthInput(
            label: 'Password',
            controller: password,
            fieldKey: const ValueKey('registration-password'),
            password: true,
            icon: Icons.lock_outline,
            inputAction: TextInputAction.next,
            helperText: 'Use at least 6 characters.',
            autofillHints: const [AutofillHints.newPassword],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => v == null || v.trim().length < 6
                ? 'Use at least 6 characters'
                : utf8.encode(v.trim()).length > 72
                ? 'Use a shorter password (up to 72 bytes)'
                : null,
          ),
          AuthInput(
            label: 'Confirm password',
            controller: confirm,
            fieldKey: const ValueKey('registration-confirm'),
            password: true,
            icon: Icons.lock_outline,
            autofillHints: const [AutofillHints.newPassword],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => v == password.text && (v?.isNotEmpty ?? false)
                ? null
                : 'Passwords must match',
            onSubmitted: (_) => advance(),
          ),
        ],
      ),
    ),
  );

  Widget errorText(String text) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    ),
  );

  Widget profile() => Form(
    key: profileForm,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Profile photo',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: homeSage,
                        backgroundImage: photo == null
                            ? null
                            : MemoryImage(photo!.bytes),
                        child: photo == null
                            ? const Icon(
                                Icons.person_outline,
                                size: 30,
                                color: homeGreen,
                              )
                            : null,
                      ),
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          size: 18,
                          color: homeGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      photo == null
                          ? 'Optional · up to 2 MB.'
                          : 'Photo selected · local preview only',
                      style: const TextStyle(fontSize: 12, color: homeMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    key: const ValueKey('registration-photo'),
                    onPressed: working
                        ? null
                        : () => chooseImage(document: false),
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      photo == null ? 'Choose photo' : 'Change photo',
                    ),
                  ),
                  if (photo != null) ...[
                    TextButton(
                      onPressed: () => preview(photo!, 'Profile photo preview'),
                      child: const Text('Preview photo'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => photo = null),
                      child: const Text('Remove photo'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FormField<SelectedProof>(
          key: identityField,
          initialValue: identity,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (image) => image == null
              ? 'Choose an identity document image to continue.'
              : null,
          builder: (field) => HomeSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.badge_outlined, size: 22, color: homeGreen),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Identity verification',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Identity checks help people know who they are meeting. Verification is currently simulated.',
                  style: TextStyle(fontSize: 12, color: homeMuted),
                ),
                const SizedBox(height: 8),
                Text(
                  identity == null
                      ? 'No document selected'
                      : 'Document selected · not uploaded',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: homeGreen,
                  ),
                ),
                if (identity != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      identity!.name,
                      style: const TextStyle(fontSize: 12, color: homeMuted),
                    ),
                  ),
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      key: const ValueKey('registration-identity'),
                      onPressed: working
                          ? null
                          : () => chooseImage(document: true),
                      icon: const Icon(Icons.file_open_outlined, size: 18),
                      label: Text(
                        identity == null
                            ? 'Choose document image'
                            : 'Replace document',
                      ),
                    ),
                    if (identity != null) ...[
                      TextButton(
                        onPressed: () =>
                            preview(identity!, 'Identity document preview'),
                        child: const Text('Preview document'),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() => identity = null);
                          field.didChange(null);
                        },
                        child: const Text('Remove document'),
                      ),
                    ],
                  ],
                ),
                if (field.hasError) errorText(field.errorText!),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Profile and ID images are local previews only; their files are not uploaded or saved. Choose JPG, PNG or WebP images up to 2 MB.',
          style: TextStyle(fontSize: 12, color: homeMuted),
        ),
        if (picking)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: LinearProgressIndicator(semanticsLabel: 'Choosing image'),
          ),
        if (imageError != null) errorText(imageError!),
        const SizedBox(height: 12),
        FormField<bool>(
          initialValue: agreed,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) => value == true
              ? null
              : 'Agree to the Terms of Service and Privacy Policy to continue.',
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    key: const ValueKey('registration-consent'),
                    value: agreed,
                    semanticLabel:
                        'Agree to the Terms of Service and Privacy Policy',
                    onChanged: working
                        ? null
                        : (value) {
                            setState(() => agreed = value ?? false);
                            field.didChange(agreed);
                          },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'I agree to the',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () => legal(privacy: false),
                              child: const Text('Terms of Service'),
                            ),
                            const Text('and', style: TextStyle(fontSize: 12)),
                            TextButton(
                              onPressed: () => legal(privacy: true),
                              child: const Text('Privacy Policy'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (field.hasError) errorText(field.errorText!),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: allowExit,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) back();
    },
    child: OnboardingScaffold(
      headerLabel: 'Step ${step + 1} of 2',
      progress: (step + 1) / 2,
      backLabel: step == 0 ? 'Back to login' : 'Previous step',
      backKey: const ValueKey('registration-back'),
      onBack: working ? null : back,
      controller: scroll,
      action: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) => AsyncActionButton(
          key: ValueKey('registration-action-$step'),
          label: step == 1 ? 'Create account' : 'Continue',
          loadingLabel: 'Creating…',
          enabled: !working && !widget.store.busy && (step != 1 || agreed),
          onPressed: advance,
        ),
      ),
      child: IgnorePointer(
        ignoring: working,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                step == 0 ? 'Create your account' : 'Complete your profile',
                style: AppText.heading,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              step == 0
                  ? 'Create one account to request errands, complete tasks, and earn with Errandly.'
                  : 'Help us build a safer and more trusted Errandly community.',
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpace.lg),
            Entrance(
              key: ValueKey('registration-step-$step'),
              duration: AppSize.motion,
              offset: 8,
              child: step == 0 ? details() : profile(),
            ),
            if (error != null) ...[
              KeyedSubtree(key: errorAnchor, child: errorText(error!)),
              TextButton(
                onPressed: () => goTo(0),
                child: const Text('Review account details'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
