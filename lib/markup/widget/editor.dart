import 'package:e1547/markup/markup.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:overflow_view/overflow_view.dart';

class DTextEditor extends StatelessWidget {
  const DTextEditor({
    super.key,
    this.title,
    required this.onSubmitted,
    this.onClosed,
    this.content,
  });

  final Widget? title;
  final String? content;
  final TextEditorSubmit onSubmitted;
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) {
    return TextEditor(
      onSubmitted: onSubmitted,
      onClosed: onClosed,
      title: title,
      content: content,
      toolbar: (context, controller) => DTextEditorBar(controller: controller),
      preview: (context, controller) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              if (controller.text.trim().isNotEmpty) {
                return DText(controller.text);
              } else {
                return Text(
                  'your text here',
                  style: TextStyle(
                    color: dimTextColor(context, lowTextOpacity),
                    fontStyle: FontStyle.italic,
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }
}

class DTextEditorBar extends StatefulWidget {
  const DTextEditorBar({super.key, required this.controller});

  final TextEditingController controller;

  @override
  State<DTextEditorBar> createState() => _DTextEditorBarState();
}

class _DTextEditorBarState extends State<DTextEditorBar> {
  bool showBlocks = false;

  @override
  Widget build(BuildContext context) {
    void enclose(String blockTag, {String? endTag}) {
      int base = widget.controller.selection.baseOffset;
      int extent = widget.controller.selection.extentOffset;

      int start;
      int end;
      if (base <= extent) {
        start = base;
        end = extent;
      } else {
        start = extent;
        end = base;
      }

      String before = widget.controller.text.substring(0, start);
      String block = widget.controller.text.substring(start, end);
      String after = widget.controller.text.substring(end);

      String blockStart = '[$blockTag]$block';
      String blockEnd = '[/${endTag ?? blockTag}]';
      int cursorOffset = before.length + blockStart.length;

      block = blockStart + blockEnd;
      widget.controller.text = '$before$block$after';

      widget.controller.selection = TextSelection(
        baseOffset: cursorOffset,
        extentOffset: cursorOffset,
      );
    }

    Widget blockButtons() {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.subject),
            onPressed: () => enclose('section,expanded=', endTag: 'section'),
            tooltip: 'Section',
          ),
          IconButton(
            icon: const Icon(Icons.format_quote),
            onPressed: () => enclose('quote'),
            tooltip: 'Quote',
          ),
          IconButton(
            icon: const Icon(Icons.code),
            onPressed: () => enclose('code'),
            tooltip: 'Code',
          ),
          IconButton(
            icon: const Icon(Icons.warning),
            onPressed: () => enclose('spoiler'),
            tooltip: 'Spoiler',
          ),
        ],
      );
    }

    Widget textButtons() {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.format_bold),
            onPressed: () => enclose('b'),
            tooltip: 'Bold',
          ),
          IconButton(
            icon: const Icon(Icons.format_italic),
            onPressed: () => enclose('i'),
            tooltip: 'Italic',
          ),
          IconButton(
            icon: const Icon(Icons.format_underlined),
            onPressed: () => enclose('u'),
            tooltip: 'Underlined',
          ),
          IconButton(
            icon: const Icon(Icons.format_strikethrough),
            onPressed: () => enclose('s'),
            tooltip: 'Strikethrough',
          ),
        ],
      );
    }

    Widget switcher() {
      return IntrinsicHeight(
        child: Row(
          children: [
            const VerticalDivider(),
            ExpandIcon(
              isExpanded: showBlocks,
              onPressed: (value) => setState(() {
                showBlocks = !value;
              }),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
      child: OverflowView(
        children: [
          CrossFade(
            showChild: showBlocks,
            secondChild: textButtons(),
            child: blockButtons(),
          ),
          CrossFade(
            showChild: showBlocks,
            secondChild: blockButtons(),
            child: textButtons(),
          ),
          const SizedBox(width: 48),
        ],
        builder: (context, remaining) =>
            remaining == 3 ? const SizedBox() : switcher(),
      ),
    );
  }
}

final RegExp _dtextMarkup = RegExp(
  r'(\[\[)([^\]\n]*)(\]\])|(\{\{)([^}\n]*)(\}\})|(")([^"\n]+)(":\S*)|\[/?[a-zA-Z]+(?:=[^\]\n]*)?\]',
);

class DTextEditingController extends TextEditingController {
  DTextEditingController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final TextStyle mark = TextStyle(
      color: dimTextColor(context, lowTextOpacity),
    );
    final TextStyle link = TextStyle(
      color: Theme.of(context).colorScheme.secondary,
    );
    final List<TextSpan> spans = [];
    int last = 0;
    for (final RegExpMatch match in _dtextMarkup.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start)));
      }
      final int? open = [1, 4, 7].where((e) => match[e] != null).firstOrNull;
      if (open case final open?) {
        spans.addAll([
          TextSpan(text: match[open], style: mark),
          TextSpan(text: match[open + 1], style: link),
          TextSpan(text: match[open + 2], style: mark),
        ]);
      } else {
        spans.add(TextSpan(text: match[0], style: mark));
      }
      last = match.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: style, children: spans);
  }
}

extension DTextFormatting on TextEditingController {
  void enclose(String start, String end, {bool past = false}) {
    final TextSelection range = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    final String inner = range.textInside(text);
    value = TextEditingValue(
      text: text.replaceRange(range.start, range.end, '$start$inner$end'),
      selection: TextSelection.collapsed(
        offset:
            range.start +
            start.length +
            inner.length +
            (past && inner.isNotEmpty ? end.length : 0),
      ),
    );
  }
}
