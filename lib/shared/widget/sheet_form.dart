import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class FormSection extends StatelessWidget {
  const FormSection({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(label.toUpperCase(), style: capsLabelStyle(context)),
      child,
    ],
  );
}

class FormSegments<T> extends StatelessWidget {
  const FormSegments({
    super.key,
    required this.values,
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final List<T> values;
  final String Function(T value) label;
  final T selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppStyle.of(context).well,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          spacing: 4,
          children: [
            for (final T value in values)
              Expanded(
                child: Material(
                  color: value == selected
                      ? accent.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(
                    AppStyle.of(context).smallRadius,
                  ),
                  child: InkWell(
                    onTap: () => onPick(value),
                    borderRadius: BorderRadius.circular(
                      AppStyle.of(context).smallRadius,
                    ),
                    child: SizedBox(
                      height: 36,
                      child: Center(
                        child: Text(
                          label(value),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: value == selected
                                ? FontWeight.w500
                                : FontWeight.w400,
                            color: value == selected
                                ? accent
                                : dimTextColor(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FormChips<T> extends StatelessWidget {
  const FormChips({
    super.key,
    required this.values,
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final List<T> values;
  final String Function(T value) label;
  final T selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final T value in values)
          Material(
            color: value == selected
                ? accent.withValues(alpha: 0.16)
                : AppStyle.of(context).well,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).smallRadius,
              ),
              side: BorderSide(
                color: value == selected
                    ? accent.withValues(alpha: 0.5)
                    : Colors.transparent,
              ),
            ),
            child: InkWell(
              onTap: () => onPick(value),
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).smallRadius,
              ),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label(value),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: value == selected
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: value == selected ? accent : dimTextColor(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class FormTextField extends StatefulWidget {
  const FormTextField({
    super.key,
    required this.value,
    required this.hint,
    required this.onChanged,
    this.icon,
    this.focusNode,
    this.selectOnFocus = false,
  });

  final String? value;
  final String hint;
  final ValueChanged<String?> onChanged;
  final IconData? icon;
  final FocusNode? focusNode;
  final bool selectOnFocus;

  @override
  State<FormTextField> createState() => _FormTextFieldState();
}

class _FormTextFieldState extends State<FormTextField> {
  late final TextEditingController text = TextEditingController(
    text: widget.value,
  );

  @override
  void initState() {
    super.initState();
    widget.focusNode?.addListener(_select);
  }

  void _select() {
    if (widget.selectOnFocus && (widget.focusNode?.hasFocus ?? false)) {
      text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: text.text.length,
      );
    }
  }

  @override
  void didUpdateWidget(FormTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.value ?? '') != text.text.trim()) {
      text.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_select);
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: text,
      focusNode: widget.focusNode,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: (value) {
        final String trimmed = value.trim();
        widget.onChanged(trimmed.isEmpty ? null : trimmed);
      },
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppStyle.of(context).well,
        hintText: widget.hint,
        hintStyle: TextStyle(color: dimTextColor(context, lowTextOpacity)),
        prefixIcon: widget.icon == null
            ? null
            : Icon(widget.icon, size: 20, color: dimTextColor(context)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
      ),
    );
  }
}

class SheetFiltersButton extends StatelessWidget {
  const SheetFiltersButton({
    super.key,
    required this.open,
    required this.count,
    required this.onTap,
  });

  final bool open;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    final bool active = open || count > 0;
    return Material(
      color: active
          ? accent.withValues(alpha: 0.08)
          : AppStyle.of(context).well,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        side: BorderSide(color: active ? accent : Colors.transparent),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: Container(
          height: 40,
          padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(
                Icons.tune,
                size: 18,
                color: active ? accent : dimTextColor(context),
              ),
              Text(
                'Filters',
                style: TextStyle(
                  fontSize: 14,
                  color: active ? accent : dimTextColor(context),
                ),
              ),
              if (count > 0)
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SheetClearButton extends StatelessWidget {
  const SheetClearButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      foregroundColor: dimTextColor(context),
      textStyle: const TextStyle(fontSize: 14),
    ),
    child: const Text('Clear'),
  );
}
