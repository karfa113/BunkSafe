import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/logo.dart';
import '../widgets/sticker.dart';

/// Shown while storage and services warm up, so the first thing users see is
/// the logo with a slim buffering bar instead of a frozen launcher icon.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: GrainBackground()),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BunkLogo(size: 64, wordSize: 40),
                const SizedBox(height: 26),
                SizedBox(
                  width: 128,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: const LinearProgressIndicator(
                      minHeight: 5,
                      backgroundColor: AppColors.ink,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.lime),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'GETTING YOUR TIMETABLE',
                  style: AppText.body(
                    11,
                    weight: FontWeight.w700,
                    letterSpacing: .8,
                    color: AppColors.secondary,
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
