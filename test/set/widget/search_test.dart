import 'package:e1547/set/set.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/pools.dart';

void main() {
  test('the maintained filter keeps the sets named like the typed words, '
      'apart from your own', () {
    final MaintainedPostSetFilter filter = MaintainedPostSetFilter(
      userId: 3044,
      name: 'den_arch',
    );

    expect(filter.filter(sampleSet().copyWith(name: 'Den Archive')), isTrue);
    expect(filter.filter(sampleSet().copyWith(name: 'den_archive')), isTrue);
    expect(filter.filter(sampleSet().copyWith(name: 'ref_sheets')), isFalse);
    expect(
      filter.filter(sampleSet(creator: 3044).copyWith(name: 'den_archive')),
      isFalse,
    );
  });
}
