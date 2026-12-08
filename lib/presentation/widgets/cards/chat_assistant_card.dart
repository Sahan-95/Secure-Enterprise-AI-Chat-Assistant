import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/enums/service_status.dart';
import '../../../core/utils/extensions/service_status_extension.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../domain/entities/chat_assistant_entity.dart';

/// A tappable card that displays a conversational assistant on the chat list.
///
/// The card shows the assistant icon, status chip, name with a type label,
/// the last message preview, and a manage link.
class ChatAssistantCard extends StatefulWidget {
  const ChatAssistantCard({
    super.key,
    required this.assistant,
    this.onTap,
  });

  /// The assistant to display.
  final ChatAssistantEntity assistant;

  /// Called when the card is tapped.
  final VoidCallback? onTap;

  @override
  State<ChatAssistantCard> createState() => _ChatAssistantCardState();
}

class _ChatAssistantCardState extends State<ChatAssistantCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    await _controller.forward();
    await _controller.reverse();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.assistant.status;

    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(scale: _scaleAnimation.value, child: child);
        },
        child: Container(
          padding: EdgeInsets.all(
            AppConstants.defaultVerticalSpacing(context) * 1.2,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.defaultRadius),
            border: Border.all(color: AppColors.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildIcon(status),
                  _buildStatusChip(status),
                ],
              ),
              SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      widget.assistant.name,
                      style: AppTextStyles.headingMedium.copyWith(
                        fontSize: ResponsiveHelper.value<double>(
                          context: context,
                          small: 13,
                          medium: 14,
                          large: 15,
                        ),
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ),
                  SizedBox(width: AppConstants.smallHorizontalGap(context)),
                  _buildTypeLabel(),
                ],
              ),
              SizedBox(height: AppConstants.smallVerticalSpacing(context)),
              Text(
                widget.assistant.lastMessage,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 10,
                    medium: 11,
                    large: 13,
                  ),
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
              _buildManageLink(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(ServiceStatus status) {
    return Container(
      width: ResponsiveHelper.value<double>(
        context: context,
        small: 36,
        medium: 40,
        large: 46,
      ),
      height: ResponsiveHelper.value<double>(
        context: context,
        small: 36,
        medium: 40,
        large: 46,
      ),
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
      ),
      child: Icon(
        widget.assistant.iconData ?? Icons.chat_bubble_outline,
        color: AppColors.textSecondary,
        size: ResponsiveHelper.value<double>(
          context: context,
          small: 20,
          medium: 22,
          large: 24,
        ),
      ),
    );
  }

  Widget _buildStatusChip(ServiceStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: status.chipBackgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.cardBorderColor, width: 1),
      ),
      child: Text(
        status.label,
        style: AppTextStyles.bodyMedium.copyWith(
          color: status.chipForegroundColor,
          fontWeight: FontWeight.w600,
          fontSize: ResponsiveHelper.value<double>(
            context: context,
            small: 10,
            medium: 12,
            large: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildTypeLabel() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        widget.assistant.typeLabel,
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: ResponsiveHelper.value<double>(
            context: context,
            small: 9,
            medium: 10,
            large: 11,
          ),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildManageLink() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Manage',
          style: AppTextStyles.linkMedium.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            fontSize: ResponsiveHelper.value<double>(
              context: context,
              small: 13,
              medium: 14,
              large: 15,
            ),
          ),
        ),
        SizedBox(width: AppConstants.smallHorizontalGap(context)),
        Icon(
          Icons.arrow_forward,
          color: AppColors.primary,
          size: ResponsiveHelper.value<double>(
            context: context,
            small: 16,
            medium: 18,
            large: 20,
          ),
        ),
      ],
    );
  }
}
