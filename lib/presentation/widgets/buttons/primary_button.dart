import 'package:flutter/material.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_text_styles.dart';

/// A reusable primary action button with the brand orange background.
///
/// This button is used for main CTAs across the app, such as "Continue",
/// "Sign In", "Submit", etc.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width,
    this.height = 56.0,
    this.borderRadius = AppConstants.buttonRadius,
  });

  /// The text displayed on the button.
  final String label;

  /// Called when the button is tapped.
  final VoidCallback? onPressed;

  /// Whether to show a loading indicator instead of the label.
  final bool isLoading;

  /// Optional icon displayed after the label.
  final Widget? icon;

  /// Optional fixed width. Defaults to expanding to fill available width.
  final double? width;

  /// The height of the button.
  final double height;

  /// The border radius of the button.
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
          disabledForegroundColor: AppColors.surface.withValues(alpha: 0.8),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.defaultHorizontalGap(context) * 1.5,
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.surface),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.buttonLarge,
                  ),
                  if (icon != null) ...[
                    SizedBox(width: AppConstants.smallHorizontalGap(context)),
                    icon!,
                  ],
                ],
              ),
      ),
    );
  }
}
