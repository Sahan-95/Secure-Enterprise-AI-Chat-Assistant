import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';

/// A pill-shaped indicator showing which bot the user is chatting with.
///
/// When [isConnected] is true, the pill uses green tones to indicate that the
/// real-time WebSocket tunnel is established. Otherwise it uses the default
/// orange brand colors.
class ChattingWithPill extends StatelessWidget {
  const ChattingWithPill({
    super.key,
    required this.botName,
    this.isConnected = false,
  });

  final String botName;

  /// Whether the real-time WebSocket connection is established.
  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = isConnected ? AppColors.success : AppColors.primary;
    final backgroundColor = isConnected
        ? AppColors.success.withValues(alpha: 0.12)
        : AppColors.primaryLight;
    final borderColor = isConnected
        ? AppColors.success.withValues(alpha: 0.3)
        : AppColors.primary.withValues(alpha: 0.2);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.defaultHorizontalGap(context) * 1.2,
        vertical: AppConstants.smallVerticalSpacing(context) * 0.6,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: ResponsiveHelper.value<double>(
              context: context,
              small: 8,
              medium: 10,
              large: 10,
            ),
            height: ResponsiveHelper.value<double>(
              context: context,
              small: 8,
              medium: 10,
              large: 10,
            ),
            decoration: BoxDecoration(
              color: foregroundColor,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: AppConstants.smallHorizontalGap(context)),
          Text(
            'Live Chat with $botName',
            style: AppTextStyles.bodyMedium.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
              fontSize: ResponsiveHelper.value<double>(
                context: context,
                small: 12,
                medium: 13,
                large: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
