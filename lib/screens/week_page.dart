import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/class_block.dart';
import '../models/sample_data.dart';
import '../models/schedule.dart';
import '../store/schedule_store.dart';
import '../util/format.dart';
import '../widgets/class_card.dart';

class WeekPage extends StatefulWidget {
  const WeekPage({
    super.key,
    required this.store,
    required this.clock,
    required this.onAddClass,
    required this.onEditClass,
  });

  final ScheduleStore store;
  final DateTime Function() clock;
  final VoidCallback onAddClass;
  final ValueChanged<ClassBlock> onEditClass;

  @override
  State<WeekPage> createState() => _WeekPageState();
}

class _WeekPageState extends State<WeekPage> {
  Timer? _nextMinute;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _waitForNextMinute();
  }

  @override
  void dispose() {
    _nextMinute?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Class times are whole minutes, so today and the current class only change
  /// when a minute does.
  void _waitForNextMinute() {
    _nextMinute?.cancel();
    final now = widget.clock();
    _nextMinute = Timer(
      Duration(seconds: 60 - now.second) -
          Duration(milliseconds: now.millisecond),
      _refresh,
    );
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
    _waitForNextMinute();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final now = widget.clock();
        final classes = widget.store.classes;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 148),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(onOptions: () => _showOptions(context)),
              const SizedBox(height: 20),
              Text(
                'Week overview',
                style: Theme.of(context).textTheme.headlineLargeEmphasized,
              ),
              const SizedBox(height: 4),
              Text(
                formatWeekRange(startOfWeek(now)),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              if (classes.isEmpty)
                _EmptyWeek(
                  onAdd: widget.onAddClass,
                  onLoadSample: () => loadSampleWeek(context, widget.store),
                )
              else ...[
                _WeekSummary(classes: classes, today: now.weekday),
                const SizedBox(height: 24),
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  _DaySection(
                    day: day,
                    now: now,
                    weekStart: startOfWeek(now),
                    blocks: classesOnDay(classes, day),
                    onEdit: widget.onEditClass,
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _showOptions(BuildContext context) async {
    final hasClasses = widget.store.classes.isNotEmpty;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Week options',
                    style: textTheme.titleLargeEmphasized,
                  ),
                ),
                const SizedBox(height: 12),
                _OptionTile(
                  icon: Icons.auto_awesome_rounded,
                  iconBackground: scheme.tertiaryContainer,
                  iconColor: scheme.onTertiaryContainer,
                  title: 'Load sample week',
                  subtitle: 'Fill the week with 26 example classes.',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    loadSampleWeek(context, widget.store);
                  },
                ),
                const SizedBox(height: 8),
                _OptionTile(
                  icon: Icons.delete_sweep_rounded,
                  iconBackground: scheme.errorContainer,
                  iconColor: scheme.onErrorContainer,
                  title: 'Clear all classes',
                  subtitle: hasClasses
                      ? 'Remove every class from your schedule.'
                      : 'Your schedule is already empty.',
                  enabled: hasClasses,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _clearAll(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _clearAll(BuildContext context) async {
    final count = widget.store.classes.length;
    if (count == 0) return;
    final confirmed = await _confirm(
      context,
      title: 'Clear all classes?',
      message:
          'This removes all $count ${count == 1 ? 'class' : 'classes'} from your week. '
          'You can load the sample week again later.',
      confirmLabel: 'Clear all',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await _saveAndTell(
      context,
      widget.store.clearAll,
      done: 'Week cleared',
      failed: 'Could not clear the week. Try again.',
    );
  }
}

bool _loadingSample = false;

/// Replaces the timetable with the sample week and says how it went. Asks first
/// if that removes classes, and again if the week changed before its turn.
Future<void> loadSampleWeek(BuildContext context, ScheduleStore store) async {
  if (_loadingSample) return;
  _loadingSample = true;
  try {
    while (true) {
      if (!context.mounted) return;
      final seen = store.classes;
      final count = seen.length;
      if (count > 0) {
        final confirmed = await _confirm(
          context,
          title: 'Load sample week?',
          message:
              'This replaces your $count ${count == 1 ? 'class' : 'classes'} '
              'with 26 example classes.',
          confirmLabel: 'Load sample',
        );
        if (!confirmed || !context.mounted) return;
      }
      try {
        await _saveAndTell(
          context,
          () => store.replaceAll(sampleWeek, seen: seen),
          done: 'Sample week loaded',
          failed: 'Could not load the sample week. Try again.',
        );
        return;
      } on TimetableChangedException {
        continue;
      }
    }
  } finally {
    _loadingSample = false;
  }
}

Future<void> _saveAndTell(
  BuildContext context,
  Future<void> Function() save, {
  required String done,
  required String failed,
}) async {
  // The page may be gone by the time the save ends, but not these.
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  try {
    await save();
  } on ScheduleSaveException {
    if (!navigator.mounted) return;
    // Not a snackbar: that would replace an Undo that still works.
    await showDialog<void>(
      context: navigator.context,
      builder: (dialogContext) => AlertDialog(
        content: Text(failed),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return;
  }
  if (!messenger.mounted) return;
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(done)));
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(
        destructive ? Icons.delete_sweep_rounded : Icons.auto_awesome_rounded,
        color: destructive ? scheme.error : scheme.primary,
      ),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

class _Header extends StatelessWidget {
  const _Header({required this.onOptions});

  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: ShapeDecoration(
            color: scheme.primary,
            shape: MaterialShapeBorder(shape: MaterialShapes.cookie9Sided),
          ),
          child: Icon(
            Icons.calendar_view_week_rounded,
            color: scheme.onPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Classchedule',
          style: textTheme.titleMediumEmphasized?.copyWith(
            color: scheme.onSurface,
          ),
        ),
        const Spacer(),
        IconButton.filledTonal(
          tooltip: 'Week options',
          onPressed: onOptions,
          icon: const Icon(Icons.more_horiz_rounded),
        ),
      ],
    );
  }
}

class _WeekSummary extends StatelessWidget {
  const _WeekSummary({required this.classes, required this.today});

  final List<ClassBlock> classes;
  final int today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final totalMinutes = classes.fold<int>(
      0,
      (sum, block) => sum + block.durationMinutes,
    );
    final activeDays = classes.map((block) => block.day).toSet().length;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            decoration: ShapeDecoration(
              color: scheme.primaryContainer,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(32),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'THIS WEEK',
                      style: textTheme.labelSmallEmphasized?.copyWith(
                        color: scheme.onPrimaryContainer,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: ShapeDecoration(
                        color: scheme.primary,
                        shape: RoundedSuperellipseBorder(
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                      child: Text(
                        '${classes.length} ${classes.length == 1 ? 'class' : 'classes'}',
                        style: textTheme.labelSmallEmphasized?.copyWith(
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _SummaryStat(
                      value: formatDuration(totalMinutes),
                      label: 'Scheduled time',
                    ),
                    const SizedBox(width: 28),
                    _SummaryStat(
                      value: '$activeDays ${activeDays == 1 ? 'day' : 'days'}',
                      label: 'School days',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            right: -26,
            bottom: -30,
            child: DecorativeBlob(
              color: scheme.primary.withValues(alpha: 0.14),
              shape: MaterialShapes.cookie9Sided,
              size: 118,
              rotation: 0.3,
            ),
          ),
          Positioned(
            right: 46,
            top: -22,
            child: DecorativeBlob(
              color: scheme.tertiary.withValues(alpha: 0.16),
              shape: MaterialShapes.flower,
              size: 58,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: textTheme.headlineSmallEmphasized?.copyWith(
            color: scheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: scheme.onPrimaryContainer.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.now,
    required this.weekStart,
    required this.blocks,
    required this.onEdit,
  });

  final int day;
  final DateTime now;
  final DateTime weekStart;
  final List<ClassBlock> blocks;
  final ValueChanged<ClassBlock> onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final date = dateForDayInWeek(weekStart, day);
    final isToday = now.weekday == day;
    final minute = minuteOfDay(now);
    final current = isToday ? activeClassAt(blocks, now) : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                weekdayNames[day - 1],
                style: textTheme.titleLargeEmphasized?.copyWith(
                  color: isToday ? scheme.primary : scheme.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${monthShortNames[date.month - 1]} ${date.day}',
                style: textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (isToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: ShapeDecoration(
                    color: scheme.primary,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  child: Text(
                    'Today',
                    style: textTheme.labelSmallEmphasized?.copyWith(
                      color: scheme.onPrimary,
                    ),
                  ),
                )
              else if (blocks.isNotEmpty)
                Text(
                  '${blocks.length} ${blocks.length == 1 ? 'class' : 'classes'}',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (blocks.isEmpty)
            _RestDayRow(isWeekend: day >= DateTime.saturday)
          else
            for (var i = 0; i < blocks.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              ClassCard(
                block: blocks[i],
                badge: !isToday
                    ? null
                    : current?.id == blocks[i].id
                    ? 'Now'
                    : (minute >= blocks[i].endMinute ? 'Done' : null),
                onTap: () => onEdit(blocks[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _RestDayRow extends StatelessWidget {
  const _RestDayRow({required this.isWeekend});

  final bool isWeekend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLow,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isWeekend ? Icons.weekend_rounded : Icons.local_cafe_rounded,
            size: 20,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Text(
            isWeekend ? 'Weekend · Rest day' : 'No classes · Rest day',
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyWeek extends StatelessWidget {
  const _EmptyWeek({required this.onAdd, required this.onLoadSample});

  final VoidCallback onAdd;
  final VoidCallback onLoadSample;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLow,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(32),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: ShapeDecoration(
              color: scheme.primaryContainer,
              shape: MaterialShapeBorder(shape: MaterialShapes.cookie9Sided),
            ),
            child: Icon(
              Icons.calendar_view_week_rounded,
              size: 40,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Your week is wide open',
            textAlign: TextAlign.center,
            style: textTheme.headlineSmallEmphasized,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your classes once and the week view and live tracker '
            'will fill themselves in.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add first class'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onLoadSample,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Load sample week'),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: scheme.surfaceContainerHigh,
        clipBehavior: Clip.antiAlias,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(26),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: ShapeDecoration(
                    color: iconBackground,
                    shape: MaterialShapeBorder(
                      shape: MaterialShapes.clover4Leaf,
                    ),
                  ),
                  child: Icon(icon, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: textTheme.titleMediumEmphasized),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
