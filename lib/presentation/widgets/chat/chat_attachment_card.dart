import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../domain/entities/chat_message_entity.dart';

/// A compact card that displays a file attachment inside a chat bubble.
class ChatAttachmentCard extends StatelessWidget {
  const ChatAttachmentCard({
    super.key,
    required this.attachment,
    this.onTap,
  });

  final MessageAttachmentEntity attachment;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(AppConstants.defaultHorizontalGap(context)),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppConstants.smallRadius),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: ResponsiveHelper.value<double>(
                context: context,
                small: 36,
                medium: 40,
                large: 44,
              ),
              height: ResponsiveHelper.value<double>(
                context: context,
                small: 36,
                medium: 40,
                large: 44,
              ),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(AppConstants.smallRadius),
              ),
              child: Icon(
                Icons.picture_as_pdf,
                color: AppColors.error,
                size: ResponsiveHelper.value<double>(
                  context: context,
                  small: 20,
                  medium: 22,
                  large: 24,
                ),
              ),
            ),
            SizedBox(width: AppConstants.defaultHorizontalGap(context)),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    attachment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: ResponsiveHelper.value<double>(
                        context: context,
                        small: 12,
                        medium: 13,
                        large: 14,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: AppConstants.smallVerticalSpacing(context) * 0.5,
                  ),
                  Text(
                    '${attachment.extension.toUpperCase()} • ${attachment.size}',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: ResponsiveHelper.value<double>(
                        context: context,
                        small: 10,
                        medium: 11,
                        large: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
