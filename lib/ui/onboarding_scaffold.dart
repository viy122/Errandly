import 'package:flutter/material.dart';

import 'design_components.dart';
import 'design_tokens.dart';
import 'theme.dart';

/// A single keyboard-aware scroll area, shared header and pinned primary action.
class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({
    super.key,
    required this.child,
    required this.action,
    required this.headerLabel,
    this.onBack,
    this.backLabel = 'Back',
    this.backKey,
    this.progress,
    this.controller,
  });
  final Widget child, action;
  final String headerLabel, backLabel;
  final Key? backKey;
  final VoidCallback? onBack;
  final double? progress;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => Theme(
    data: errandlyPageTheme(),
    child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSize.onboardingWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.sm,
                    AppSpace.xs,
                    AppSpace.lg,
                    AppSpace.sm,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        key: backKey ?? const ValueKey('onboarding-back'),
                        tooltip: backLabel,
                        onPressed: onBack,
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ErrandlyWordmark(),
                        ),
                      ),
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            headerLabel,
                            textAlign: TextAlign.right,
                            style: AppText.caption,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (progress != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3,
                      semanticsLabel: headerLabel,
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: controller,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: child,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    AppSpace.sm,
                    AppSpace.lg,
                    AppSpace.md,
                  ),
                  child: action,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
