import 'package:flutter/material.dart';

import '../theme.dart';

/// Minimal BunkSafe logo: a lime sticker tile with an ink "B", optionally
/// followed by the BUNKSAFE wordmark.
class BunkLogo extends StatelessWidget {
  final double size;
  final double wordSize;
  final bool showWordmark;

  const BunkLogo({
    super.key,
    this.size = 26,
    this.wordSize = 20,
    this.showWordmark = true,
  });

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(size * .3),
        border: Border.all(color: AppColors.outline, width: 2),
      ),
      child: Text(
        'B',
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: size * .62,
          height: 1,
          color: AppColors.ink,
        ),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * .3),
        Flexible(
          child: Text.rich(
            TextSpan(
              style: AppText.display(wordSize),
              children: const [
                TextSpan(text: 'BUNK'),
                TextSpan(
                  text: 'SAFE',
                  style: TextStyle(color: AppColors.orange),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
