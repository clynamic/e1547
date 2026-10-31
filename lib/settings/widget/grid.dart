enum GridSize {
  small(100),
  medium(130),
  large(200);

  const GridSize(this.tileSize);

  final int tileSize;

  static GridSize nearest(int tileSize) => values.reduce(
    (a, b) =>
        (a.tileSize - tileSize).abs() <= (b.tileSize - tileSize).abs() ? a : b,
  );
}
