import 'package:flutter/material.dart';

import '../example_symbol.dart';

/// The clear button only occupies space while editing a non-empty field.
class FormInput extends StatelessWidget {
  const FormInput({
    super.key,
    required this.inputKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.enabled,
    this.identifier = false,
    this.height = 48,
    this.onChanged,
    this.onSubmitted,
    this.action = TextInputAction.done,
  });
  final Key inputKey;
  final String label, hint;
  final TextEditingController controller;
  final bool enabled, identifier;
  final double height;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  final TextInputAction action;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    child: Builder(
      builder: (context) {
        final editing = enabled && Focus.of(context).hasFocus;
        return TextField(
          key: inputKey,
          controller: controller,
          style: const TextStyle(fontSize: 17, height: 1.2),
          enabled: enabled,
          autocorrect: !identifier,
          enableSuggestions: !identifier,
          textInputAction: action,
          onChanged: onChanged,
          onSubmitted: (_) => onSubmitted?.call(),
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
          decoration: InputDecoration(
            hintText: hint,
            labelText: label,
            constraints: BoxConstraints(minHeight: height),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 8,
              vertical: (height - 22) / 2,
            ),
            suffixIconConstraints: const BoxConstraints.tightFor(
              width: 48,
              height: 48,
            ),
            suffixIcon: editing
                ? ValueListenableBuilder(
                    valueListenable: controller,
                    builder: (_, value, _) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                            icon: const SymbolIcon(
                              ExampleSymbol.clear,
                              size: 18,
                              color: Colors.black38,
                            ),
                            onPressed: () {
                              controller.clear();
                              onChanged?.call('');
                            },
                          ),
                  )
                : null,
          ),
        );
      },
    ),
  );
}
