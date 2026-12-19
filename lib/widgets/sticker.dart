import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';
import 'logo.dart';
/// Tiny flat sticker palette used by the reusable components below.
enum StickerTone { cream, lime, yellow, orange, ink, ghost }

Color _toneBg(StickerTone tone) => switch (tone) {
      StickerTone.cream => AppColors.cream,
      StickerTone.lime => AppColors.lime,
      StickerTone.yellow => AppColors.yellow,
      StickerTone.orange => AppColors.orange,
      StickerTone.ink => AppColors.ink,
      StickerTone.ghost => Colors.transparent,
    };

Color _toneFg(StickerTone tone) => switch (tone) {
      StickerTone.cream ||
      StickerTone.lime ||
      StickerTone.yellow =>
        AppColors.ink,
      StickerTone.orange || StickerTone.ink => AppColors.cream,
      StickerTone.ghost => AppColors.cream,
    };

/// Faint paper grain painted over the forest background.
class GrainBackground extends StatelessWidget {
  const GrainBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _GrainPainter(), size: Size.infinite),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(7);
    final paint = Paint()..color = AppColors.cream.withValues(alpha: .022);
    final count = ((size.width * size.height) / 900).clamp(200, 1400).toInt();
    for (var i = 0; i < count; i++) {
      final dx = rnd.nextDouble() * size.width;
      final dy = rnd.nextDouble() * size.height;
      final r = rnd.nextDouble() * 1.1 + .3;
      canvas.drawCircle(Offset(dx, dy), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Flat matte panel: 16 radius, 14 padding, 2px ink outline.
class StickerPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final bool shadow;

  const StickerPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.panel,
    this.radius = 16,
    this.shadow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: shadow
            ? const [
                BoxShadow(
                  color: AppColors.outline,
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// Small static sticker label.
class StickerPill extends StatelessWidget {
  final String label;
  final StickerTone tone;
  final IconData? icon;
  final bool shadow;

  const StickerPill({
    super.key,
    required this.label,
    this.tone = StickerTone.cream,
    this.icon,
    this.shadow = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = _toneFg(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: _toneBg(tone),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: shadow
            ? const [
                BoxShadow(
                  color: AppColors.outline,
                  offset: Offset(0, 2),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(12, weight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Anton section heading (never below 20px). An optional sticker icon sits
/// before the label; without one the heading stays clean.
class SectionHeading extends StatelessWidget {
  final String text;
  final Widget? trailing;
  final Color accent;
  final IconData? icon;

  const SectionHeading(
    this.text, {
    super.key,
    this.trailing,
    this.accent = AppColors.lime,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.outline, width: 2),
              ),
              child: Icon(
                icon,
                size: 12,
                color: accent == AppColors.orange
                    ? AppColors.cream
                    : AppColors.ink,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.section,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}


/// Pill button with a hard offset shadow that sinks on press.
class StickerButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final StickerTone tone;
  final bool small;
  final bool expanded;

  const StickerButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.tone = StickerTone.cream,
    this.small = false,
    this.expanded = false,
  });

  @override
  State<StickerButton> createState() => _StickerButtonState();
}

class _StickerButtonState extends State<StickerButton> {
  bool _down = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final fg = _toneFg(widget.tone);
    final motion = AppMotion.of(context);
    final height = widget.small ? 32.0 : 38.0;

    final visual = AnimatedContainer(
      duration: motion,
      curve: Curves.easeOut,
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: widget.small ? 12 : 15,
        vertical: 8,
      ),
      transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
      decoration: BoxDecoration(
        color: _toneBg(widget.tone),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.outline,
            offset: Offset(0, _down ? 1 : 3),
            blurRadius: 0,
          ),
          if (_focused)
            const BoxShadow(
              color: AppColors.lime,
              spreadRadius: 4,
              blurRadius: 0,
            ),
        ],
      ),
      child: Row(
        mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: widget.small ? 14 : 16, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                widget.small ? 12 : 13,
                weight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );

    return Opacity(
      opacity: enabled ? 1 : .45,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.label,
        child: SizedBox(
          height: 48,
          child: Center(
            child: widget.expanded
                ? SizedBox(width: double.infinity, child: _pressable(visual))
                : _pressable(visual),
          ),
        ),
      ),
    );
  }

  Widget _pressable(Widget visual) {
    return InkWell(
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
      onTapCancel:
          widget.onTap == null ? null : () => setState(() => _down = false),
      onFocusChange: (f) => setState(() => _focused = f),
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: visual,
    );
  }
}

/// 34px round sticker icon button with a 48px tap target.
class StickerIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final StickerTone tone;
  final String? tooltip;
  final double size;

  const StickerIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tone = StickerTone.cream,
    this.tooltip,
    this.size = 34,
  });

  @override
  State<StickerIconButton> createState() => _StickerIconButtonState();
}

class _StickerIconButtonState extends State<StickerIconButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final fg = _toneFg(widget.tone);
    final motion = AppMotion.of(context);
    final visual = AnimatedContainer(
      duration: motion,
      width: widget.size,
      height: widget.size,
      transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
      decoration: BoxDecoration(
        color: _toneBg(widget.tone),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.outline,
            offset: Offset(0, _down ? 1 : 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Icon(widget.icon, size: 16, color: fg),
    );

    final button = InkWell(
      onTap: widget.onTap,
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapUp:
          widget.onTap == null ? null : (_) => setState(() => _down = false),
      onTapCancel:
          widget.onTap == null ? null : () => setState(() => _down = false),
      customBorder: const CircleBorder(),
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      child: visual,
    );

    return SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: widget.tooltip == null
            ? button
            : Tooltip(message: widget.tooltip!, child: button),
      ),
    );
  }
}

/// Slim floating top pill with the BunkSafe logo and one small action.
class StickerTopBar extends StatelessWidget {
  final Widget? action;

  const StickerTopBar({super.key, this.action});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.outline,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          if (canPop) ...[
            Tooltip(
              message: 'Back',
              child: InkWell(
                onTap: () => Navigator.maybePop(context),
                customBorder: const CircleBorder(),
                splashFactory: NoSplash.splashFactory,
                overlayColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.outline, width: 2),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 15,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          const Expanded(
            child: BunkLogo(size: 24, wordSize: 20),
          ),
          const SizedBox(width: 6),
          const _TopBarPercent(),
          if (action != null) ...[
            const SizedBox(width: 2),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Always-on attendance percentage sticker for the top bar.
class _TopBarPercent extends StatelessWidget {
  const _TopBarPercent();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final value = state.overallPercent();
    final below = value < state.threshold;
    return StickerPill(
      label: '${value.toStringAsFixed(2)}%',
      tone: below ? StickerTone.orange : StickerTone.lime,
      icon: below ? Icons.trending_down_rounded : Icons.trending_up_rounded,
    );
  }
}

/// Scaffold with paper grain, floating top pill and room for the tab bar.
class StickerScaffold extends StatelessWidget {
  final Widget body;
  final Widget? topAction;
  final Widget? floatingAction;
  final bool showTopBar;

  const StickerScaffold({
    super.key,
    required this.body,
    this.topAction,
    this.floatingAction,
    this.showTopBar = true,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: floatingAction,
      body: Stack(
        children: [
          const Positioned.fill(child: GrainBackground()),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(
                top: topInset + (showTopBar ? 70 : 12),
              ),
              child: body,
            ),
          ),
          if (showTopBar)
            Positioned(
              top: topInset + 8,
              left: 14,
              right: 14,
              child: RepaintBoundary(
                child: StickerTopBar(action: topAction),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bottom-sheet surface matching the sticker panels.
class StickerSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const StickerSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: AppColors.outline, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.hairline,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class SheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final StickerTone tone;

  const SheetHeader({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.tone = StickerTone.lime,
  });

  @override
  Widget build(BuildContext context) {
    final fg = _toneFg(tone);
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _toneBg(tone),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.outline, width: 2),
          ),
          child: Icon(icon, size: 18, color: fg),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.display(22),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(12, color: AppColors.secondary),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Compact sticker action row used in sheets and settings.
class StickerActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? description;
  final Color accent;
  final VoidCallback? onTap;
  final Widget? trailing;

  const StickerActionTile({
    super.key,
    required this.icon,
    required this.label,
    this.description,
    this.accent = AppColors.lime,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline, width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.outline, width: 2),
                ),
                child: Icon(
                  icon,
                  size: 15,
                  color: accent == AppColors.orange
                      ? AppColors.cream
                      : AppColors.ink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(13, weight: FontWeight.w700),
                    ),
                    if (description != null)
                      Text(
                        description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(11,
                            color: AppColors.secondary, height: 1.2),
                      ),
                  ],
                ),
              ),
              trailing ??
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.secondary,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sticker-empty-state with a big flat glyph.
class StickerEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final StickerTone tone;

  const StickerEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.tone = StickerTone.yellow,
  });

  @override
  Widget build(BuildContext context) {
    final fg = _toneFg(tone);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _toneBg(tone),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.outline, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.outline,
                    offset: Offset(0, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Icon(icon, size: 30, color: fg),
            ),
            const SizedBox(height: 12),
            Text(
              title.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppText.display(22),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body(12.5,
                  color: AppColors.secondary, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}


/// Compact search pill used on list screens.
class StickerSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hint;
  final Widget? trailing;

  const StickerSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hint = 'Search',
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outline, width: 2),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 16,
            color: AppColors.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppText.body(15),
              cursorColor: AppColors.lime,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppText.body(13, color: AppColors.secondary),
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}


