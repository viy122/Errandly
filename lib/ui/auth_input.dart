import 'package:flutter/material.dart';

/// Shared labeled input for login and registration, using the app's field theme.
class AuthInput extends StatefulWidget {
  const AuthInput({
    super.key,
    required this.label,
    required this.controller,
    required this.fieldKey,
    required this.validator,
    this.password = false,
    this.onSubmitted,
    this.onChanged,
    this.keyboardType,
    this.inputAction,
    this.icon,
    this.hintText,
    this.bottomSpacing,
    this.autofillHints,
    this.helperText,
    this.autovalidateMode = AutovalidateMode.disabled,
  });
  final String label;
  final TextEditingController controller;
  final Key fieldKey;
  final String? Function(String?) validator;
  final bool password;
  final ValueChanged<String>? onSubmitted, onChanged;
  final TextInputType? keyboardType;
  final TextInputAction? inputAction;
  final IconData? icon;
  final String? hintText;
  final double? bottomSpacing;
  final Iterable<String>? autofillHints;
  final String? helperText;
  final AutovalidateMode autovalidateMode;

  @override
  State<AuthInput> createState() => _AuthInputState();
}

class _AuthInputState extends State<AuthInput> {
  bool obscure = true;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      bottom:
          widget.bottomSpacing ??
          (Theme.of(context).inputDecorationTheme.isDense ? 12 : 16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w500)),
        SizedBox(
          height: Theme.of(context).inputDecorationTheme.isDense ? 5 : 8,
        ),
        Semantics(
          label: widget.label,
          child: TextFormField(
            key: widget.fieldKey,
            controller: widget.controller,
            scrollPadding: EdgeInsets.fromLTRB(
              16,
              24,
              16,
              Theme.of(context).inputDecorationTheme.isDense ? 24 : 96,
            ),
            validator: widget.validator,
            autovalidateMode: widget.autovalidateMode,
            keyboardType:
                widget.keyboardType ??
                (widget.password
                    ? TextInputType.visiblePassword
                    : TextInputType.emailAddress),
            textInputAction:
                widget.inputAction ??
                (widget.password ? TextInputAction.done : TextInputAction.next),
            autofillHints:
                widget.autofillHints ??
                [
                  widget.password
                      ? AutofillHints.password
                      : AutofillHints.username,
                ],
            autocorrect: false,
            enableSuggestions: false,
            obscureText: widget.password && obscure,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
            decoration: InputDecoration(
              hintText:
                  widget.hintText ??
                  (widget.icon != null
                      ? null
                      : widget.password
                      ? 'Enter your password'
                      : 'you@example.com'),
              prefixIcon: widget.icon == null
                  ? null
                  : Icon(widget.icon, size: 20),
              helperText: widget.helperText,
              helperMaxLines: 2,
              suffixIcon: widget.password
                  ? IconButton(
                      tooltip: obscure
                          ? 'Show ${widget.label.toLowerCase()}'
                          : 'Hide ${widget.label.toLowerCase()}',
                      onPressed: () => setState(() => obscure = !obscure),
                      color: obscure
                          ? null
                          : Theme.of(context).colorScheme.primary,
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    ),
  );
}
