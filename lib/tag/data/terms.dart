import 'package:e1547/tag/tag.dart';
import 'package:flutter/widgets.dart';

const String _anchor = '​';

class QueryFieldController extends ChangeNotifier {
  QueryFieldController({String query = ''}) {
    _add(_split(query));
    text.addListener(_onText);
  }

  final TextEditingController text = TextEditingController(text: _anchor);

  final List<String> _terms = [];
  int? _selected;
  int? _member;
  int? _open;
  bool _raw = false;
  String? _pending;
  bool _writing = false;

  List<String> get terms => List.unmodifiable(_terms);

  int? get selected => _selected;

  int? get selectedMember => _member;

  int? get open => _open;

  String? get pending => _pending;

  String get typed => text.text.replaceAll(_anchor, '');

  String get query {
    final List<String> terms = [..._terms];
    final String typed = this.typed.trim();
    if (typed.isNotEmpty && !groupOpeners.contains(typed) && typed != ')') {
      if (_pending case final String prefix) {
        terms.add(groupOf([typed], prefix: prefix));
      } else if (_open case final int open when open < terms.length) {
        terms[open] = _withMember(terms[open], typed);
      } else {
        terms.add(typed);
      }
    }
    return terms.join(' ');
  }

  static List<String> _split(String value) =>
      value.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();

  String _withMember(String group, String term) {
    final String part = _raw ? term : '~${tagWithoutPrefix(term)}';
    final List<String> parts = groupTerms(group);
    final int existing = parts.indexWhere(
      (e) => tagWithoutPrefix(e) == tagWithoutPrefix(part),
    );
    if (existing == -1) {
      parts.add(part);
    } else {
      parts[existing] = part;
    }
    return groupOf(parts, prefix: groupPrefix(group));
  }

  void _add(Iterable<String> terms) {
    for (final String term in terms) {
      if (groupOpeners.contains(term)) {
        _pending = term.substring(0, term.length - 1);
        _open = null;
      } else if (term == ')') {
        _pending = null;
        _open = null;
      } else if (_pending case final String prefix) {
        _terms.add(groupOf([term], prefix: prefix));
        _open = _terms.length - 1;
        _raw = true;
        _pending = null;
      } else if (_open case final int open when open < _terms.length) {
        _terms[open] = _withMember(_terms[open], term);
      } else {
        final String name = tagWithoutPrefix(term);
        final int existing = _terms.indexWhere(
          (e) => tagWithoutPrefix(e) == name,
        );
        if (existing == -1) {
          _terms.add(term);
        } else {
          _terms[existing] = term;
        }
      }
    }
  }

  void _write(String value) {
    _writing = true;
    text.value = TextEditingValue(
      text: '$_anchor$value',
      selection: TextSelection.collapsed(offset: value.length + 1),
    );
    _writing = false;
  }

  void _onText() {
    if (_writing) return;
    final String raw = text.text;
    String value = raw.replaceAll(_anchor, '');
    if (!raw.startsWith(_anchor) && value.isEmpty) {
      _write('');
      backspace();
      return;
    }
    if (value.contains(RegExp(r'\s'))) {
      final List<String> parts = value.split(RegExp(r'\s+'));
      value = parts.removeLast();
      _add(parts.where((e) => e.isNotEmpty));
      _selected = null;
    }
    if (value.isNotEmpty) _selected = null;
    if (raw != '$_anchor$value') _write(value);
    notifyListeners();
  }

  void retype(String value) {
    _selected = null;
    _member = null;
    _write(value);
    notifyListeners();
  }

  void commit([String? term]) {
    _add(_split(term ?? typed));
    _selected = null;
    _member = null;
    _write('');
    notifyListeners();
  }

  void backspace() {
    if (_pending != null) {
      _pending = null;
      notifyListeners();
      return;
    }
    if (_terms.isEmpty) return;
    if (_selected == null) {
      _selected = _terms.length - 1;
    } else {
      _terms.removeAt(_selected!);
      _selected = null;
    }
    notifyListeners();
  }

  void select(int? index) {
    _selected = index == _selected && _member == null ? null : index;
    _member = null;
    _pending = null;
    _open = switch (_selected) {
      final int selected when groupTerms(_terms[selected]).isNotEmpty =>
        selected,
      _ => null,
    };
    if (_open case final int open) _raw = !groupAny(_terms[open]);
    notifyListeners();
  }

  void selectMember(int index, int member) {
    final bool same = _selected == index && _member == member;
    _selected = same ? null : index;
    _member = same ? null : member;
    _open = null;
    _pending = null;
    notifyListeners();
  }

  void remove(int index) {
    _terms.removeAt(index);
    _selected = null;
    _member = null;
    if (_open == index) _open = null;
    notifyListeners();
  }

  void group(int index) {
    _terms[index] = anyOfGroup([tagWithoutPrefix(_terms[index])]);
    _selected = null;
    _member = null;
    _open = index;
    _raw = false;
    _pending = null;
    notifyListeners();
  }

  void close() {
    if (_open == null) return;
    _open = null;
    notifyListeners();
  }

  void leave(int index, int member, {bool? excluded}) {
    final List<String> parts = groupTerms(_terms[index]);
    final String part = _withoutAny(parts.removeAt(member));
    final String left = switch (excluded) {
      null => part,
      true => '-${tagWithoutPrefix(part)}',
      false => tagWithoutPrefix(part),
    };
    _replaceGroup(index, parts, [left]);
  }

  void removeMember(int index, int member) {
    final List<String> parts = groupTerms(_terms[index])..removeAt(member);
    _replaceGroup(index, parts, const []);
  }

  void _replaceGroup(int index, List<String> parts, List<String> after) {
    final String prefix = groupPrefix(_terms[index]);
    final List<String> kept = switch ((parts, prefix)) {
      ([], _) => const [],
      ([final String only], '') => [_withoutAny(only)],
      ([final String only], '-') => switch (_withoutAny(only)) {
        final String part when part.startsWith('-') => [part.substring(1)],
        final String part => ['-$part'],
      },
      ([final String only], '~') when termPrefix(_withoutAny(only)).isEmpty => [
        '~${_withoutAny(only)}',
      ],
      _ => [groupOf(parts, prefix: prefix)],
    };
    _terms.replaceRange(index, index + 1, [...kept, ...after]);
    _selected = null;
    _member = null;
    _open = null;
    notifyListeners();
  }

  void replaceWhere(bool Function(String term) test, List<String> terms) {
    final int at = _terms.indexWhere(test);
    _terms.removeWhere(test);
    _terms.insertAll(at == -1 ? _terms.length : at, terms);
    _selected = null;
    notifyListeners();
  }

  void replace(int index, String term) {
    _terms[index] = term;
    notifyListeners();
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }
}

const List<String> groupOpeners = ['(', '-(', '~('];

String _withoutAny(String part) =>
    part.startsWith('~') ? part.substring(1) : part;

bool groupAny(String term) => switch (groupTerms(term)) {
  [] => false,
  final parts => parts.every((e) => e.startsWith('~')),
};

List<String> groupMembers(String term) => groupAny(term)
    ? groupTerms(term).map(_withoutAny).toList()
    : groupTerms(term);

bool groupExcluded(String term) => term.startsWith('-(');

String groupPrefix(String term) => switch (term) {
  _ when term.startsWith('-(') => '-',
  _ when term.startsWith('~(') => '~',
  _ => '',
};

String groupLabel(String term) =>
    switch ((groupAny(term), groupExcluded(term))) {
      (true, false) => 'any of',
      (true, true) => 'none of',
      (false, false) => 'all of',
      (false, true) => 'not all of',
    };

String? groupMemberWords(String term) => switch (groupMembers(term)) {
  [] => null,
  final members =>
    '${groupLabel(term)} '
        '${members.map((e) => e.replaceAll('_', ' ')).join(', ')}',
};

String groupOf(List<String> parts, {String prefix = ''}) =>
    '$prefix( ${parts.join(' ')} )';

String anyOfGroup(List<String> names, {bool excluded = false}) => groupOf([
  for (final String name in names) '~$name',
], prefix: excluded ? '-' : '');

List<String> splitQueryTerms(Iterable<String> words) {
  final List<String> terms = [];
  List<String>? group;
  for (final String word in words.where((e) => e.isNotEmpty)) {
    if (group != null) {
      group.add(word);
      if (word == ')') {
        terms.add(group.join(' '));
        group = null;
      }
    } else if (groupOpeners.contains(word)) {
      group = [word];
    } else {
      terms.add(word);
    }
  }
  if (group != null) terms.addAll(group);
  return terms;
}

String tagWithoutPrefix(String term) =>
    term.startsWith('-') || term.startsWith('~') ? term.substring(1) : term;

int? poolIdOf(String term) {
  final meta = splitMeta(term);
  if (meta == null || meta.name != 'pool') return null;
  return int.tryParse(meta.value);
}

String termPrefix(String term) =>
    term.length > 1 && (term[0] == '-' || term[0] == '~') ? term[0] : '';
