import 'package:download_engine/download_engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/components/components.dart';
import '../../app/cubits/downloads_cubit.dart';
import '../../app/cubits/setting_cubit.dart';
import '../../app/motion/motion.dart';
import '../../app/theme/haul_theme.dart';
import '../../data/downloads_dao.dart';
import '../../data/setting_keys.dart';
import '../shell/shell_metrics.dart';
import 'completion_check.dart';
import 'row_action_runner.dart';
import 'row_actions.dart';
import 'row_text.dart';

/// One download in the list: an icon, the name over a line of details, a bar
/// while there is progress to show, and what can be done with it.
class DownloadRow extends StatefulWidget {
  const DownloadRow({
    required this.download,
    required this.icon,
    required this.selected,
    required this.onPressed,
    this.menuBuilder,
    this.onMenuOpen,
    super.key,
  });

  final StoredDownload download;

  /// From the download's category.
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  /// Items for the right-click menu. Null means no menu.
  final List<HaulMenuEntry> Function(BuildContext context)? menuBuilder;

  /// Runs just before the menu opens, to select this row.
  final VoidCallback? onMenuOpen;

  @override
  State<DownloadRow> createState() => _DownloadRowState();
}

class _DownloadRowState extends State<DownloadRow> {
  bool _hovered = false;

  /// Set when this row has just turned from running to complete, so the check
  /// mark draws itself. A row that was already complete when it appeared just
  /// shows the tick.
  bool _justCompleted = false;

  @override
  void didUpdateWidget(DownloadRow old) {
    super.didUpdateWidget(old);
    final was = old.download.snapshot.status;
    final now = widget.download.snapshot.status;
    if (was != DownloadStatus.completed && now == DownloadStatus.completed) {
      _justCompleted = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = HaulTheme.of(context);
    final c = theme.colors;
    Widget row = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: Semantics(
          selected: widget.selected,
          child: AnimatedContainer(
            duration: Motion.of(context, Motion.hover),
            curve: Motion.easeOut,
            height:
                context.select<SettingCubit<ListDensity>, ListDensity>(
                      (c) => c.state,
                    ) ==
                    ListDensity.compact
                ? ShellMetrics.compactRowHeight
                : ShellMetrics.rowHeight,
            margin: const EdgeInsets.symmetric(
              horizontal: HaulSpace.m,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: widget.selected
                  ? theme.selection
                  : (_hovered ? c.bgSurface : c.bgSurface.withAlpha(0)),
              borderRadius: BorderRadius.circular(HaulRadii.row),
            ),
            padding: const EdgeInsets.symmetric(horizontal: HaulSpace.sm),
            child: Row(
              children: [
                HaulIcon(widget.icon, size: 20, color: c.textSecondary),
                const SizedBox(width: HaulSpace.sm),
                Expanded(child: _Details(download: widget.download)),
                const SizedBox(width: HaulSpace.m),
                _Trailing(
                  download: widget.download,
                  hovered: _hovered,
                  justCompleted: _justCompleted,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.menuBuilder != null) {
      row = HaulContextMenuRegion(
        onOpen: widget.onMenuOpen,
        entriesBuilder: widget.menuBuilder!,
        child: row,
      );
    }
    return row;
  }
}

/// The name, the line under it, the speed and the bar. Only this part listens
/// to live progress, so a running download never redraws the list.
class _Details extends StatelessWidget {
  const _Details({required this.download});
  final StoredDownload download;

  @override
  Widget build(BuildContext context) {
    final theme = HaulTheme.of(context);
    final snap = download.snapshot;
    final stopped =
        snap.status == DownloadStatus.failed ||
        snap.status == DownloadStatus.needsRefresh;
    return BlocSelector<LiveCubit, Map<String, ProgressEvent>, ProgressEvent?>(
      selector: (live) => live[download.id],
      builder: (context, live) {
        final speed = rowSpeed(snap, live);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rowTitle(snap),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.text.bodyStrong,
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rowSubtitle(snap, live),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.text.numericSecondary.copyWith(
                      color: stopped ? theme.colors.danger : null,
                    ),
                  ),
                ),
                if (speed != null) Text(speed, style: theme.text.numeric),
              ],
            ),
            if (showsBar(snap)) ...[
              const SizedBox(height: 6),
              HaulProgressBar(
                value: snap.status == DownloadStatus.probing
                    ? null
                    : rowProgress(snap, live),
                active: snap.status == DownloadStatus.downloading,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The buttons, always in view while a download is unfinished. A finished one
/// shows a tick, and the way to its file on hover.
class _Trailing extends StatelessWidget {
  const _Trailing({
    required this.download,
    required this.hovered,
    required this.justCompleted,
  });

  final StoredDownload download;
  final bool hovered;
  final bool justCompleted;

  @override
  Widget build(BuildContext context) {
    final c = HaulTheme.of(context).colors;
    final status = download.snapshot.status;

    void run(RowAction a) => runRowAction(context, a, [download]);
    Widget icon(RowAction a) => HaulIconButton(
      icon: rowActionIcon(a),
      tooltip: rowActionLabel(a).replaceAll('…', ''),
      onPressed: () => run(a),
    );
    Widget labelled(RowAction a, String label) => HaulButton(
      icon: rowActionIcon(a),
      label: label,
      onPressed: () => run(a),
    );

    if (status == DownloadStatus.completed) {
      if (hovered) return icon(RowAction.showInFinder);
      return SizedBox.square(
        dimension: haulControlHeight,
        child: Center(
          child: CompletionCheck(
            color: justCompleted ? c.success : c.textSecondary,
            animate: justCompleted,
            size: 14,
          ),
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        switch (status) {
          DownloadStatus.failed => labelled(RowAction.retry, 'Retry'),
          DownloadStatus.needsRefresh => labelled(
            RowAction.refreshLink,
            'New link',
          ),
          DownloadStatus.paused => icon(RowAction.resume),
          _ => icon(RowAction.pause),
        },
        const SizedBox(width: HaulSpace.half),
        icon(RowAction.cancel),
      ],
    );
  }
}
