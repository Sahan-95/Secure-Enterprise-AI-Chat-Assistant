import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/managers/service_locator.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/enums/bot_type.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../core/utils/routes/app_routes.dart';
import '../../../domain/entities/chat_assistant_entity.dart';
import '../../blocs/chat_list/chat_list_bloc.dart';
import '../../blocs/chat_list/chat_list_event.dart';
import '../../blocs/chat_list/chat_list_state.dart';
import '../../widgets/app_bars/custom_app_bar.dart';
import '../../widgets/cards/chat_assistant_card.dart';

/// Screen that lists the conversational assistants available for a service.
///
/// [serviceId] identifies the service the user launched this screen from
/// (e.g. conversational assistant vs configuration guide). The assistants are
/// loaded from the `/chatbots` API filtered by the corresponding [BotType].
class ChatListScreen extends StatelessWidget {
  const ChatListScreen({
    super.key,
    required this.serviceId,
  });

  /// The id of the service that opened this chat list.
  final String serviceId;

  static const String _configurationGuideAssistantId =
      'configuration_guide_assistant';

  /// Maps the incoming [serviceId] to the [BotType] used to query the API.
  BotType get _botType => serviceId == _configurationGuideAssistantId
      ? BotType.configuration
      : BotType.conversational;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      lazy: false,
      create: (_) => getIt<ChatListBloc>()
        ..add(ChatListRequested(_botType)),
      child: _ChatListView(
        serviceId: serviceId,
        isConfiguration: _botType == BotType.configuration,
      ),
    );
  }
}

class _ChatListView extends StatelessWidget {
  const _ChatListView({
    required this.serviceId,
    required this.isConfiguration,
  });

  /// The id of the service that opened this chat list. Forwarded to the AI
  /// assistant screen so it can navigate back here.
  final String serviceId;
  final bool isConfiguration;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        // Services screen is temporarily bypassed; the chat list is now the
        // landing screen after login, so show the menu icon instead of back.
        // onLeadingPressed: () => context.go(AppRoutes.services),
        onLeadingPressed: () {
          // TODO: Open the side menu / drawer.
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Menu is not available yet.')),
          );
        },
      ),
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
                  _buildTitleHeader(context),
                  SizedBox(
                    height: AppConstants.mediumVerticalSpacing(context),
                  ),
                ],
              ),
            ),
            Expanded(child: _ChatListBody(serviceId: serviceId)),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleHeader(BuildContext context) {
    final title = isConfiguration
        ? AppStrings.configurationAssistantsTitle
        : AppStrings.conversationalAssistantsTitle;
    final subtitle = isConfiguration
        ? AppStrings.configurationAssistantsSubtitle
        : AppStrings.conversationalAssistantsSubtitle;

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
                title,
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
                subtitle,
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

/// Renders the list body based on the current [ChatListState].
class _ChatListBody extends StatelessWidget {
  const _ChatListBody({required this.serviceId});

  final String serviceId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatListBloc, ChatListState>(
      builder: (context, state) {
        return switch (state.status) {
          ChatListStatus.initial || ChatListStatus.loading =>
            const _LoadingView(),
          ChatListStatus.success => state.assistants.isEmpty
              ? const _EmptyView()
              : _AssistantsList(
                  assistants: state.assistants,
                  serviceId: serviceId,
                ),
          ChatListStatus.failure => _ErrorView(message: state.errorMessage),
        };
      },
    );
  }
}

class _AssistantsList extends StatelessWidget {
  const _AssistantsList({
    required this.assistants,
    required this.serviceId,
  });

  final List<ChatAssistantEntity> assistants;
  final String serviceId;

  void _onAssistantTapped(BuildContext context, ChatAssistantEntity assistant) {
    context.go(
      AppRoutes.aiAssistantWithArgs(
        botId: assistant.id,
        botName: assistant.name,
        serviceId: serviceId,
        welcomeMessage: assistant.welcomeMessage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.horizontalPadding(context),
          ),
          sliver: SliverList.separated(
            itemCount: assistants.length,
            separatorBuilder: (context, index) => SizedBox(
              height: AppConstants.defaultVerticalSpacing(context),
            ),
            itemBuilder: (context, index) {
              final assistant = assistants[index];
              return ChatAssistantCard(
                assistant: assistant,
                onTap: () => _onAssistantTapped(context, assistant),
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
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.horizontalPadding(context),
        ),
        child: Text(
          'No assistants available.',
          style: AppTextStyles.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.horizontalPadding(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message ?? 'Something went wrong.',
              style: AppTextStyles.bodyLarge,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
            TextButton(
              onPressed: () {
                final botType = context.read<ChatListBloc>().state.botType;
                if (botType != null) {
                  context.read<ChatListBloc>().add(ChatListRefreshed(botType));
                }
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
