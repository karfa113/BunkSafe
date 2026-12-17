import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'sticker.dart';

/// Attendance card: subject, meta, status sticker and four compact mark
/// buttons. Flat sticker-book styling, 2px outline and hard shadow.
class ClassCard extends StatelessWidget {
  final ClassItem item;
  final AttendanceStatus status;
  final void Function(AttendanceStatus) onSet;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool compact;
  final bool isExtra;
  final bool showTime;
  final Color? accentColor;
  final String? teacher;

  /// The subject's overall attendance, shown instead of the day's status.
  /// Null when the subject has no held classes yet.
  final double? subjectPercent;
  final double? subjectTarget;

  const ClassCard({
    super.key,
    required this.item,
    required this.status,
    required this.onSet,
    this.onTap,
    this.onLongPress,
    this.compact = false,
    this.isExtra = false,
    this.showTime = true,
    this.accentColor,
    this.teacher,
    this.subjectPercent,
    this.subjectTarget,
  });

  @override
  Widget build(BuildContext context) {
    final below = subjectPercent != null &&
        subjectPercent! < (subjectTarget ?? 75);
    final tone = subjectPercent == null
        ? StickerTone.yellow
        : (below ? StickerTone.orange : StickerTone.lime);
    final toneFg =
        tone == StickerTone.orange ? AppColors.cream : AppColors.ink;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.outline,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tone == StickerTone.yellow
                            ? AppColors.yellow
                            : tone == StickerTone.orange
                                ? AppColors.orange
                                : AppColors.lime,
                        borderRadius: BorderRadius.circular(9),
                        border:
                            Border.all(color: AppColors.outline, width: 2),
                      ),
                      child: Icon(
                        Icons.auto_stories_rounded,
                        size: 17,
                        color: toneFg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.subject,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.display(20),
                                ),
                              ),
                              if (isExtra) ...[
                                const SizedBox(width: 6),
                                const StickerPill(
                                  label: 'EXTRA',
                                  tone: StickerTone.yellow,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (showTime) ...[
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 11,
                                  color: AppColors.secondary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${fmtTime(item.start)}-${fmtTime(item.end)}',
                                  style: AppText.body(11,
                                      color: AppColors.secondary),
                                ),
                                if (teacher != null &&
                                    teacher!.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '·',
                                    style: AppText.body(11,
                                        color: AppColors.secondary),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                              ],
                              if (teacher != null && teacher!.isNotEmpty)
                                Flexible(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.person_rounded,
                                        size: 11,
                                        color: AppColors.secondary,
                                      ),
                                      const SizedBox(width: 3),
                                      Flexible(
                                        child: Text(
                                          teacher!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.body(11,
                                              color: AppColors.secondary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    StickerPill(
                      label: subjectPercent == null
                          ? '--'
                          : '${subjectPercent!.toStringAsFixed(0)}%',
                      tone: tone,
                      icon: subjectPercent == null
                          ? Icons.remove_rounded
                          : below
                              ? Icons.trending_down_rounded
                              : Icons.trending_up_rounded,
                    ),
                  ],
                ),
                if (!compact) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MarkButton(
                          icon: Icons.check_rounded,
                          label: 'Present',
                          tone: StickerTone.lime,
                          selected: status == AttendanceStatus.present,
                          onTap: () => onSet(AttendanceStatus.present),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _MarkButton(
                          icon: Icons.close_rounded,
                          label: 'Absent',
                          tone: StickerTone.orange,
                          selected: status == AttendanceStatus.absent,
                          onTap: () => onSet(AttendanceStatus.absent),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _MarkButton(
                          icon: Icons.beach_access_rounded,
                          label: 'Off',
                          tone: StickerTone.yellow,
                          selected: status == AttendanceStatus.off,
                          onTap: () => onSet(AttendanceStatus.off),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _MarkButton(
                          icon: Icons.refresh_rounded,
                          label: 'Clear',
                          tone: StickerTone.cream,
                          selected: false,
                          onTap: () => onSet(AttendanceStatus.none),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final StickerTone tone;
  final bool selected;
  final VoidCallback onTap;

  const _MarkButton({
    required this.icon,
    required this.label,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color fill;
    final Color fg;
    switch (tone) {
      case StickerTone.lime:
        fill = AppColors.lime;
        fg = AppColors.ink;
        break;
      case StickerTone.orange:
        fill = AppColors.orange;
        fg = AppColors.cream;
        break;
      case StickerTone.yellow:
        fill = AppColors.yellow;
        fg = AppColors.ink;
        break;
      default:
        fill = AppColors.cream;
        fg = AppColors.ink;
    }

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 32,
          decoration: BoxDecoration(
            color: selected ? fill : AppColors.ink,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.outline, width: 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: selected ? fg : AppColors.cream),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    11,
                    weight: FontWeight.w700,
                    color: selected ? fg : AppColors.cream,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

