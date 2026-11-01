import 'package:e1547/markup/markup.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('markup reads dim and the names of links in the link colour', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (inner) {
            context = inner;
            return const SizedBox();
          },
        ),
      ),
    );
    final DTextEditingController controller = DTextEditingController(
      text: 'The [b]light[/b] like [[lucario]] and "this":/posts/1 one',
    );
    final List<TextSpan> spans = controller
        .buildTextSpan(context: context, withComposing: false)
        .children!
        .cast<TextSpan>();
    final Color mark = dimTextColor(context, lowTextOpacity);
    final Color link = Theme.of(context).colorScheme.secondary;

    expect(
      [for (final span in spans) (span.text, span.style?.color)],
      [
        ('The ', null),
        ('[b]', mark),
        ('light', null),
        ('[/b]', mark),
        (' like ', null),
        ('[[', mark),
        ('lucario', link),
        (']]', mark),
        (' and ', null),
        ('"', mark),
        ('this', link),
        ('":/posts/1', mark),
        (' one', null),
      ],
    );
  });

  test(
    'formatting wraps the selection and leaves the cursor before the end',
    () {
      final TextEditingController controller = TextEditingController(
        text: 'hello world',
      )..selection = const TextSelection(baseOffset: 6, extentOffset: 11);

      controller.enclose('[b]', '[/b]');

      expect(controller.text, 'hello [b]world[/b]');
      expect(controller.selection, const TextSelection.collapsed(offset: 14));
    },
  );

  test('a link with a name leaves the cursor past the colon', () {
    final TextEditingController named = TextEditingController(text: 'see this')
      ..selection = const TextSelection(baseOffset: 4, extentOffset: 8);
    named.enclose('"', '":', past: true);

    expect(named.text, 'see "this":');
    expect(named.selection, const TextSelection.collapsed(offset: 11));

    final TextEditingController empty = TextEditingController(text: 'see ')
      ..selection = const TextSelection.collapsed(offset: 4);
    empty.enclose('"', '":', past: true);

    expect(empty.text, 'see "":');
    expect(empty.selection, const TextSelection.collapsed(offset: 5));
  });
}
