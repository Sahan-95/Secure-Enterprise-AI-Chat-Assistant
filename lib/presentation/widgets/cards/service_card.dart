import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/enums/service_status.dart';
import '../../../core/utils/extensions/service_status_extension.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../domain/entities/service_entity.dart';

/// A tappable card that displays an available AI service.
///
/// The card uses a clean white surface with a rounded icon container,
/// an outlined status chip, and a full-width orange launch button.
/// When tapped, it slightly embosses (scales down and back up) to give
/// tactile feedback.
class ServiceCard extends StatefulWidget {
  const ServiceCard({
    super.key,
    required this.service,
    this.onTap,
  });

  /// The service to display.
  final ServiceEntity service;

  /// Called when the card is tapped and the service is launchable.
  final VoidCallback? onTap;

  @override
  State<ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<ServiceCard>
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
    if (!widget.service.status.isLaunchable) return;

    await _controller.forward();
    await _controller.reverse();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.service.status;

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
              Text(
                widget.service.name,
                style: AppTextStyles.headingMedium.copyWith(
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 16,
                    medium: 18,
                    large: 20,
                  ),
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              SizedBox(height: AppConstants.smallVerticalSpacing(context)),
              Text(
                widget.service.description,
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
              _buildLaunchButton(status),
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
        color: status.iconBackgroundColor,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
      ),
      child: Icon(
        widget.service.iconData ?? Icons.chat_bubble_outline,
        color: status.iconColor,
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

  Widget _buildLaunchButton(ServiceStatus status) {
    final isLaunchable = status.isLaunchable;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLaunchable ? widget.onTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
          foregroundColor: AppColors.surface,
          disabledForegroundColor: AppColors.surface.withValues(alpha: 0.7),
          elevation: 0,
          padding: EdgeInsets.symmetric(
            vertical: ResponsiveHelper.value<double>(
              context: context,
              small: 12,
              medium: 14,
              large: 16,
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.buttonRadius),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.rocket_outlined,
              size: ResponsiveHelper.value<double>(
                context: context,
                small: 18,
                medium: 20,
                large: 22,
              ),
            ),
            SizedBox(width: AppConstants.smallHorizontalGap(context)),
            Text(
              'Launch Service',
              style: AppTextStyles.buttonLarge.copyWith(
                fontSize: ResponsiveHelper.value<double>(
                  context: context,
                  small: 14,
                  medium: 15,
                  large: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
