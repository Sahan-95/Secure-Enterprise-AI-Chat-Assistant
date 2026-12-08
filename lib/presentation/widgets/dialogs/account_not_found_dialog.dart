import 'package:flutter/material.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../buttons/primary_button.dart';

/// A non-dismissible modal dialog shown when the entered email
/// does not match any registered account.
class AccountNotFoundDialog extends StatelessWidget {
  const AccountNotFoundDialog({
    super.key,
    this.onTryAgain,
    this.onContactSupport,
  });

  /// Called when the user taps the primary Try Again button.
  final VoidCallback? onTryAgain;

  /// Called when the user taps the contact support link.
  final VoidCallback? onContactSupport;

  /// Shows the dialog as a non-dismissible overlay.
  static Future<void> show(
    BuildContext context, {
    VoidCallback? onTryAgain,
    VoidCallback? onContactSupport,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AccountNotFoundDialog(
          onTryAgain: onTryAgain,
          onContactSupport: onContactSupport,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppConstants.horizontalPadding(context),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.defaultRadius),
        side: const BorderSide(color: AppColors.inputBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIcon(context),
              const SizedBox(height: 16),
              Text(
                AppStrings.accountNotFoundTitle,
                style: AppTextStyles.headingLarge.copyWith(
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 20,
                    medium: 22,
                    large: 24,
                  ),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.accountNotFoundMessage,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 13,
                    medium: 14,
                    large: 15,
                  ),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: AppStrings.tryAgain,
                height: 48,
                onPressed: () {
                  Navigator.of(context).pop();
                  onTryAgain?.call();
                },
              ),
              const SizedBox(height: 16),
              _buildSupportFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(BuildContext context) {
    final iconSize = ResponsiveHelper.value<double>(
      context: context,
      small: 22,
      medium: 24,
      large: 26,
    );

    return Container(
      width: ResponsiveHelper.value<double>(
        context: context,
        small: 48,
        medium: 52,
        large: 56,
      ),
      height: ResponsiveHelper.value<double>(
        context: context,
        small: 48,
        medium: 52,
        large: 56,
      ),
      decoration: const BoxDecoration(
        color: AppColors.errorLight,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          Icons.error_outline,
          color: AppColors.error,
          size: iconSize,
        ),
      ),
    );
  }

  Widget _buildSupportFooter(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline,
            color: AppColors.textSecondary,
            size: ResponsiveHelper.value<double>(
              context: context,
              small: 13,
              medium: 14,
              large: 15,
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onContactSupport,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              AppStrings.needHelpContactSupport,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: ResponsiveHelper.value<double>(
                  context: context,
                  small: 12,
                  medium: 13,
                  large: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
