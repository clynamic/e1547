import 'package:e1547/shared/shared.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('count words name one thing in the singular and others plural', () {
    expect(countWords(1, 'post'), '1 post');
    expect(countWords(0, 'post'), '0 posts');
    expect(countWords(3, 'blacklist line'), '3 blacklist lines');
  });
}
