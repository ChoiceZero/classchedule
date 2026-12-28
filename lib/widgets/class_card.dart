import 'package:material_ui/material_ui.dart';

import '../models/class_block.dart';
import '../theme/subject_style.dart';
import '../util/format.dart';

/// A pastel card for one class in the week overview.
class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.block,
    required this.onTap,
    this.badge,
  });

  final ClassBlock block;
  final VoidCallback onTap;

  /// Optional short status pill, e.g. "Now" or "Done".
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = styleFor(context, block.name);
    final isDone = badge == 'Done';
    final onSoft = isDone ? style.onSoft.withValues(alpha: 0.62) : style.onSoft;

    return Semantics(
      button: true,
      label:
          '${block.name}, ${formatTimeRange(context, block)}, '
          '${formatDuration(block.durationMinutes)}${isDone
              ? ', done'
              : badge != null
              ? ', $badge'
              : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: style.soft,
        clipBehavior: Clip.antiAlias,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(26),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: ShapeDecoration(
                    color: isDone
                        ? style.strong.withValues(alpha: 0.55)
                        : style.strong,
                    shape: MaterialShapeBorder(shape: style.shape),
                  ),
                  child: Icon(style.icon, color: style.onStrong, size: 26),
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
                        style: textTheme.titleMediumEmphasized?.copyWith(
                          color: onSoft,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatTimeRange(context, block)}  ·  '
                        '${formatDuration(block.durationMinutes)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(color: onSoft),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: ShapeDecoration(
                      color: badge == 'Now'
                          ? style.strong
                          : style.strong.withValues(alpha: 0.12),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (badge == 'Now') ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: style.onStrong,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          badge!,
                          style: textTheme.labelSmallEmphasized?.copyWith(
                            color: badge == 'Now'
                                ? style.onStrong
                                : style.onSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: onSoft.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small decorative organic shape used behind headers and hero cards.
class DecorativeBlob extends StatelessWidget {
  const DecorativeBlob({
    super.key,
    required this.color,
    required this.shape,
    required this.size,
    this.rotation = 0,
  });

  final Color color;
  final RoundedPolygon shape;
  final double size;
  final double rotation;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: rotation,
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: color,
              shape: MaterialShapeBorder(shape: shape),
            ),
          ),
        ),
      ),
    );
  }
}
