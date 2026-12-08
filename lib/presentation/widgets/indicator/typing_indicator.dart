import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/helpers/responsive_helper.dart';

/// A bot-side chat bubble showing an animated "typing" indicator (three
/// bouncing dots), displayed while waiting for the first streamed chunk of
/// the assistant's response.
///
/// Mirrors the layout and styling of [ChatMessageBubble]'s bot side (avatar
/// + surface bubble with a flattened bottom-left corner) so it reads as a
/// natural placeholder for the incoming message bubble.
class TypingIndicatorBubble extends StatelessWidget {
  const TypingIndicatorBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: AppConstants.defaultVerticalSpacing(context),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildAvatar(context),
          SizedBox(width: AppConstants.smallHorizontalGap(context)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.defaultHorizontalGap(context),
              vertical: AppConstants.defaultHorizontalGap(context) * 0.85,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(AppConstants.defaultRadius),
                topRight: const Radius.circular(AppConstants.defaultRadius),
                bottomLeft: const Radius.circular(4),
                bottomRight: const Radius.circular(AppConstants.defaultRadius),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const _BouncingDots(),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    return Container(
      width: ResponsiveHelper.value<double>(
        context: context,
        small: 32,
        medium: 36,
        large: 40,
      ),
      height: ResponsiveHelper.value<double>(
        context: context,
        small: 32,
        medium: 36,
        large: 40,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
      ),
      child: Icon(
        Icons.smart_toy_outlined,
        color: AppColors.primary,
        size: ResponsiveHelper.value<double>(
          context: context,
          small: 18,
          medium: 20,
          large: 22,
        ),
      ),
    );
  }
}

/// Three dots that bounce up and down in a staggered wave, looping
/// indefinitely — the classic "someone is typing" animation.
class _BouncingDots extends StatefulWidget {
  const _BouncingDots();

  @override
  State<_BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<_BouncingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _dotCount = 3;
  static const _cycleDuration = Duration(milliseconds: 1000);

  /// Fraction of the full cycle each dot's hop takes up. Staggering each
  /// dot's start offset within the cycle (see [build]) is what creates the
  /// left-to-right wave effect.
  static const _bounceSpan = 0.6;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycleDuration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dotSize = ResponsiveHelper.value<double>(
      context: context,
      small: 7,
      medium: 8,
      large: 8,
    );
    final gap = AppConstants.smallHorizontalGap(context) * 0.6;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(_dotCount, (index) {
            final staggerStart = index * ((1 - _bounceSpan) / (_dotCount - 1));
            final localProgress = _localProgress(
              _controller.value,
              start: staggerStart,
              span: _bounceSpan,
            );
            // Half-sine hop: 0 at rest (start/end of window), 1 at the peak.
            final bounce = localProgress == 0
                ? 0.0
                : math.sin(localProgress * math.pi);

            return Padding(
              padding: EdgeInsets.only(right: index == _dotCount - 1 ? 0 : gap),
              child: Transform.translate(
                offset: Offset(0, -bounce * dotSize * 0.9),
                child: Opacity(
                  opacity: 0.4 + (bounce * 0.6),
                  child: Container(
                    width: dotSize,
                    height: dotSize,
                    decoration: const BoxDecoration(
                      color: AppColors.textTertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  /// Maps the controller's looping global time [t] (0..1) to a dot's local
  /// 0..1 progress within its own [span]-wide window starting at [start].
  /// Returns 0 when [t] falls outside that dot's window (i.e. it's at rest).
  double _localProgress(double t, {required double start, required double span}) {
    final relative = (t - start) % 1.0;
    if (relative > span) return 0;
    return relative / span;
  }
}