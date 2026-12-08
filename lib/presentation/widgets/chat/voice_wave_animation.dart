import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';

/// An animated row of vertical bars whose heights oscillate smoothly to
/// visualise an in-progress voice recording.
///
/// The widget drives its own [AnimationController] so it can be dropped into
/// any layout without a parent needing to manage animation state. Pass
/// `active: false` to freeze the bars (e.g. in the recorded-preview state).
///
/// When placed inside an [Expanded] or other flex widget, the bars stretch to
/// fill the available width by computing the number of bars that fit and
/// distributing them evenly.
class VoiceWaveAnimation extends StatefulWidget {
  const VoiceWaveAnimation({
    super.key,
    this.active = true,
    this.color = AppColors.primary,
    this.minBarHeight = 4.0,
    this.maxBarHeight = 28.0,
    this.barWidth = 3.0,
    this.minSpacing = 2.0,
    this.maxBarCount = 48,
  });

  /// Whether the bars should be animating. When `false` the bars are
  /// rendered at their rest height.
  final bool active;

  /// Colour of the bars.
  final Color color;

  /// Minimum bar height in logical pixels.
  final double minBarHeight;

  /// Maximum bar height in logical pixels.
  final double maxBarHeight;

  /// Width of each bar in logical pixels.
  final double barWidth;

  /// Minimum horizontal spacing between bars in logical pixels. The actual
  /// spacing grows to fill the available width.
  final double minSpacing;

  /// Upper bound on the number of bars to prevent visual clutter on very
  /// wide screens.
  final int maxBarCount;

  @override
  State<VoiceWaveAnimation> createState() => _VoiceWaveAnimationState();
}

class _VoiceWaveAnimationState extends State<VoiceWaveAnimation>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    if (widget.active) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant VoiceWaveAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
      }
    }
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
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final barCount = _computeBarCount(constraints.maxWidth);
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(barCount, (index) {
                final height = _heightFor(index, barCount, _animation.value);
                return Container(
                  width: widget.barWidth,
                  height: height,
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(widget.barWidth),
                  ),
                );
              }),
            );
          },
        );
      },
    );
  }

  /// Computes how many bars fit in [availableWidth] while respecting
  /// [minSpacing], then clamps the result to a sensible range.
  int _computeBarCount(double availableWidth) {
    if (availableWidth <= 0) return 0;
    final count = ((availableWidth + widget.minSpacing) /
            (widget.barWidth + widget.minSpacing))
        .floor();
    return count.clamp(0, widget.maxBarCount);
  }

  /// Computes a per-bar height so that the overall shape resembles a sound
  /// wave rather than a uniform pulse. Each bar uses a phase-offset sine so
  /// adjacent bars never move in perfect lock-step.
  double _heightFor(int index, int barCount, double t) {
    if (barCount <= 0) return widget.minBarHeight;
    final phase = (index / barCount) * math.pi * 2;
    final wave = (math.sin(t * math.pi * 2 + phase) + 1) / 2; // 0..1
    final lerp = widget.minBarHeight +
        (widget.maxBarHeight - widget.minBarHeight) * wave;
    return lerp.clamp(widget.minBarHeight, widget.maxBarHeight);
  }
}
