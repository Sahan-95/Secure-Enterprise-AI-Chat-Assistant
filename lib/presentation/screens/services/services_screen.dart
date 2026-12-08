import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/enums/service_status.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../core/utils/routes/app_routes.dart';
import '../../../domain/entities/service_entity.dart';
import '../../widgets/app_bars/custom_app_bar.dart';
import '../../widgets/cards/service_card.dart';

/// Screen that lists the AI services available to the logged-in user.
///
/// Each service is shown as a full-width card that embosses on press and
/// reflects its current [ServiceStatus] through color and a status chip.
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  static const List<ServiceEntity> _services = [
    ServiceEntity(
      id: 'conversational_assistant',
      name: 'Conversational Assistant',
      description:
          'Chat directly with our AI to get instant answers, brainstorm ideas, and manage your daily tasks with ease.',
      status: ServiceStatus.active,
      iconData: Icons.chat_bubble_outline,
      route: AppRoutes.chatList,
    ),
    ServiceEntity(
      id: 'configuration_guide_assistant',
      name: 'Configuration Guide Assistant',
      description:
          'An advanced chat experience tailored to your specific business rules, data sources, and custom configurations.',
      status: ServiceStatus.active,
      iconData: Icons.settings_outlined,
      route: AppRoutes.chatList,
    ),
    ServiceEntity(
      id: 'enterprise_analytics',
      name: 'Enterprise Analytics',
      description:
          'Deep dive into your AI performance with advanced reporting and data visualization tools.',
      status: ServiceStatus.stopped,
      iconData: Icons.bar_chart_outlined,
    ),
  ];

  void _onServiceTapped(ServiceEntity service) {
    if (service.route != null) {
      context.go(AppRoutes.chatListWithServiceId(service.id));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Launching ${service.name}...'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppConstants.horizontalPadding(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: AppConstants.defaultVerticalSpacing(context),
                  ),
                  _buildTitleHeader(),
                  SizedBox(
                    height: AppConstants.mediumVerticalSpacing(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppConstants.horizontalPadding(context),
                    ),
                    sliver: SliverList.separated(
                      itemCount: _services.length,
                      separatorBuilder: (context, index) => SizedBox(
                        height: AppConstants.defaultVerticalSpacing(context),
                      ),
                      itemBuilder: (context, index) {
                        final service = _services[index];
                        return ServiceCard(
                          service: service,
                          onTap: () => _onServiceTapped(service),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: AppConstants.defaultVerticalSpacing(context),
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

  Widget _buildTitleHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 6,
          height: ResponsiveHelper.value<double>(
            context: context,
            small: 40,
            medium: 44,
            large: 48,
          ),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        SizedBox(width: AppConstants.defaultHorizontalGap(context)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.availableServicesTitle,
                style: AppTextStyles.headingLarge.copyWith(
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 18,
                    medium: 20,
                    large: 22,
                  ),
                ),
              ),
              Text(
                AppStrings.availableServicesSubtitle,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 10,
                    medium: 12,
                    large: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
