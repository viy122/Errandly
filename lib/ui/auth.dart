import 'package:flutter/material.dart';

import '../state/errand_store.dart';
import 'auth_input.dart';
import 'presentation.dart';
import 'components.dart';
import 'mascot_splash.dart' show mascotAsset;
import 'motion.dart';
import 'onboarding.dart';
import 'registration_page.dart';
import 'theme.dart';
import 'design_tokens.dart';

export 'registration_page.dart';
export 'verification_page.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key, required this.store});
  final ErrandStore store;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > 800;
          final intro = Container(
            padding: EdgeInsets.all(wide ? 60 : 28),
            color: pale,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Brand(size: 64),
                const SizedBox(height: 38),
                const Tag('YOUR DAY. YOUR COMMUNITY.', icon: Icons.public),
                const SizedBox(height: 22),
                const Text(
                  'Small errands.\nMore possibilities.',
                  style: AppText.heading,
                ),
                const SizedBox(height: 22),
                const Text(
                  'Your time is valuable. Let someone else do the small things.',
                  style: TextStyle(fontSize: 17, height: 1.6, color: muted),
                ),
                const SizedBox(height: 18),
                const Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  children: [
                    Tag('Verified users', icon: Icons.verified_outlined),
                    Tag('Secure payments', icon: Icons.lock_outline),
                    Tag('Help anywhere', icon: Icons.favorite_outline),
                  ],
                ),
              ],
            ),
          );
          final actions = Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'A little help,\nright around the corner.',
                  style: AppText.heading,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Post an errand or earn on your own schedule. Nearby or across cities, one account opens up more possibilities.',
                  style: TextStyle(color: muted, height: 1.6),
                ),
                const SizedBox(height: 30),
                FilledButton(
                  onPressed: () => sheet(context, AuthForm(store: store)),
                  child: const Text('Log in'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => openRegistration(context, store),
                  child: const Text('Create an account'),
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: store.busy || !store.demoEnabled
                      ? null
                      : () => attempt(context, () async {
                          await store.demo('anna');
                        }),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Continue as Demo User',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                TextButton.icon(
                  onPressed: () => openGuide(context),
                  icon: const Icon(Icons.auto_stories_outlined),
                  label: const Text('How Errandly works'),
                ),
                note(
                  store.databaseBacked
                      ? 'Connected to MySQL. Accounts, errands and proof images are saved. Payments and verification are simulated.'
                      : 'Interactive prototype. Payments and verification are simulated. Data and proof images last for this session.',
                  icon: Icons.science_outlined,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Everyday errands. Any location.\nPowered by people, wherever life takes you.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: muted, height: 1.6),
                ),
              ],
            ),
          );
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: wide
                  ? IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(flex: 6, child: intro),
                          Expanded(
                            flex: 4,
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 420,
                                ),
                                child: actions,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(children: [intro, actions]),
            ),
          );
        },
      ),
    ),
  );
}

/// Public entry keeps the existing authentication form in a scrollable column.
class PublicLogin extends StatelessWidget {
  const PublicLogin({super.key, required this.store});
  final ErrandStore store;
  @override
  Widget build(BuildContext context) => Theme(
    data: loginTheme(),
    child: Scaffold(
      body: DecoratedBox(
        decoration: authBackground,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Align(
                    alignment: const Alignment(0, -.15),
                    child: ConstrainedBox(
                      key: const ValueKey('public-login-width'),
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Entrance(
                        duration: const Duration(milliseconds: 320),
                        offset: 10,
                        child: AuthForm(store: store, embedded: true),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.store,
    this.signup = false,
    this.embedded = false,
  });
  final ErrandStore store;
  final bool signup;
  final bool embedded;
  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(), password = TextEditingController();
  bool demoWorking = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.store.busy || demoWorking) return;
    FocusScope.of(context).unfocus();
    if (!validateAndReveal(form)) return;
    if (await attempt(context, () async {
      await widget.store.login(email.text, password.text);
    })) {
      if (mounted && !widget.embedded) Navigator.pop(context);
    }
  }

  Future<void> continueDemo() async {
    if (widget.store.busy || demoWorking) return;
    setState(() => demoWorking = true);
    final success = await attempt(context, () async {
      await widget.store.demo('anna');
    });
    if (!mounted) return;
    setState(() => demoWorking = false);
    if (success && !widget.embedded) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.signup) return RegistrationPage(store: widget.store);
    final compact = MediaQuery.sizeOf(context).height < 710;
    final logoSize = compact ? 104.0 : 136.0;
    return Theme(
      data: authFormTheme(),
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          primary: !widget.embedded,
          physics: widget.embedded
              ? const NeverScrollableScrollPhysics()
              : null,
          padding: EdgeInsets.symmetric(
            horizontal: ((box.maxWidth - 288) / 2).clamp(16.0, 24.0),
            vertical: compact ? 10 : 20,
          ),
          child: FocusTraversalGroup(
            policy: WidgetOrderTraversalPolicy(),
            child: Stack(
              children: [
                Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Image.asset(
                            mascotAsset,
                            width: logoSize,
                            height: logoSize,
                            semanticLabel: 'Errandly',
                          ),
                          if (!widget.embedded)
                            Positioned(
                              left: 0,
                              child: IconButton(
                                tooltip: 'Close login',
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.close),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: compact ? 4 : 12),
                      Semantics(
                        header: true,
                        child: Text(
                          'Welcome back',
                          textAlign: TextAlign.center,
                          style: AppText.heading.copyWith(
                            fontSize: compact ? 26 : 29,
                            letterSpacing: -.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Log in to your Errandly account.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 14),
                      ),
                      SizedBox(height: compact ? 18 : 28),
                      AuthInput(
                        label: 'Email',
                        icon: Icons.mail_outline_rounded,
                        hintText: 'you@example.com',
                        bottomSpacing: compact ? 12 : 18,
                        controller: email,
                        fieldKey: const ValueKey('login-email'),
                        validator: (v) =>
                            v != null &&
                                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(v)
                            ? null
                            : 'Enter a valid email',
                      ),
                      AuthInput(
                        label: 'Password',
                        icon: Icons.lock_outline_rounded,
                        hintText: 'Enter your password',
                        bottomSpacing: 0,
                        controller: password,
                        fieldKey: const ValueKey('login-password'),
                        password: true,
                        onSubmitted: (_) => submit(),
                        validator: (v) => v != null && v.length >= 6
                            ? null
                            : 'Use at least 6 characters',
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          onPressed: () => sheet(
                            context,
                            ForgotPassword(store: widget.store),
                          ),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      SizedBox(height: compact ? 4 : 10),
                      AsyncActionButton(
                        enabled: !widget.store.busy && !demoWorking,
                        onPressed: submit,
                        label: 'Log in',
                        loadingLabel: 'Signing in…',
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          textStyle: AppText.section.copyWith(
                            fontFamily: AppText.font,
                            fontSize: 14,
                          ),
                        ),
                        onPressed: () => openRegistration(
                          context,
                          widget.store,
                          closeLogin: !widget.embedded,
                        ),
                        child: const Text(
                          'Create an account',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      if (widget.store.demoEnabled) ...[
                        SizedBox(height: compact ? 6 : 16),
                        TextButton(
                          style: TextButton.styleFrom(backgroundColor: pale),
                          onPressed: widget.store.busy || demoWorking
                              ? null
                              : continueDemo,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  demoWorking
                                      ? 'Entering demo...'
                                      : 'Continue as Demo User',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Positioned(right: 0, top: 0, child: PresentationButton()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ForgotPassword extends StatefulWidget {
  const ForgotPassword({super.key, required this.store});
  final ErrandStore store;
  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  final email = TextEditingController();
  bool sent = false;
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageTitle('Reset password', 'A fresh start for your account.'),
        if (sent)
          note(
            'A reset-link email is simulated for ${email.text}. No real email was sent. Existing demo passwords remain demo123.',
          )
        else
          field('Email', email),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            if (sent) {
              Navigator.pop(context);
            } else if (RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email.text)) {
              setState(() => sent = true);
            } else {
              toast(context, 'Enter a valid email address.');
            }
          },
          child: Text(sent ? 'Done' : 'Simulate reset email'),
        ),
      ],
    ),
  );
}
