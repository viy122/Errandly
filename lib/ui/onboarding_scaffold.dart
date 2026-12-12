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
    this.headerTitle,
    this.headerAction,
  });
  final Widget child, action;
  final String headerLabel, backLabel;
  final Key? backKey;
  final VoidCallback? onBack;
  final double? progress;
  final ScrollController? controller;
  final Widget? headerTitle, headerAction;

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
                  child:
                      headerTitle != null &&
                          MediaQuery.textScalerOf(context).scale(15) > 21
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  key:
                                      backKey ??
                                      const ValueKey('onboarding-back'),
                                  tooltip: backLabel,
                                  onPressed: onBack,
                                  icon: const Icon(Icons.arrow_back),
                                ),
                                Expanded(child: headerTitle!),
                              ],
                            ),
                            if (headerAction != null)
                              Align(
                                alignment: Alignment.centerRight,
                                child: headerAction!,
                              ),
                          ],
                        )
                      : Row(
                          children: [
                            IconButton(
                              key: backKey ?? const ValueKey('onboarding-back'),
                              tooltip: backLabel,
                              onPressed: onBack,
                              icon: const Icon(Icons.arrow_back),
                            ),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: headerTitle ?? const ErrandlyWordmark(),
                              ),
                            ),
                            const SizedBox(width: AppSpace.md),
                            if (headerAction != null)
                              Flexible(child: headerAction!)
                            else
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
                if (headerTitle != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        headerLabel,
                        style: AppText.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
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
