import 'dart:math';

const int minTileColumns = 2;

int tileColumns(double width, int tileSize) =>
    max(1, (width / tileSize).round());

int maxTileColumns(double width) => max(minTileColumns, (width / 100).round());

int tileSizeFor(double width, int columns) => (width / columns).round();

const List<String> _numberWords = [
  'Zero',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
  'Eleven',
  'Twelve',
];

String numberWord(int number) =>
    number < _numberWords.length ? _numberWords[number] : '$number';

String tileColumnWords(int columns, {required int most}) {
  final String count = numberWord(columns);
  if (columns <= minTileColumns) return '$count, as large as they go';
  if (columns >= most) return '$count, as small as they go';
  return count;
}
