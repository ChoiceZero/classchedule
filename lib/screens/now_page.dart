import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/class_block.dart';
import '../models/schedule.dart';
import '../store/schedule_store.dart';
import '../theme/subject_style.dart';
import '../util/format.dart';
import '../widgets/app_header.dart';
import '../widgets/class_card.dart';
import '../widgets/wavy_progress.dart';
import 'week_page.dart';

class NowPage extends StatefulWidget {
  const NowPage({
    super.key,
    required this.store,
    required this.clock,
    required this.onOpenSettings,
    required this.onAddClass,
    required this.onEditClass,
  });

  final ScheduleStore store;
  final DateTime Function() clock;
  final VoidCallback onOpenSettings;
  final VoidCallback onAddClass;
  final ValueChanged<ClassBlock> onEditClass;

  @override
  State<NowPage> createState() => _NowPageState();
}

class _NowPageState extends State<NowPage> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final use24 = uses24HourClock(context);
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final now = widget.clock();
        final classes = widget.store.classes;
        final status = ScheduleStatus.at(classes, now);
        final todayBlocks = classesOnDay(classes, now.weekday);
        final clockLabel = formatClockValue(
          context.l10n,
          now,
          use24Hour: use24,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 148),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(onOpenSettings: widget.onOpenSettings),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.rightNow,
                          style: textTheme.headlineLargeEmphasized,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatLongDate(context.l10n, now),
                          style: textTheme.titleMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
                    decoration: ShapeDecoration(
                      color: scheme.surfaceContainerHigh,
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sensors_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          clockLabel,
                          style: textTheme.labelLargeEmphasized?.copyWith(
                            color: scheme.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (!status.hasClasses)
                _EmptyHero(
                  onAdd: widget.onAddClass,
                  onLoadSample: () => loadSampleWeek(context, widget.store),
                )
              else ...[
                if (status.inClass)
                  _ActiveClassHero(status: status)
                else
                  _RestHero(status: status),
                const SizedBox(height: 26),
                Text(
                  context.l10n.upNext,
                  style: textTheme.titleLargeEmphasized,
                ),
                const SizedBox(height: 12),
                if (status.next != null && status.nextStart != null)
                  _UpNextCard(
                    block: status.next!,
                    start: status.nextStart!,
                    now: now,
                    onTap: () => widget.onEditClass(status.next!),
                  )
                else
                  _SoftNote(
                    icon: Icons.check_circle_rounded,
                    text: context.l10n.nothingNext,
                  ),
                const SizedBox(height: 26),
                Text(context.l10n.today, style: textTheme.titleLargeEmphasized),
                const SizedBox(height: 12),
                if (todayBlocks.isEmpty)
                  _SoftNote(
                    icon: Icons.local_cafe_rounded,
                    text: context.l10n.noClassesToday,
                  )
                else
                  _TodayList(
                    blocks: todayBlocks,
                    now: now,
                    currentId: status.current?.id,
                    nextId:
                        status.next != null &&
                            status.nextStart != null &&
                            _sameDay(status.nextStart!, now)
                        ? status.next!.id
                        : null,
                    onEdit: widget.onEditClass,
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _ActiveClassHero extends StatelessWidget {
  const _ActiveClassHero({required this.status});

  final ScheduleStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final block = status.current!;
    final style = styleFor(context, block.name);
    final remaining = status.remainingInClass!;
    final end = status.currentEnd!;
    final use24 = uses24HourClock(context);
    final endLabel = formatTimeValue(
      context.l10n,
      end.hour * 60 + end.minute,
      use24Hour: use24,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(36),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            decoration: ShapeDecoration(
              color: scheme.primary,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(36),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.bolt_rounded, size: 18, color: scheme.onPrimary),
                    const SizedBox(width: 6),
                    Text(
                      context.l10n.inClass,
                      style: textTheme.labelSmallEmphasized?.copyWith(
                        color: scheme.onPrimary,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: ShapeDecoration(
                        color: style.soft,
                        shape: MaterialShapeBorder(shape: style.shape),
                      ),
                      child: Icon(style.icon, color: style.strong, size: 24),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  block.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineMediumEmphasized?.copyWith(
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatTimeRange(context, block)}  ·  '
                  '${formatDuration(block.durationMinutes)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        formatRemaining(context.l10n, remaining),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.displaySmallEmphasized?.copyWith(
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        context.l10n.timeLeft,
                        style: textTheme.titleMediumEmphasized?.copyWith(
                          color: scheme.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.endsAt(endLabel),
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 14),
                WavyProgress(
                  progress: status.progress,
                  color: scheme.onPrimary,
                  trackColor: scheme.onPrimary.withValues(alpha: 0.28),
                  semanticLabel: context.l10n.classProgress,
                ),
              ],
            ),
          ),
          Positioned(
            right: -34,
            top: 44,
            child: DecorativeBlob(
              color: scheme.onPrimary.withValues(alpha: 0.08),
              shape: MaterialShapes.cookie9Sided,
              size: 132,
              rotation: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _RestHero extends StatelessWidget {
  const _RestHero({required this.status});

  final ScheduleStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final next = status.next;
    final nextStart = status.nextStart;
    final remainingRest = status.remainingRest;
    final use24 = uses24HourClock(context);
    final fg = scheme.onSecondaryContainer;
    final l10n = context.l10n;

    final String helper;
    final String? nextLabel;
    if (next != null && nextStart != null) {
      helper = l10n.breakBefore(next.name);
      final startLabel =
          '${formatDayLabel(l10n, status.now, nextStart)}, '
          '${formatTimeValue(l10n, nextStart.hour * 60 + nextStart.minute, use24Hour: use24)}';
      nextLabel = l10n.nextClass(next.name, startLabel);
    } else {
      helper = l10n.noneScheduledToday;
      nextLabel = null;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(36),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            decoration: ShapeDecoration(
              color: scheme.secondaryContainer,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(36),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.local_cafe_rounded, size: 18, color: fg),
                    const SizedBox(width: 6),
                    Text(
                      l10n.freeTime,
                      style: textTheme.labelSmallEmphasized?.copyWith(
                        color: fg,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: ShapeDecoration(
                        color: scheme.secondary,
                        shape: MaterialShapeBorder(
                          shape: MaterialShapes.flower,
                        ),
                      ),
                      child: Icon(
                        Icons.spa_rounded,
                        color: scheme.onSecondary,
                        size: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.rest,
                  style: textTheme.headlineMediumEmphasized?.copyWith(
                    color: fg,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  helper,
                  style: textTheme.bodyMedium?.copyWith(
                    color: fg.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 22),
                if (remainingRest != null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          formatRemaining(l10n, remainingRest),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.displaySmallEmphasized?.copyWith(
                            color: fg,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          l10n.toGo,
                          style: textTheme.titleMediumEmphasized?.copyWith(
                            color: fg.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (nextLabel != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      nextLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: fg.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  WavyProgress(
                    progress: status.progress,
                    color: fg,
                    trackColor: fg.withValues(alpha: 0.22),
                    semanticLabel: l10n.breakProgress,
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            right: -30,
            bottom: -28,
            child: DecorativeBlob(
              color: fg.withValues(alpha: 0.08),
              shape: MaterialShapes.clover4Leaf,
              size: 120,
              rotation: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHero extends StatelessWidget {
  const _EmptyHero({required this.onAdd, required this.onLoadSample});

  final VoidCallback onAdd;
  final VoidCallback onLoadSample;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHigh,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(36),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: ShapeDecoration(
                  color: scheme.primaryContainer,
                  shape: MaterialShapeBorder(
                    shape: MaterialShapes.cookie9Sided,
                  ),
                ),
                child: Icon(
                  Icons.calendar_view_week_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.noClassesYet,
                      style: textTheme.labelSmallEmphasized?.copyWith(
                        color: scheme.onSurfaceVariant,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.rest,
                      style: textTheme.headlineMediumEmphasized,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.emptyNowText,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.l10n.addFirstClass),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: onLoadSample,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: Text(context.l10n.loadSample),
          ),
        ],
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard({
    required this.block,
    required this.start,
    required this.now,
    required this.onTap,
  });

  final ClassBlock block;
  final DateTime start;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final style = styleFor(context, block.name);
    final wait = start.difference(now);
    return Material(
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(28)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: ShapeDecoration(
                  color: style.soft,
                  shape: MaterialShapeBorder(shape: style.shape),
                ),
                child: Icon(style.icon, color: style.strong, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      block.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMediumEmphasized,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDayLabel(context.l10n, now, start)} · '
                      '${formatTimeValue(context.l10n, start.hour * 60 + start.minute, use24Hour: uses24HourClock(context))}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: ShapeDecoration(
                  color: scheme.secondaryContainer,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.hourglass_bottom_rounded,
                      size: 15,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      formatCountdown(context.l10n, wait),
                      style: textTheme.labelSmallEmphasized?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayList extends StatelessWidget {
  const _TodayList({
    required this.blocks,
    required this.now,
    required this.currentId,
    required this.nextId,
    required this.onEdit,
  });

  final List<ClassBlock> blocks;
  final DateTime now;
  final String? currentId;
  final String? nextId;
  final ValueChanged<ClassBlock> onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLow,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 76,
                endIndent: 16,
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            _TodayRow(
              block: blocks[i],
              now: now,
              isNow: blocks[i].id == currentId,
              isNext: blocks[i].id == nextId,
              isDone:
                  currentId != blocks[i].id &&
                  minuteOf(now) >= blocks[i].endMinute,
              onTap: () => onEdit(blocks[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({
    required this.block,
    required this.now,
    required this.isNow,
    required this.isNext,
    required this.isDone,
    required this.onTap,
  });

  final ClassBlock block;
  final DateTime now;
  final bool isNow;
  final bool isNext;
  final bool isDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final style = styleFor(context, block.name);
    final dim = isDone && !isNow;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Opacity(
                opacity: dim ? 0.55 : 1,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: ShapeDecoration(
                    color: style.soft,
                    shape: MaterialShapeBorder(shape: style.shape),
                  ),
                  child: Icon(style.icon, color: style.strong, size: 21),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      block.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmallEmphasized?.copyWith(
                        color: dim ? scheme.onSurfaceVariant : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${formatTimeRange(context, block)}  ·  '
                      '${formatDuration(block.durationMinutes)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isNow)
                _StatusPill(
                  label: context.l10n.badgeNow,
                  background: scheme.primary,
                  foreground: scheme.onPrimary,
                )
              else if (isNext)
                _StatusPill(
                  label: context.l10n.badgeNext,
                  background: scheme.secondaryContainer,
                  foreground: scheme.onSecondaryContainer,
                )
              else if (isDone)
                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: scheme.outline,
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: scheme.outline,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: ShapeDecoration(
        color: background,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(100),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmallEmphasized
            ?.copyWith(color: foreground),
      ),
    );
  }
}

class _SoftNote extends StatelessWidget {
  const _SoftNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLow,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: scheme.onSurfaceVariant, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
