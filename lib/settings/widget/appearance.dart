import 'package:e1547/app/app.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const List<AppTheme> appThemeOrder = [
  AppTheme.dark,
  AppTheme.blue,
  AppTheme.amoled,
  AppTheme.light,
];

const double appearancePreviewHeight = 300;
const double appearanceBandHeight = 170;
const double appearanceBarHeight = 56;

String lookWords({
  required AppTheme theme,
  required int columns,
  required TileInfo info,
}) => [
  appThemeName(theme),
  '${numberWord(columns).toLowerCase()} to a row',
  ?switch (info) {
    TileInfo.off => null,
    TileInfo.favorites => 'favorites shown',
    TileInfo.all => 'post info shown',
  },
].join(' · ');

class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Settings settings = context.watch<Settings>();
    final double width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([
          settings.theme,
          settings.tileSize,
          settings.quilt,
          settings.tileInfo,
          settings.handedness,
        ]),
        builder: (context, child) {
          final int columns = tileColumns(width, settings.tileSize.value);
          final int most = maxTileColumns(width);
          return CustomScrollView(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _AppearanceHeader(
                  subtitle: lookWords(
                    theme: settings.theme.value,
                    columns: columns,
                    info: settings.tileInfo.value,
                  ),
                  preview: AppearancePreview(
                    columns: columns,
                    square: settings.quilt.value == GridQuilt.square,
                    info: settings.tileInfo.value,
                  ),
                  back: ModalRoute.of(context)?.impliesAppBarDismissal ?? false,
                ),
              ),
              SliverBottomInsetPadding(
                sliver: SliverList.list(
                  children: [
                    ChoiceRow<AppTheme>(
                      title: 'Theme',
                      values: appThemeOrder,
                      label: appThemeName,
                      selected: settings.theme.value,
                      onPick: (value) => settings.theme.value = value,
                    ),
                    CountRow(
                      title: 'Tiles to a row',
                      subtitle: tileColumnWords(columns, most: most),
                      value: columns,
                      min: minTileColumns,
                      max: most,
                      onChanged: (value) =>
                          settings.tileSize.value = tileSizeFor(width, value),
                    ),
                    HandRow(
                      selected: settings.handedness.value,
                      onPick: (value) => settings.handedness.value = value,
                    ),
                    ChoiceRow<GridQuilt>(
                      title: 'Tiles',
                      values: const [GridQuilt.vertical, GridQuilt.square],
                      label: (value) => switch (value) {
                        GridQuilt.vertical => 'Natural',
                        GridQuilt.square => 'Square',
                      },
                      selected: settings.quilt.value,
                      onPick: (value) => settings.quilt.value = value,
                    ),
                    ChoiceRow<TileInfo>(
                      title: 'Post info on tiles',
                      values: TileInfo.values,
                      label: (value) => switch (value) {
                        TileInfo.off => 'Off',
                        TileInfo.favorites => 'Favorites',
                        TileInfo.all => 'All',
                      },
                      selected: settings.tileInfo.value,
                      onPick: (value) => settings.tileInfo.value = value,
                    ),
                  ],
                ),
              ),
              const SliverCollapseRoom(
                range: appearancePreviewHeight - appearanceBandHeight,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AppearanceHeader extends SliverPersistentHeaderDelegate {
  const _AppearanceHeader({
    required this.subtitle,
    required this.preview,
    required this.back,
  });

  final String subtitle;
  final Widget preview;
  final bool back;

  @override
  double get maxExtent => appearancePreviewHeight + appearanceBarHeight;

  @override
  double get minExtent => appearanceBandHeight + appearanceBarHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRect(
            child: ColoredBox(
              color: Color.lerp(
                theme.scaffoldBackgroundColor,
                Colors.black,
                0.25,
              )!,
              child: preview,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(
              bottom: BorderSide(color: AppStyle.of(context).line),
            ),
          ),
          child: SizedBox(
            height: appearanceBarHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                spacing: 4,
                children: [
                  if (back) const BackButton() else const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Appearance',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          subtitle,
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
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(covariant _AppearanceHeader oldDelegate) => true;
}

class HandRow extends StatelessWidget {
  const HandRow({super.key, required this.selected, required this.onPick});

  final Handedness selected;
  final ValueChanged<Handedness> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppStyle.of(context).line)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(
          left: 16,
          top: 10,
          right: 16,
          bottom: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const Text('Hand', style: TextStyle(fontSize: 16)),
            Row(
              spacing: 12,
              children: [
                for (final Handedness hand in Handedness.values)
                  Expanded(
                    child: Semantics(
                      selected: hand == selected,
                      button: true,
                      child: InkWell(
                        onTap: () => onPick(hand),
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          spacing: 8,
                          children: [
                            Container(
                              height: 112,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppStyle.of(context).well,
                                borderRadius: BorderRadius.circular(12),
                                border: hand == selected
                                    ? Border.all(color: accent, width: 2)
                                    : Border.all(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.12),
                                      ),
                              ),
                              child: Transform.flip(
                                flipX: hand == Handedness.left,
                                child: Icon(
                                  Icons.pan_tool,
                                  size: 48,
                                  color: hand == selected
                                      ? accent
                                      : theme.colorScheme.onSurface.withValues(
                                          alpha: highTextOpacity,
                                        ),
                                ),
                              ),
                            ),
                            Text(
                              switch (hand) {
                                Handedness.left => 'Left hand',
                                Handedness.right => 'Right hand',
                              },
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: hand == selected
                                    ? FontWeight.w500
                                    : null,
                                color: hand == selected
                                    ? accent
                                    : dimTextColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AppearancePreview extends StatelessWidget {
  const AppearancePreview({
    super.key,
    required this.columns,
    required this.square,
    this.info = TileInfo.off,
  });

  final int columns;
  final bool square;
  final TileInfo info;

  static const List<Color> colors = [
    Color(0xFF2F3D4F),
    Color(0xFF4C3B4D),
    Color(0xFF2E4A46),
    Color(0xFF51443A),
    Color(0xFF3B4252),
    Color(0xFF463A52),
    Color(0xFF38465A),
    Color(0xFF4A3F35),
  ];

  static const List<double> ratios = [0.88, 1.07, 1.26];

  static bool favorited(int row, int column) => (row + column * 2) % 3 == 0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(4),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final double width =
            (constraints.maxWidth - 4 * (columns - 1)) / columns;
        return OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              for (int column = 0; column < columns; column++)
                Expanded(
                  child: Column(
                    spacing: 4,
                    children: [
                      for (int row = 0; row < 8; row++)
                        _PreviewTile(
                          height: square
                              ? width
                              : width * ratios[(row + column) % ratios.length],
                          color:
                              colors[(row * columns + column) % colors.length],
                          info: info,
                          favorited: favorited(row, column),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.height,
    required this.color,
    required this.info,
    required this.favorited,
  });

  final double height;
  final Color color;
  final TileInfo info;
  final bool favorited;

  @override
  Widget build(BuildContext context) {
    final Color ink = dimTextColor(context);
    Widget mark(double width, Color color) => Container(
      width: width,
      height: 4,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppStyle.of(context).markRadius),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      child: ColoredBox(
        color: Theme.of(context).cardColor,
        child: Column(
          children: [
            Container(
              height: height,
              color: color,
              alignment: Alignment.bottomRight,
              padding: const EdgeInsets.all(6),
              child: info == TileInfo.favorites && favorited
                  ? const FavoritePlate()
                  : null,
            ),
            if (info == TileInfo.all)
              SizedBox(
                height: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    mark(14, ink),
                    mark(14, Colors.pinkAccent),
                    mark(10, ink),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
