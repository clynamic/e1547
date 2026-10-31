import 'package:e1547/app/app.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const List<AppTheme> appThemeOrder = [
  AppTheme.dark,
  AppTheme.blue,
  AppTheme.amoled,
  AppTheme.light,
];

int previewColumns(GridSize size) => switch (size) {
  GridSize.small => 4,
  GridSize.medium => 3,
  GridSize.large => 2,
};

class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Settings settings = context.watch<Settings>();
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([
          settings.theme,
          settings.tileSize,
          settings.quilt,
          settings.showPostInfo,
          settings.handedness,
        ]),
        builder: (context, child) {
          final GridSize size = GridSize.nearest(settings.tileSize.value);
          return LargeTitleScrollView(
            title: 'Appearance',
            subtitle: Text(
              appearanceWords(
                theme: settings.theme.value,
                tileSize: settings.tileSize.value,
                hand: settings.handedness.value,
              ),
            ),
            background: AppearancePreview(
              columns: previewColumns(size),
              square: settings.quilt.value == GridQuilt.square,
            ),
            slivers: [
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
                    ChoiceRow<GridSize>(
                      title: 'Grid',
                      values: GridSize.values,
                      label: (value) => switch (value) {
                        GridSize.small => 'Small',
                        GridSize.medium => 'Medium',
                        GridSize.large => 'Large',
                      },
                      selected: size,
                      onPick: (value) =>
                          settings.tileSize.value = value.tileSize,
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
                    ChoiceRow<bool>(
                      title: 'Post info on tiles',
                      values: const [false, true],
                      label: (value) => value ? 'All' : 'Off',
                      selected: settings.showPostInfo.value,
                      onPick: (value) => settings.showPostInfo.value = value,
                    ),
                    ChoiceRow<Handedness>(
                      title: 'Hand',
                      values: Handedness.values,
                      label: (value) => switch (value) {
                        Handedness.left => 'Left',
                        Handedness.right => 'Right',
                      },
                      selected: settings.handedness.value,
                      onPick: (value) => settings.handedness.value = value,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AppearancePreview extends StatelessWidget {
  const AppearancePreview({
    super.key,
    required this.columns,
    required this.square,
  });

  final int columns;
  final bool square;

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
                        Container(
                          height: square
                              ? width
                              : width * ratios[(row + column) % ratios.length],
                          decoration: BoxDecoration(
                            color:
                                colors[(row * columns + column) %
                                    colors.length],
                            borderRadius: BorderRadius.circular(
                              AppStyle.of(context).smallRadius,
                            ),
                          ),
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
