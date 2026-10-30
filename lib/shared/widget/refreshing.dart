import 'package:e1547/shared/shared.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sub/flutter_sub.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.child,
    required Future<void> Function() this.onRefresh,
  }) : onNotedRefresh = null;

  const PullToRefresh.noted({
    super.key,
    required this.child,
    required Future<Widget?> Function() onRefresh,
  }) : onNotedRefresh = onRefresh,
       onRefresh = null;

  final Widget child;
  final Future<void> Function()? onRefresh;
  final Future<Widget?> Function()? onNotedRefresh;

  @override
  Widget build(BuildContext context) {
    return SubValue<ValueNotifier<Widget?>>(
      create: () => ValueNotifier(null),
      dispose: (value) => value.dispose(),
      builder: (context, note) => SubValue(
        create: () => RefreshController(),
        builder: (context, refreshController) => RefreshShortcuts(
          onRefresh: () async => refreshController.requestRefresh(
            duration: const Duration(milliseconds: 100),
          ),
          child: SmartRefresher(
            controller: refreshController,
            onRefresh: () async {
              try {
                await onRefresh?.call();
                note.value = await onNotedRefresh?.call();
                if (note.value != null) {
                  await WidgetsBinding.instance.endOfFrame;
                }
                refreshController.refreshCompleted();
              } on Object {
                note.value = null;
                refreshController.refreshFailed();
              }
            },
            header: HexagonRefreshHeader(note: note),
            child: child,
          ),
        ),
      ),
    );
  }
}

const double _refreshExtent = 64;

class HexagonRefreshHeader extends StatefulWidget {
  const HexagonRefreshHeader({super.key, this.note});

  final ValueListenable<Widget?>? note;

  @override
  State<HexagonRefreshHeader> createState() => _HexagonRefreshHeaderState();
}

class _HexagonRefreshHeaderState extends State<HexagonRefreshHeader> {
  final ValueNotifier<double> pull = ValueNotifier(0);

  @override
  void dispose() {
    pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Widget?>(
    valueListenable: widget.note ?? const AlwaysStoppedAnimation(null),
    builder: (context, note, child) => CustomHeader(
      height: _refreshExtent,
      completeDuration: Duration(milliseconds: note == null ? 600 : 1400),
      onOffsetChange: (offset) => pull.value = offset,
      builder: (context, status) => SizedBox(
        height: _refreshExtent,
        child: Center(
          child: switch (status) {
            RefreshStatus.completed when note != null => note,
            _ => ValueListenableBuilder<double>(
              valueListenable: pull,
              builder: (context, offset, child) => HexagonalLoadingIndicator(
                state: switch (status) {
                  RefreshStatus.refreshing => HexagonState.loading,
                  RefreshStatus.canRefresh ||
                  RefreshStatus.completed ||
                  RefreshStatus.failed => HexagonState.armed,
                  _ => HexagonState.tracing,
                },
                progress: (offset / _refreshExtent).clamp(0, 1),
              ),
            ),
          },
        ),
      ),
    ),
  );
}

class RefreshNote extends StatelessWidget {
  const RefreshNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 14, color: dimTextColor(context)));
}

class RefreshDisplay {
  Future<void> Function()? handler;
}

class RefreshShortcuts extends StatefulWidget {
  const RefreshShortcuts({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  static RefreshDisplay? displayOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_RefreshDisplayScope>()?.display;

  @override
  State<RefreshShortcuts> createState() => _RefreshShortcutsState();
}

class _RefreshShortcutsState extends State<RefreshShortcuts> {
  final RefreshDisplay display = RefreshDisplay();

  Future<void> refresh() => display.handler?.call() ?? widget.onRefresh();

  bool onKey(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f5) {
      refresh();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final NavBarReselectController? reselect = NavBarReselect.maybeOf(context);
    final bool shown =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    return SubEffect(
      effect: () {
        if (reselect == null) return null;
        reselect.handler = refresh;
        return () {
          if (reselect.handler == refresh) reselect.handler = null;
        };
      },
      keys: [reselect],
      child: SubEffect(
        effect: () {
          if (!shown) return null;
          HardwareKeyboard.instance.addHandler(onKey);
          return () => HardwareKeyboard.instance.removeHandler(onKey);
        },
        keys: [shown],
        child: _RefreshDisplayScope(display: display, child: widget.child),
      ),
    );
  }
}

class _RefreshDisplayScope extends InheritedWidget {
  const _RefreshDisplayScope({required this.display, required super.child});

  final RefreshDisplay display;

  @override
  bool updateShouldNotify(_RefreshDisplayScope oldWidget) =>
      oldWidget.display != display;
}
