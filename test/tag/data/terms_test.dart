import 'package:e1547/tag/tag.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QueryFieldController', () {
    late QueryFieldController controller;

    setUp(() => controller = QueryFieldController(query: 'riolu  -human'));

    tearDown(() => controller.dispose());

    void type(String value) =>
        controller.text.text = '${controller.text.text}$value';

    void erase() => controller.text.text = '';

    test('a query becomes one chip per term', () {
      expect(controller.terms, ['riolu', '-human']);
      expect(controller.query, 'riolu -human');
    });

    test('a space commits the typed text as a chip', () {
      type('solo');
      expect(controller.terms, ['riolu', '-human']);
      expect(controller.query, 'riolu -human solo');

      type(' ');

      expect(controller.terms, ['riolu', '-human', 'solo']);
      expect(controller.typed, '');
    });

    test('pasted text splits into chips and keeps the last word typed', () {
      type('solo rating:s aur');

      expect(controller.terms, ['riolu', '-human', 'solo', 'rating:s']);
      expect(controller.typed, 'aur');
    });

    test('backspace on an empty field selects the last chip, then removes', () {
      erase();
      expect(controller.selected, 1);
      expect(controller.terms, ['riolu', '-human']);

      erase();

      expect(controller.terms, ['riolu']);
      expect(controller.selected, isNull);
    });

    test('a term already in the query is not added again', () {
      type('riolu ');

      expect(controller.terms, ['riolu', '-human']);
    });

    test('a term with another prefix replaces the one in the query', () {
      controller.commit('human');

      expect(controller.terms, ['riolu', 'human']);
    });

    test('a pasted group stays one term', () {
      type('( ~type:mp4 ~type:webm ) solo ');

      expect(controller.terms, [
        'riolu',
        '-human',
        '( ~type:mp4 ~type:webm )',
        'solo',
      ]);
    });

    test('a group typed word by word stays one term and closes at its '
        'bracket', () {
      for (final String word in ['(', '~solo', '~duo', ')', 'feral']) {
        type('$word ');
      }

      expect(controller.terms, ['riolu', '-human', '( ~solo ~duo )', 'feral']);
    });

    test('a typed bracket waits as an empty group until its first member', () {
      type('-( ');
      expect(controller.pending, '-');
      expect(controller.terms, ['riolu', '-human']);
      expect(controller.query, 'riolu -human');

      type('~sketch ');

      expect(controller.pending, isNull);
      expect(controller.terms, ['riolu', '-human', '-( ~sketch )']);
      expect(controller.open, 2);
    });

    test('a typed group keeps its prefix and its members as typed', () {
      type('( solo -duo ) ~( fox ~duo ');

      expect(controller.terms, [
        'riolu',
        '-human',
        '( solo -duo )',
        '~( fox ~duo )',
      ]);
    });

    test('backspace takes back an empty group before any chip', () {
      type('( ');
      erase();

      expect(controller.pending, isNull);
      expect(controller.selected, isNull);
      expect(controller.terms, ['riolu', '-human']);
    });

    test('the query puts a word still being typed into its group', () {
      type('( ');
      type('solo');
      expect(controller.query, 'riolu -human ( solo )');

      type(' duo');

      expect(controller.query, 'riolu -human ( solo duo )');
    });

    test('a committed suggestion with spaces adds each term', () {
      controller.commit('lucario solo');

      expect(controller.terms, ['riolu', '-human', 'lucario', 'solo']);
    });

    test('Any of turns a term into an open group that takes what is typed '
        'next', () {
      controller.group(0);
      expect(controller.terms, ['( ~riolu )', '-human']);
      expect(controller.open, 0);

      type('lucario ');

      expect(controller.terms, ['( ~riolu ~lucario )', '-human']);
      expect(controller.query, '( ~riolu ~lucario ) -human');
    });

    test('selecting a chip closes the open group', () {
      controller.group(0);
      controller.select(1);
      expect(controller.open, isNull);

      controller.commit('solo');

      expect(controller.terms, ['( ~riolu )', '-human', 'solo']);
    });

    test('a member that leaves stands after its group, and a group of one '
        'becomes its member', () {
      controller.commit('( ~solo ~lucario ~feral )');

      controller.leave(2, 0);
      expect(controller.terms, [
        'riolu',
        '-human',
        '( ~lucario ~feral )',
        'solo',
      ]);

      controller.leave(2, 0, excluded: true);
      expect(controller.terms, [
        'riolu',
        '-human',
        'feral',
        '-lucario',
        'solo',
      ]);
    });

    test('a member leaves with its own prefix', () {
      controller.commit('( solo -duo feral )');

      controller.leave(2, 1);

      expect(controller.terms, ['riolu', '-human', '( solo feral )', '-duo']);
    });

    test('removing members down to one keeps the group prefix on the last', () {
      controller.commit('-( ~sketch ~monochrome )');

      controller.removeMember(2, 1);

      expect(controller.terms, ['riolu', '-human', '-sketch']);

      controller.commit('~( solo feral )');
      controller.removeMember(3, 0);

      expect(controller.terms, ['riolu', '-human', '-sketch', '~feral']);
    });

    test('a selected group takes what is typed next, with ~ when every '
        'member has one', () {
      controller.commit('( ~solo ~duo )');
      controller.commit('( fox -wolf )');
      controller.commit('aura');

      controller.select(2);
      expect(controller.open, 2);
      type('feral ');
      controller.select(3);
      type('anthro ');
      controller.select(4);
      expect(controller.open, isNull);
      type('pose ');

      expect(controller.terms, [
        'riolu',
        '-human',
        '( ~solo ~duo ~feral )',
        '( fox -wolf anthro )',
        'aura',
        'pose',
      ]);
    });

    test('a member is selected apart from its group', () {
      controller.commit('( ~solo ~duo )');

      controller.selectMember(2, 1);
      expect((controller.selected, controller.selectedMember), (2, 1));

      controller.select(2);
      expect((controller.selected, controller.selectedMember), (2, null));
    });
  });

  test(
    'a group reads its members, how they combine and whether it leaves them out',
    () {
      expect(groupMembers('( ~solo ~duo )'), ['solo', 'duo']);
      expect(groupExcluded('( ~solo ~duo )'), isFalse);
      expect(groupExcluded('-( ~solo ~duo )'), isTrue);
      expect(groupMembers('( solo -duo )'), ['solo', '-duo']);
      expect(groupMembers('( ~solo duo )'), ['~solo', 'duo']);
      expect(groupMembers('solo'), isEmpty);
      expect(anyOfGroup(['solo', 'duo'], excluded: true), '-( ~solo ~duo )');
      expect(groupMemberWords('( ~solo ~big_ears )'), 'any of solo, big ears');
      expect(
        groupMemberWords('-( ~sketch ~monochrome )'),
        'none of sketch, monochrome',
      );
      expect(groupMemberWords('( solo duo )'), 'all of solo, duo');
      expect(groupMemberWords('-( solo duo )'), 'not all of solo, duo');
      expect(groupLabel('( )'), 'all of');
      expect(groupMemberWords('solo'), isNull);
      expect(tagPreviewNames(['riolu', '( ~solo ~duo )']), [
        'riolu',
        'solo',
        'duo',
      ]);
    },
  );
}
