import 'package:flutter/material.dart';

import '../state/errand_store.dart';
import 'components.dart';
import 'design_components.dart';
import 'design_tokens.dart';
import 'motion.dart';
import 'onboarding_scaffold.dart';

class Verification extends StatefulWidget {
  const Verification({super.key, required this.store});
  final ErrandStore store;

  @override
  State<Verification> createState() => _VerificationState();
}

class _VerificationState extends State<Verification> {
  final scroll = ScrollController();
  final errorAnchor = GlobalKey();
  bool saving = false, leaving = false;
  String? error;

  bool get simulatedChecksAvailable =>
      !widget.store.databaseBacked || widget.store.demoEnabled;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void markStep(int index) {
    if (saving || leaving || widget.store.busy || !simulatedChecksAvailable) {
      return;
    }
    final user = widget.store.user;
    if (index == 0) user.idVerified = true;
    if (index == 1) user.emailVerified = true;
    if (index == 2) user.phoneVerified = true;
    setState(() => error = null);
    widget.store.refresh();
  }

  Future<void> complete() async {
    final store = widget.store;
    if (saving || leaving || store.busy || !simulatedChecksAvailable) return;
    final user = store.user;
    if (!user.idVerified || !user.emailVerified || !user.phoneVerified) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await store.verify();
      if (!store.user.verified) {
        throw StateError(
          'Verification could not be confirmed. Please try again.',
        );
      }
      if (mounted) {
        toast(
          context,
          'Prototype verification completed. Welcome to Errandly.',
        );
      }
    } on StateError catch (failure) {
      showError(failure.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void showError(String message) {
    if (!mounted) return;
    setState(() => error = message);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = errorAnchor.currentContext;
      if (target != null && target.mounted) revealAfterLayout(target);
    });
  }

  Future<void> back() async {
    if (saving || leaving || widget.store.busy) return;
    setState(() => leaving = true);
    try {
      await widget.store.logout();
    } on StateError catch (failure) {
      showError(failure.message);
    } finally {
      if (mounted) setState(() => leaving = false);
    }
  }

  Widget checklistItem(
    int index,
    String title,
    String subtitle,
    IconData icon,
    bool completed,
  ) => Padding(
    padding: const EdgeInsets.all(AppSpace.lg),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpace.sm),
          decoration: BoxDecoration(
            color: AppColors.sage,
            borderRadius: BorderRadius.circular(AppSize.radiusMedium),
          ),
          child: Icon(icon, size: AppSize.icon, color: AppColors.primary),
        ),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.section),
              const SizedBox(height: AppSpace.xs),
              Text(subtitle, style: AppText.caption),
              const SizedBox(height: AppSpace.sm),
              Wrap(
                spacing: AppSpace.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppStatusBadge(completed ? 'Verified' : 'Pending'),
                  if (!completed)
                    TextButton(
                      key: ValueKey('verification-step-$index'),
                      onPressed:
                          saving ||
                              leaving ||
                              widget.store.busy ||
                              !simulatedChecksAvailable
                          ? null
                          : () => markStep(index),
                      child: Text('Verify', semanticsLabel: 'Verify $title'),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (completed)
          const Padding(
            padding: EdgeInsets.only(left: AppSpace.sm),
            child: Icon(
              Icons.check_circle_outline,
              color: AppColors.primary,
              semanticLabel: 'Completed in prototype mode',
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      if (store.currentId == null) return const SizedBox.shrink();
      final user = store.user;
      final completed = [
        user.idVerified,
        user.emailVerified,
        user.phoneVerified,
      ].where((value) => value).length;
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) back();
        },
        child: OnboardingScaffold(
          headerLabel: 'Verification',
          backLabel: 'Sign out and return to login',
          backKey: const ValueKey('verification-back'),
          onBack: saving || leaving || store.busy ? null : back,
          controller: scroll,
          action: AsyncActionButton(
            label: 'Complete verification',
            loadingLabel: 'Saving…',
            enabled:
                completed == 3 &&
                simulatedChecksAvailable &&
                !saving &&
                !leaving &&
                !store.busy,
            onPressed: complete,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.sage,
                    borderRadius: BorderRadius.circular(AppSize.radiusMedium),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.primary,
                    size: AppSize.icon,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Semantics(
                header: true,
                child: const Text(
                  'Verify your account',
                  style: AppText.heading,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              const Text(
                'Complete these steps to help keep the Errandly community safe and trusted.',
                style: AppText.caption,
              ),
              const SizedBox(height: AppSpace.lg),
              AppSurface(
                color: AppColors.sage,
                child: Text(
                  simulatedChecksAvailable
                      ? 'Prototype mode · Verification is simulated. These steps do not check real identity documents, email codes or SMS codes.'
                      : 'Verification is unavailable: demo verification is disabled and no live verification service is connected.',
                  style: AppText.caption.copyWith(color: AppColors.ink),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              AppSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Account verification', style: AppText.section),
                    const SizedBox(height: AppSpace.xs),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        '$completed of 3 completed',
                        style: AppText.caption,
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    LinearProgressIndicator(
                      key: const ValueKey('verification-progress'),
                      value: completed / 3,
                      minHeight: 4,
                      semanticsLabel: 'Account verification progress',
                    ),
                    if (saving || error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.sm),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AppStatusBadge(
                            saving ? 'In progress' : 'Failed',
                            color: saving
                                ? AppColors.sage
                                : Theme.of(context).colorScheme.errorContainer,
                            foreground: saving
                                ? AppColors.ink
                                : Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              AppSurface(
                padding: 0,
                child: Column(
                  children: [
                    checklistItem(
                      0,
                      'Identity document',
                      'Confirm your identity',
                      Icons.badge_outlined,
                      user.idVerified,
                    ),
                    const Divider(
                      height: 1,
                      indent: AppSpace.lg,
                      endIndent: AppSpace.lg,
                    ),
                    checklistItem(
                      1,
                      'Email address',
                      user.email.isEmpty
                          ? 'Confirm your email address'
                          : user.email,
                      Icons.mail_outline,
                      user.emailVerified,
                    ),
                    const Divider(
                      height: 1,
                      indent: AppSpace.lg,
                      endIndent: AppSpace.lg,
                    ),
                    checklistItem(
                      2,
                      'Phone number',
                      user.phone.isEmpty
                          ? 'Confirm your phone number'
                          : user.phone,
                      Icons.phone_outlined,
                      user.phoneVerified,
                    ),
                  ],
                ),
              ),
              if (simulatedChecksAvailable) ...[
                const SizedBox(height: AppSpace.lg),
                const Text('Demo settings', style: AppText.section),
                const SizedBox(height: AppSpace.sm),
                AppSurface(
                  padding: AppSpace.xs,
                  child: SwitchListTile(
                    title: const Text(
                      'Use sample locations',
                      style: AppText.body,
                    ),
                    subtitle: const Text(
                      'Optional demo preference. No GPS data is collected.',
                      style: AppText.caption,
                    ),
                    value: user.locationAllowed,
                    onChanged: saving || leaving
                        ? null
                        : (value) {
                            user.locationAllowed = value;
                            store.refresh();
                          },
                  ),
                ),
              ],
              if (error != null)
                Padding(
                  key: errorAnchor,
                  padding: const EdgeInsets.only(top: AppSpace.lg),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: AppText.caption.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
