import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/helpers/link_detector.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../domain/entities/chat_message_entity.dart';
import '../dialogs/image_preview_dialog.dart';
import 'chat_attachment_card.dart';
import 'rich_chat_text.dart';

/// A chat bubble for either the user or the bot.
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({super.key, required this.message});

  final ChatMessageEntity message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: AppConstants.defaultVerticalSpacing(context),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: message.isFromUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!message.isFromUser) ...[
            _buildAvatar(context, isUser: false),
            SizedBox(width: AppConstants.smallHorizontalGap(context)),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: ResponsiveHelper.width(context) * 0.72,
            ),
            child: Container(
              padding: EdgeInsets.all(
                AppConstants.defaultHorizontalGap(context),
              ),
              decoration: BoxDecoration(
                color: message.isFromUser
                    ? AppColors.primary
                    : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(AppConstants.defaultRadius),
                  topRight: const Radius.circular(AppConstants.defaultRadius),
                  bottomLeft: Radius.circular(
                    message.isFromUser ? AppConstants.defaultRadius : 4,
                  ),
                  bottomRight: Radius.circular(
                    message.isFromUser ? 4 : AppConstants.defaultRadius,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichChatText(
                    text: message.text,
                    isFromUser: message.isFromUser,
                    onLinkTap: (url) => _onLinkTap(context, url),
                  ),
                  if (message.attachment != null) ...[
                    SizedBox(
                      height: AppConstants.defaultVerticalSpacing(context),
                    ),
                    ChatAttachmentCard(attachment: message.attachment!),
                  ],
                ],
              ),
            ),
          ),
          if (message.isFromUser) ...[
            SizedBox(width: AppConstants.smallHorizontalGap(context)),
            _buildAvatar(context, isUser: true),
          ],
        ],
      ),
    );
  }

  /// Handles a tap on a detected link.
  ///
  /// Image links open the [ImagePreviewDialog]; everything else opens in the
  /// device's default browser.
  Future<void> _onLinkTap(BuildContext context, String url) async {
    final category = LinkDetector.categorize(url);

    if (category == LinkCategory.image) {
      await ImagePreviewDialog.show(context, imageUrl: url);
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    final canLaunchUrl = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!canLaunchUrl && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open this link.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildAvatar(BuildContext context, {required bool isUser}) {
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
        color: isUser ? AppColors.primary : AppColors.primaryLight,
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
      ),
      child: Icon(
        isUser ? Icons.person : Icons.smart_toy_outlined,
        color: isUser ? AppColors.surface : AppColors.primary,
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
