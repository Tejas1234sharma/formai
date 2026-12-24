import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'form_ai_logo.dart';

/// Shared calm, minimalist animation timings and curves across Kinetiq.
abstract final class KinetiqMotion {
  static const Curve curve = Curves.easeOutCubic;
  static const Curve reverseCurve = Curves.easeInCubic;

  static const Duration morphDuration = Duration(milliseconds: 400);
  static const Duration pageDuration = Duration(milliseconds: 350);
  static const Duration tabDuration = Duration(milliseconds: 320);
  static const Duration sheetDuration = Duration(milliseconds: 350);
  static const Duration entranceDuration = Duration(milliseconds: 380);
  static const Duration staggerStep = Duration(milliseconds: 60);
  static const Duration countDuration = Duration(milliseconds: 400);
  static const Duration tapDuration = Duration(milliseconds: 120);

  static const AnimationStyle sheetAnimationStyle = AnimationStyle(
    duration: sheetDuration,
    reverseDuration: Duration(milliseconds: 280),
    curve: curve,
    reverseCurve: reverseCurve,
  );
}

/// Shared Hero tag connecting the Splash and Login brand lockup.
const String kKinetiqBrandHeroTag = 'kinetiq-brand-lockup';

/// Combined logo + wordmark + tagline lockup used on Splash and Login so both
/// screens morph smoothly as one continuous brand element.
class KinetiqBrandLockup extends StatelessWidget {
  const KinetiqBrandLockup({
    required this.logoSize,
    required this.titleFontSize,
    this.titleLetterSpacing = -1.2,
    this.logoOpacity = 1.0,
    this.textOpacity = 1.0,
    this.textOffsetY = 0.0,
    this.heroEnabled = true,
    super.key,
  });

  final double logoSize;
  final double titleFontSize;
  final double titleLetterSpacing;
  final double logoOpacity;
  final double textOpacity;
  final double textOffsetY;
  final bool heroEnabled;

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: logoOpacity,
            child: FormAiLogo(size: logoSize),
          ),
          const SizedBox(height: AppSpacing.s24),
          Opacity(
            opacity: textOpacity,
            child: Transform.translate(
              offset: Offset(0, textOffsetY),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Kinetiq',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: titleLetterSpacing,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    'Move Smart. Train Right.',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context);
    if (!heroEnabled) return content;

    return Hero(
      tag: kKinetiqBrandHeroTag,
      flightShuttleBuilder:
          (
            flightContext,
            animation,
            flightDirection,
            fromHeroContext,
            toHeroContext,
          ) {
            final toHero = toHeroContext.widget as Hero;
            return Material(
              type: MaterialType.transparency,
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.center,
                child: toHero.child,
              ),
            );
          },
      createRectTween: (begin, end) =>
          _CurvedRectTween(begin: begin, end: end, curve: KinetiqMotion.curve),
      child: content,
    );
  }
}

class _CurvedRectTween extends RectTween {
  _CurvedRectTween({
    required super.begin,
    required super.end,
    required this.curve,
  });

  final Curve curve;

  @override
  Rect? lerp(double t) => super.lerp(curve.transform(t));
}

/// Fades and gently rises a child after a deterministic stagger delay.
///
/// Uses a single [AnimationController] with an [Interval] (no [Timer]) so it
/// disposes cleanly and always settles deterministically in widget tests.
class StaggeredFadeSlide extends StatefulWidget {
  const StaggeredFadeSlide({
    required this.child,
    this.index = 0,
    this.duration = KinetiqMotion.entranceDuration,
    this.step = KinetiqMotion.staggerStep,
    this.offsetY = 14.0,
    super.key,
  });

  final Widget child;
  final int index;
  final Duration duration;
  final Duration step;
  final double offsetY;

  @override
  State<StaggeredFadeSlide> createState() => _StaggeredFadeSlideState();
}

class _StaggeredFadeSlideState extends State<StaggeredFadeSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final delayMs = (widget.index * widget.step.inMilliseconds).clamp(0, 600);
    final totalMs = delayMs + widget.duration.inMilliseconds;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        totalMs == 0 ? 0.0 : delayMs / totalMs,
        1.0,
        curve: KinetiqMotion.curve,
      ),
    );
    unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final t = _animation.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.offsetY * (1.0 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

/// Subtle press scale micro-interaction (`0.97` default) with calm easing.
class PressScale extends StatefulWidget {
  const PressScale({
    required this.child,
    this.pressedScale = 0.97,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: (_pressed && widget.enabled) ? widget.pressedScale : 1.0,
        duration: KinetiqMotion.tapDuration,
        curve: KinetiqMotion.curve,
        child: widget.child,
      ),
    );
  }
}

/// Animates a numeric label smoothly from `0` (and between updates) using
/// [Curves.easeOutCubic].
class AnimatedCountText extends StatelessWidget {
  const AnimatedCountText({
    required this.value,
    required this.formatter,
    this.style,
    this.textKey,
    this.textAlign,
    this.duration = KinetiqMotion.countDuration,
    super.key,
  });

  final double value;
  final String Function(double animatedValue) formatter;
  final TextStyle? style;
  final Key? textKey;
  final TextAlign? textAlign;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: KinetiqMotion.curve,
      builder: (context, animatedValue, _) {
        return Text(
          formatter(animatedValue),
          key: textKey,
          textAlign: textAlign,
          style: style,
        );
      },
    );
  }
}
