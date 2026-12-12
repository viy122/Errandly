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

import 'design_tokens.dart';
import 'mascot_splash.dart' show mascotAsset;
import 'theme.dart';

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
            style: TextStyle(fontSize: 12, color: muted),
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
            hintText: 'Juan Dela Cruz',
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
            hintText: 'you@example.com',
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
            hintText: '+639171234567',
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
            hintText: 'Makati City',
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
            hintText: 'Create a password',
            fieldKey: const ValueKey('registration-password'),
            password: true,
            icon: Icons.lock_outline,
            inputAction: TextInputAction.next,
            helperText:
                password.text.trim().length >= 6 &&
                    utf8.encode(password.text.trim()).length <= 72
                ? 'Minimum length met'
                : 'Use at least 6 characters.',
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
            hintText: 'Re-enter your password',
            bottomSpacing: 0,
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

  Widget photoPicker() => Column(
    children: [
      Semantics(
        button: true,
        label: 'Profile photo',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: working ? null : () => chooseImage(document: false),
          child: Stack(
            children: [
              CircleAvatar(
                radius: 43,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: pale,
                  backgroundImage: photo == null
                      ? null
                      : MemoryImage(photo!.bytes),
                  child: photo == null
                      ? const Icon(
                          Icons.person_outline_rounded,
                          size: 40,
                          color: teal,
                        )
                      : null,
                ),
              ),
              const Positioned(
                right: 0,
                bottom: 0,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: teal,
                    child: Icon(
                      Icons.camera_alt_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Text('Profile photo', style: AppText.section),
      Text(
        photo == null
            ? 'Optional · up to 2 MB.'
            : 'Photo selected · local preview only',
        textAlign: TextAlign.center,
        style: AppText.caption,
      ),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          TextButton(
            key: const ValueKey('registration-photo'),
            onPressed: working ? null : () => chooseImage(document: false),
            child: Text(photo == null ? 'Choose photo' : 'Change photo'),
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
  );

  Widget documentPicker(FormFieldState<SelectedProof> field) {
    final selected = identity;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppSize.motion,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: field.hasError
              ? Theme.of(context).colorScheme.error
              : selected == null
              ? line
              : teal,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x092D5A49),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_outlined, size: 22, color: teal),
              SizedBox(width: 8),
              Expanded(
                child: Text('Identity verification', style: AppText.section),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'An ID image is required to create your account. Verification is currently simulated.',
            style: AppText.caption,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (selected != null) ...[
                Tooltip(
                  message: 'Preview identity document',
                  child: InkWell(
                    onTap: () => preview(selected, 'Identity document preview'),
                    child: Container(
                      width: 56,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: pale,
                        image: DecorationImage(
                          image: MemoryImage(selected.bytes),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected == null
                          ? 'No document selected'
                          : 'Document selected · not uploaded',
                      style: AppText.caption.copyWith(
                        color: selected == null ? muted : teal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (selected != null)
                      Text(
                        selected.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            key: const ValueKey('registration-identity'),
            style: TextButton.styleFrom(backgroundColor: pale),
            onPressed: working ? null : () => chooseImage(document: true),
            icon: const Icon(Icons.file_upload_outlined, size: 20),
            label: Text(
              selected == null ? 'Choose document image' : 'Replace document',
              textAlign: TextAlign.center,
            ),
          ),
          if (selected != null)
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () =>
                      preview(selected, 'Identity document preview'),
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
            ),
          if (field.hasError) errorText(field.errorText!),
        ],
      ),
    );
  }

  Widget profile() => Form(
    key: profileForm,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        photoPicker(),
        const SizedBox(height: 6),
        FormField<SelectedProof>(
          key: identityField,
          initialValue: identity,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (image) => image == null
              ? 'Choose an identity document image to continue.'
              : null,
          builder: documentPicker,
        ),
        const SizedBox(height: 12),
        const Text(
          'JPG, PNG or WebP · Up to 2 MB per image',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        const Text(
          'Profile and ID images are local previews only. Files are not uploaded or saved.',
          style: AppText.caption,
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
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          const Text(
                            'I agree to the',
                            style: TextStyle(fontSize: 13),
                          ),
                          legalLink(false),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'and ',
                                style: TextStyle(fontSize: 13),
                              ),
                              Flexible(child: legalLink(true)),
                            ],
                          ),
                        ],
                      ),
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

  Widget legalLink(bool privacy) => TextButton(
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(
        fontFamily: AppText.font,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
      ),
    ),
    onPressed: () => legal(privacy: privacy),
    child: Text(privacy ? 'Privacy Policy' : 'Terms of Service'),
  );

  Widget header(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  key: const ValueKey('registration-back'),
                  tooltip: step == 0 ? 'Back to login' : 'Previous step',
                  onPressed: working ? null : back,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: line),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 21),
                ),
              ),
            ),
            Image.asset(
              mascotAsset,
              width: 58,
              height: 58,
              semanticLabel: 'Errandly',
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Step ${step + 1} of 2',
                  textAlign: TextAlign.end,
                  style: AppText.caption.copyWith(
                    color: teal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (int i = 0; i < 2; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: duration,
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= step ? teal : line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget content(BuildContext context) => IgnorePointer(
    ignoring: working,
    child: Entrance(
      key: ValueKey('registration-step-$step'),
      duration: const Duration(milliseconds: 260),
      offset: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              step == 0 ? 'Create your account' : 'Complete your profile',
              textAlign: TextAlign.center,
              style: AppText.heading.copyWith(letterSpacing: -.6),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            step == 0
                ? 'Create one account to request errands, complete tasks, and earn with Errandly.'
                : 'Help us build a safer and more trusted Errandly community.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 18),
          if (step == 0) details() else profile(),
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
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: allowExit,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) back();
    },
    child: Theme(
      data: authFormTheme(registration: true),
      child: Scaffold(
        body: DecoratedBox(
          decoration: authBackground,
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSize.onboardingWidth,
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final inset = box.maxWidth < 360 ? 16.0 : 22.0;
                    final action = Padding(
                      padding: EdgeInsets.fromLTRB(inset, 10, inset, 12),
                      child: ListenableBuilder(
                        listenable: widget.store,
                        builder: (context, _) => AsyncActionButton(
                          key: ValueKey('registration-action-$step'),
                          label: step == 1 ? 'Create account' : 'Continue',
                          loadingLabel: 'Creating…',
                          enabled:
                              !working &&
                              !widget.store.busy &&
                              (step != 1 || agreed),
                          onPressed: advance,
                        ),
                      ),
                    );
                    final pin = box.maxHeight >= 180;
                    final body = SingleChildScrollView(
                      controller: scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(inset, 10, inset, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                header(context),
                                const SizedBox(height: 18),
                                content(context),
                              ],
                            ),
                          ),
                          if (!pin) action,
                        ],
                      ),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: body),
                        if (pin) action,
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
