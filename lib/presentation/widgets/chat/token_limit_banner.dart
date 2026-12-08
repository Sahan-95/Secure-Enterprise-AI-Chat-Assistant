import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';

/// Banner shown above the chat input bar when the backend returns a
/// `token_limit_exceeded` error.
///
/// Displays a user-friendly message explaining that the company's allocated
/// AI credits have been used up and that the user should contact their
/// administrator. While this banner is visible the chat input bar is
/// disabled and no messages (text or voice) can be sent.
class TokenLimitBanner extends StatelessWidget {
  const TokenLimitBanner({
    super.key,
    required this.onRetry,
    required this.isRetrying,
  });

  /// Called when the user taps the Retry button.
  final VoidCallback onRetry;

  /// When `true` the Retry button is disabled and shows a loading spinner
  /// instead of the refresh icon.
  final bool isRetrying;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppConstants.horizontalPadding(context),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.defaultHorizontalGap(context),
        vertical: AppConstants.defaultVerticalSpacing(context),
      ),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.error,
                size: 22,
              ),
              SizedBox(width: AppConstants.defaultHorizontalGap(context)),
              Expanded(
                child: Text(
                  AppStrings.tokenLimitExceededMessage,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          _RetryButton(
            onPressed: isRetrying ? null : onRetry,
            isRetrying: isRetrying,
          ),
        ],
      ),
    );
  }
}

/// Small retry button shown beneath the message in [TokenLimitBanner].
///
/// Tapping it will eventually re-attempt the chat connection, but for now
/// the handler is a placeholder (`TODO`).
class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.onPressed, required this.isRetrying});

  final VoidCallback? onPressed;
  final bool isRetrying;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.smallHorizontalGap(context),
            vertical: AppConstants.smallVerticalSpacing(context) * 0.5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isRetrying)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.error,
                  ),
                )
              else
                Icon(
                  Icons.refresh_rounded,
                  color: AppColors.error,
                  size: 18,
                ),
              SizedBox(width: AppConstants.smallHorizontalGap(context)),
              Text(
                'Retry',
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.error,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
