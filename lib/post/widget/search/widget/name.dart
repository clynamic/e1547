import 'package:e1547/post/post.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class NameSearchSheet<P> extends StatefulWidget {
  const NameSearchSheet({
    super.key,
    required this.params,
    required this.name,
    required this.hint,
    required this.suggestions,
    required this.onSubmit,
    this.filters,
    this.count,
    this.clear,
  });

  final P params;
  final String? name;
  final String Function(P params) hint;
  final Widget Function(P params, String typed) suggestions;
  final Widget Function(P params, ValueChanged<P> onChange)? filters;
  final int Function(P params)? count;
  final P Function(P params)? clear;
  final void Function(P params, String? name) onSubmit;

  @override
  State<NameSearchSheet<P>> createState() => _NameSearchSheetState<P>();
}

class _NameSearchSheetState<P> extends State<NameSearchSheet<P>>
    with FocusOnArrival {
  late final TextEditingController text = TextEditingController(
    text: widget.name,
  );
  final FocusNode focus = FocusNode();
  late P params = widget.params;

  @override
  FocusNode get arrivalFocus => focus;
  bool filters = false;

  @override
  void initState() {
    super.initState();
    focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (focus.hasFocus && filters) setState(() => filters = false);
  }

  @override
  void dispose() {
    focus.removeListener(_onFocus);
    text.dispose();
    focus.dispose();
    super.dispose();
  }

  void submit() {
    final String name = text.text.trim();
    widget.onSubmit(params, name.isEmpty ? null : name);
    Navigator.of(context).pop();
  }

  void _toggleFilters() {
    if (!filters) focus.unfocus();
    setState(() => filters = !filters);
  }

  @override
  Widget build(BuildContext context) {
    final bool left = Handedness.of(context) == Handedness.left;
    final Color well = AppStyle.of(context).well;
    final int count = widget.count?.call(params) ?? 0;
    final P Function(P params)? clear = widget.clear;
    return ListenableBuilder(
      listenable: Listenable.merge([text, focus]),
      builder: (context, child) {
        final String typed = text.text.trim();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetGrip(),
            if (!filters && typed.isNotEmpty)
              Flexible(
                child: SingleChildScrollView(
                  primary: false,
                  reverse: true,
                  child: Debounced(
                    value: typed,
                    builder: (context, typed) =>
                        widget.suggestions(params, typed),
                  ),
                ),
              ),
            if (filters)
              Flexible(
                child: SingleChildScrollView(
                  primary: false,
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                  child: widget.filters!(
                    params,
                    (value) => setState(() => params = value),
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: filters
                  ? BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppStyle.of(context).line),
                      ),
                    )
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Row(
                    textDirection: left ? TextDirection.rtl : TextDirection.ltr,
                    spacing: 8,
                    children: [
                      if (widget.filters != null)
                        SheetFiltersButton(
                          open: filters,
                          count: count,
                          onTap: _toggleFilters,
                        ),
                      if (clear != null && count > 0)
                        SheetClearButton(
                          onTap: () => setState(() => params = clear(params)),
                        ),
                      const Spacer(),
                      SheetSearchButton(onTap: submit),
                    ],
                  ),
                  SheetTextField(
                    key: const ValueKey('field'),
                    controller: text,
                    focusNode: focus,
                    hint: widget.hint(params),
                    color: well,
                    onSubmit: submit,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class SheetTextField extends StatelessWidget {
  const SheetTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.color,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final Color color;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      borderSide: BorderSide(color: color),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => onSubmit(),
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: color,
        hintText: hint,
        hintStyle: TextStyle(color: dimTextColor(context, lowTextOpacity)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 13,
        ),
        enabledBorder: border(
          theme.colorScheme.onSurface.withValues(alpha: 0.12),
        ),
        focusedBorder: border(theme.colorScheme.primary.withValues(alpha: 0.6)),
      ),
    );
  }
}

class NameSearchDock extends StatelessWidget {
  const NameSearchDock({
    super.key,
    required this.params,
    required this.name,
    required this.hint,
    required this.words,
    required this.sheet,
    this.count,
  });

  final Listenable params;
  final String? Function() name;
  final String Function() hint;
  final String Function() words;
  final int Function()? count;
  final AppSheet<void> Function() sheet;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return SearchDock(
      sheet: sheet,
      child: ListenableBuilder(
        listenable: params,
        builder: (context, child) {
          final String name = this.name() ?? '';
          final int count = this.count?.call() ?? 0;
          return Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? hint() : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        color: name.isEmpty
                            ? dimTextColor(context, lowTextOpacity)
                            : null,
                      ),
                    ),
                    Text(
                      words(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: dimTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (count > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Icon(Icons.tune, size: 16, color: accent),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

AppSheet<void> floatingSearchSheet({required WidgetBuilder builder}) =>
    AppSheet<void>(floating: true, builder: builder);
