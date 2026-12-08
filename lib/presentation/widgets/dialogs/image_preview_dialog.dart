import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';

/// A full-screen modal dialog that previews an image hosted at [imageUrl].
///
/// The dialog renders the image centered with a semi-transparent dark
/// backdrop, a close (✕) button in the top-right corner, and pinch-to-zoom
/// support. It follows the same theming conventions (colors, fonts, spacing)
/// used across the rest of the app.
class ImagePreviewDialog extends StatelessWidget {
  const ImagePreviewDialog({super.key, required this.imageUrl});

  /// The remote URL of the image to preview.
  final String imageUrl;

  /// Shows the dialog as a full-screen, dismissible overlay.
  static Future<void> show(BuildContext context, {required String imageUrl}) {
    return showDialog<void>(
      context: context,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.85),
      barrierDismissible: true,
      builder: (_) => ImagePreviewDialog(imageUrl: imageUrl),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: Stack(
        children: [
          // Tappable backdrop that dismisses the dialog.
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: const SizedBox.expand(),
            ),
          ),

          // Centered image content.
          Center(
            child: Padding(
              padding: EdgeInsets.all(AppConstants.horizontalPadding(context)),
              child: _buildImage(context),
            ),
          ),

          // Close (✕) button in the top-right corner.
          Positioned(
            top:
                MediaQuery.paddingOf(context).top +
                AppConstants.defaultVerticalSpacing(context),
            right: AppConstants.horizontalPadding(context),
            child: _buildCloseButton(context),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // Image
  // ------------------------------------------------------------------

  Widget _buildImage(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.defaultRadius),
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 5.0,
        child: Image.network(
          imageUrl,
          fit: BoxFit.contain,
          width: ResponsiveHelper.width(context),
          height: ResponsiveHelper.height(context) * 0.7,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildLoading(context);
          },
          errorBuilder: (context, error, stackTrace) {
            return _buildError(context);
          },
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return SizedBox(
      width: ResponsiveHelper.width(context) * 0.6,
      height: ResponsiveHelper.height(context) * 0.4,
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Container(
      width: ResponsiveHelper.width(context) * 0.8,
      padding: EdgeInsets.all(AppConstants.defaultHorizontalGap(context)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.defaultRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            color: AppColors.textTertiary,
            size: 48,
          ),
          SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
          Text(
            'Failed to load image',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              fontSize: ResponsiveHelper.value<double>(
                context: context,
                small: 13,
                medium: 14,
                large: 15,
              ),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // Close button
  // ------------------------------------------------------------------

  Widget _buildCloseButton(BuildContext context) {
    return Material(
      color: AppColors.textPrimary.withValues(alpha: 0.6),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.close, color: AppColors.surface, size: 24),
        tooltip: 'Close',
      ),
    );
  }
}
