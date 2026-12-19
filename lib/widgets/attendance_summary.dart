import 'package:flutter/material.dart';

import '../theme.dart';
import 'sticker.dart';

/// Clean overall-attendance card shared by Today and Stats:
/// one big number, one bar with a target tick, and one plain-language line.
class AttendanceSummaryCard extends StatelessWidget {
  final double percent;
  final int present;
  final int total;
  final double threshold;
  final int safeBunk;
  final int toReach;
  final bool showFraction;

  const AttendanceSummaryCard({
    super.key,
    required this.percent,
    required this.present,
    required this.total,
    required this.threshold,
    required this.safeBunk,
    required this.toReach,
    this.showFraction = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasData = total > 0;
    final below = hasData && percent < threshold;
    final accent = below ? AppColors.orange : AppColors.lime;
    final target = threshold.toStringAsFixed(0);

    final String line;
    if (!hasData) {
      line = 'Mark a class to start tracking.';
    } else if (below) {
      line = toReach > 0 && toReach <= 9999
          ? 'Attend $toReach more to reach $target%'
          : 'Below target $target%';
    } else if (safeBunk > 0) {
      line = 'Safe to skip $safeBunk · target $target%';
    } else {
      line = 'Right at target $target%';
    }

    return StickerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ATTENDANCE',
                      style: AppText.body(
                        11,
                        weight: FontWeight.w700,
                        letterSpacing: .6,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.bottomLeft,
                            child: Text(
                              hasData
                                  ? '${percent.toStringAsFixed(2)}%'
                                  : '--',
                              style: AppText.stat.copyWith(color: accent),
                              maxLines: 1,
                            ),
                          ),
                        ),
                        if (showFraction && hasData) ...[
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              '$present/$total',
                              style: AppText.body(11,
                                  color: AppColors.secondary),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.outline, width: 2),
                ),
                child: Icon(
                  !hasData
                      ? Icons.remove_rounded
                      : below
                          ? Icons.trending_down_rounded
                          : Icons.trending_up_rounded,
                  size: 15,
                  color: accent == AppColors.orange
                      ? AppColors.cream
                      : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _TargetBar(
            value: (percent / 100).clamp(0.0, 1.0),
            target: (threshold / 100).clamp(0.0, 1.0),
            accent: accent,
          ),
          const SizedBox(height: 8),
          Text(
            line,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(11, color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

/// Slim progress bar with a cream tick at the attendance target.
class _TargetBar extends StatelessWidget {
  final double value;
  final double target;
  final Color accent;

  const _TargetBar({
    required this.value,
    required this.target,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: 10,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    backgroundColor: AppColors.ink,
                    valueColor: AlwaysStoppedAnimation(accent),
                  ),
                ),
              ),
              Positioned(
                left: (width - 2) * target,
                top: -2,
                bottom: -2,
                child: Container(
                  width: 2,
                  decoration: BoxDecoration(
                    color: AppColors.cream.withValues(alpha: .8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
