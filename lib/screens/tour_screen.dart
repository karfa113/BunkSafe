import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/logo.dart';
import '../widgets/sticker.dart';

/// First-run welcome tour. Shown until the user finishes or skips it.
class AppTour extends StatefulWidget {
  final VoidCallback onFinish;
  const AppTour({super.key, required this.onFinish});

  @override
  State<AppTour> createState() => _AppTourState();
}

class _TourStep {
  final IconData icon;
  final StickerTone tone;
  final String pill;
  final String title;
  final String body;
  const _TourStep({
    required this.icon,
    required this.tone,
    required this.pill,
    required this.title,
    required this.body,
  });
}

class _AppTourState extends State<AppTour> {
  final PageController _pages = PageController();
  int _index = 0;

  static const _steps = <_TourStep>[
    _TourStep(
      icon: Icons.school_rounded,
      tone: StickerTone.yellow,
      pill: 'ATTENDANCE TRACKER',
      title: 'WELCOME TO BUNKSAFE',
      body:
          'Track every class, and always know how many you can safely miss before your percentage drops.',
    ),
    _TourStep(
      icon: Icons.calendar_month_rounded,
      tone: StickerTone.lime,
      pill: 'WEEKLY TIMETABLE',
      title: 'BUILD YOUR ROUTINE',
      body:
          'Add subjects and place them on the week. Long-press a class to drag it into a new order.',
    ),
    _TourStep(
      icon: Icons.touch_app_rounded,
      tone: StickerTone.orange,
      pill: 'ONE-TAP MARKING',
      title: 'MARK IN ONE TAP',
      body:
          'Present, absent or off for every class - or swipe the card. Bulk-mark a whole day when you forget.',
    ),
    _TourStep(
      icon: Icons.shield_rounded,
      tone: StickerTone.yellow,
      pill: 'SMART INSIGHTS',
      title: 'KNOW WHEN TO SKIP',
      body:
          'Safe-to-bunk counts, per-subject stats and CSV backup live right here. Everything stays on your device.',
    ),
  ];

  bool get _isLast => _index == _steps.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      widget.onFinish();
      return;
    }
    _pages.nextPage(
      duration: AppMotion.of(context, const Duration(milliseconds: 220)),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: GrainBackground()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 8, 0),
                  child: Row(
                    children: [
                      const BunkLogo(size: 24, wordSize: 18),
                      const Spacer(),
                      StickerButton(
                        label: 'SKIP',
                        small: true,
                        tone: StickerTone.cream,
                        onTap: widget.onFinish,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _steps.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) => _TourPage(step: _steps[i]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _steps.length; i++)
                            AnimatedContainer(
                              duration:
                                  AppMotion.of(context, AppMotion.med),
                              width: i == _index ? 20 : 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 3),
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? AppColors.lime
                                    : AppColors.hairline,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.outline,
                                  width: 1.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      StickerButton(
                        label: _isLast ? 'START TRACKING' : 'NEXT',
                        icon: _isLast
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        tone: StickerTone.lime,
                        expanded: true,
                        onTap: _next,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TourPage extends StatelessWidget {
  final _TourStep step;
  const _TourPage({required this.step});

  @override
  Widget build(BuildContext context) {
    final Color bg = switch (step.tone) {
      StickerTone.lime => AppColors.lime,
      StickerTone.yellow => AppColors.yellow,
      StickerTone.orange => AppColors.orange,
      _ => AppColors.cream,
    };
    final fg =
        step.tone == StickerTone.orange ? AppColors.cream : AppColors.ink;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          Transform.rotate(
            angle: -.04,
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.outline, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.outline,
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Icon(step.icon, size: 48, color: fg),
            ),
          ),
          const SizedBox(height: 24),
          StickerPill(label: step.pill, tone: step.tone),
          const SizedBox(height: 14),
          Text(
            step.title,
            textAlign: TextAlign.center,
            style: AppText.display(30),
          ),
          const SizedBox(height: 10),
          Text(
            step.body,
            textAlign: TextAlign.center,
            style: AppText.body(
              14,
              color: AppColors.secondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
