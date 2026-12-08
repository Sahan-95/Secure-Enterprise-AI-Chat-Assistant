import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/managers/service_locator.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../core/utils/routes/app_routes.dart';
import '../../blocs/ai_assistant/ai_assistant_bloc.dart';
import '../../blocs/ai_assistant/ai_assistant_event.dart';
import '../../blocs/ai_assistant/ai_assistant_state.dart';
import '../../blocs/recent_chats/recent_chats_bloc.dart';
import '../../blocs/recent_chats/recent_chats_event.dart';
import '../../blocs/recent_chats/recent_chats_state.dart';
import '../../blocs/voice_recording/voice_recording_bloc.dart';
import '../../blocs/voice_recording/voice_recording_event.dart';
import '../../blocs/voice_recording/voice_recording_state.dart';
import '../../widgets/app_bars/custom_app_bar.dart';
import '../../widgets/chat/chat_ai_disclaimer.dart';
import '../../widgets/chat/chat_input_bar.dart';
import '../../widgets/chat/chat_message_bubble.dart';
import '../../widgets/chat/chatting_with_pill.dart';
import '../../widgets/chat/token_limit_banner.dart';
import '../../widgets/indicator/typing_indicator.dart';
import '../../widgets/navigation/app_side_drawer.dart';

/// AI assistant chat screen.
///
/// Opens when the user taps a chatbot card from the chat list or when the
/// user starts a new chat from the side drawer. It establishes a WebSocket
/// connection for real-time messaging and displays the bot's welcome message
/// as the first message.
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({
    super.key,
    required this.botId,
    required this.botName,
    required this.serviceId,
    this.welcomeMessage,
  });

  /// Backend identifier of the selected bot.
  final String botId;

  /// Display name of the selected bot.
  final String botName;

  /// Identifier of the service that opened the chat list this bot belongs to.
  ///
  /// Used to navigate back to the chat list screen.
  final String serviceId;

  /// First message shown by the bot.
  final String? welcomeMessage;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void dispose() {
    _messageController.dispose();
    _messageFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Maximum number of iterative jumps before giving up. Each jump forces
  /// another batch of sliver items to build; 50 iterations is far more than
  /// needed for any realistic chat length.
  static const int _maxScrollIterations = 50;

  /// Scrolls to the very bottom of the message list.
  ///
  /// Uses an iterative approach that works reliably with [SliverList.builder]
  /// regardless of conversation length:
  ///
  /// 1. Jump to the current [ScrollPosition.maxScrollExtent] to force the
  ///    sliver to build and lay out items that were previously unbuilt.
  /// 2. In a post-frame callback, check if `maxScrollExtent` grew (meaning
  ///    more items were built). If so, jump again and repeat.
  /// 3. Once `maxScrollExtent` stabilizes, animate to it.
  ///
  /// A single jump is insufficient for long chats because each jump only
  /// builds items visible at the *estimated* extent — the estimate itself
  /// grows as more items are laid out. Iterating until the extent stops
  /// growing guarantees we reach the true bottom.
  void _scrollToBottom() {
    // Defer to the next frame so we never call jumpTo during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottomIterative(iteration: 0);
    });
  }

  void _scrollToBottomIterative({required int iteration}) {
    if (!_scrollController.hasClients) return;
    if (iteration >= _maxScrollIterations) return;

    final position = _scrollController.position;
    final currentExtent = position.maxScrollExtent;

    if (currentExtent <= 0) return;

    // Jump to the current estimated max extent to force more items to build.
    position.jumpTo(currentExtent);

    // After layout, check if the extent grew. If it did, iterate again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      final newExtent = _scrollController.position.maxScrollExtent;
      if (newExtent > currentExtent) {
        // More items were built — extent grew. Keep going.
        _scrollToBottomIterative(iteration: iteration + 1);
      } else {
        // Extent stabilized — animate to the true bottom.
        _scrollController.animateTo(
          newExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              getIt<AiAssistantBloc>()..add(const AiAssistantStarted()),
        ),
        BlocProvider(
          create: (_) =>
              getIt<RecentChatsBloc>()..add(const RecentChatsRequested()),
        ),
        BlocProvider(create: (_) => getIt<VoiceRecordingBloc>()),
      ],
      child: Builder(
        builder: (context) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: CustomAppBar(
              leading: CustomAppBarLeading.menu,
              onLeadingPressed: () => _scaffoldKey.currentState?.openDrawer(),
              showProfile: true,
              onProfilePressed: () {
                // TODO: Navigate to user profile screen.
              },
            ),
            key: _scaffoldKey,
            drawer: BlocBuilder<RecentChatsBloc, RecentChatsState>(
              builder: (context, state) {
                return AppSideDrawer(
                  recentSessions: state.sessions,
                  isLoading: state.status == RecentChatsStatus.loading,
                  errorMessage: state.errorMessage,
                  onNewChatTap: () {
                    context.read<AiAssistantBloc>().add(
                      const AiAssistantNewChatStarted(),
                    );
                  },
                  onRecentTap: (sessionId) {
                    Navigator.of(context).pop();
                    context.read<AiAssistantBloc>().add(
                      AiAssistantSessionSelected(sessionId),
                    );
                  },
                );
              },
            ),
            body: PopScope<Object?>(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop) {
                  context.go(AppRoutes.login);
                }
              },
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                behavior: HitTestBehavior.translucent,
                child: Column(
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        controller: _scrollController,
                        physics: const ClampingScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(child: _buildHeader(context)),
                          // BlocConsumer here (instead of BlocBuilder) so we
                          // can both rebuild the message list AND trigger a
                          // side-effect (auto-scroll) whenever the messages
                          // change or the typing indicator appears —
                          // including while the bot's reply is streaming in
                          // chunk by chunk.
                          BlocConsumer<AiAssistantBloc, AiAssistantState>(
                            listenWhen: (previous, current) =>
                                previous.messages.length !=
                                    current.messages.length ||
                                previous.messages != current.messages ||
                                previous.isAwaitingResponse !=
                                    current.isAwaitingResponse,
                            listener: (context, state) => _scrollToBottom(),
                            buildWhen: (previous, current) =>
                                previous.messages.length !=
                                    current.messages.length ||
                                previous.messages != current.messages ||
                                previous.isAwaitingResponse !=
                                    current.isAwaitingResponse,
                            builder: (context, state) {
                              // The typing indicator is appended as one
                              // extra item after the real messages, only
                              // while waiting for the first chunk of a new
                              // reply. It disappears automatically the
                              // instant streamed text starts arriving.
                              final showTypingIndicator =
                                  state.isAwaitingResponse;
                              final itemCount =
                                  state.messages.length +
                                  (showTypingIndicator ? 1 : 0);

                              return SliverPadding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppConstants.horizontalPadding(
                                    context,
                                  ),
                                ),
                                sliver: SliverList.builder(
                                  itemCount: itemCount,
                                  itemBuilder: (context, index) {
                                    if (index >= state.messages.length) {
                                      return const TypingIndicatorBubble();
                                    }
                                    return ChatMessageBubble(
                                      message: state.messages[index],
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: AppConstants.defaultVerticalSpacing(
                                context,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Token-limit-exceeded banner shown above the input bar
                    // when the backend returns a `token_limit_exceeded`
                    // error. While visible the input bar is disabled.
                    BlocBuilder<AiAssistantBloc, AiAssistantState>(
                      buildWhen: (previous, current) =>
                          previous.tokenLimitExceeded !=
                              current.tokenLimitExceeded ||
                          previous.retryingTokenStatus !=
                              current.retryingTokenStatus,
                      builder: (context, state) {
                        if (!state.tokenLimitExceeded) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: EdgeInsets.only(
                            top: AppConstants.smallVerticalSpacing(context),
                            bottom: 0,
                          ),
                          child: TokenLimitBanner(
                            onRetry: () => context
                                .read<AiAssistantBloc>()
                                .add(
                                  const AiAssistantRetryTokenStatusRequested(),
                                ),
                            isRetrying: state.retryingTokenStatus,
                          ),
                        );
                      },
                    ),
                    BlocConsumer<VoiceRecordingBloc, VoiceRecordingState>(
                      listenWhen: (previous, current) =>
                          previous.errorMessage != current.errorMessage &&
                          current.errorMessage != null,
                      listener: (context, state) {
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(state.errorMessage!),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      builder: (context, voiceState) {
                        final tokenLimitExceeded = context
                            .select<AiAssistantBloc, bool>(
                              (bloc) => bloc.state.tokenLimitExceeded,
                            );
                        return ChatInputBar(
                          controller: _messageController,
                          focusNode: _messageFocusNode,
                          voiceRecordingState: voiceState,
                          enabled: !tokenLimitExceeded,
                          onSend: (text) {
                            context.read<AiAssistantBloc>().add(
                              AiAssistantMessageSent(text),
                            );
                            _scrollToBottom();
                          },
                          onAttach: () {
                            // TODO: implement attachment picker.
                          },
                          onMic: () {
                            context.read<VoiceRecordingBloc>().add(
                              const VoiceRecordingStarted(),
                            );
                          },
                          onStopVoice: () {
                            context.read<VoiceRecordingBloc>().add(
                              const VoiceRecordingStopped(),
                            );
                          },
                          onCancelVoice: () {
                            context.read<VoiceRecordingBloc>().add(
                              const VoiceRecordingCancelled(),
                            );
                          },
                          onSendVoice: (filePath) {
                            // The voice recording BLoC has already finalized
                            // the on-device transcription by the time the
                            // user taps send (recognition runs in parallel
                            // with the recording and is stopped when the
                            // user taps the stop button). Forward the
                            // transcribed text as a normal user text
                            // message, then reset the recording flow.
                            final voiceState = context
                                .read<VoiceRecordingBloc>()
                                .state;
                            final transcribed =
                                voiceState.transcribedText?.trim() ?? '';

                            if (transcribed.isNotEmpty) {
                              context.read<AiAssistantBloc>().add(
                                AiAssistantMessageSent(transcribed),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    AppStrings.voiceTranscriptionEmpty,
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }

                            context.read<VoiceRecordingBloc>().add(
                              VoiceRecordingSent(filePath),
                            );
                            _scrollToBottom();
                          },
                        );
                      },
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        top: 0,
                        bottom: AppConstants.smallVerticalSpacing(context),
                      ),
                      child: Transform.translate(
                        offset: Offset(
                          0,
                          -AppConstants.defaultVerticalSpacing(context) * 1.2,
                        ),
                        child: const ChatAiDisclaimer(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.horizontalPadding(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
          _buildBotAvatar(context),
          SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
          Text(
            AppStrings.aiAssistantGreeting,
            style: AppTextStyles.headingMedium.copyWith(
              fontSize: ResponsiveHelper.value<double>(
                context: context,
                small: 16,
                medium: 18,
                large: 20,
              ),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.smallVerticalSpacing(context)),
          Text(
            AppStrings.aiAssistantSubtitle,
            style: AppTextStyles.bodyLarge.copyWith(
              fontSize: ResponsiveHelper.value<double>(
                context: context,
                small: 10,
                medium: 11,
                large: 12,
              ),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
          BlocBuilder<AiAssistantBloc, AiAssistantState>(
            buildWhen: (previous, current) =>
                previous.isConnected != current.isConnected,
            builder: (context, state) {
              return ChattingWithPill(
                botName: widget.botName,
                isConnected: state.isConnected,
              );
            },
          ),
          SizedBox(height: AppConstants.mediumVerticalSpacing(context)),
        ],
      ),
    );
  }

  Widget _buildBotAvatar(BuildContext context) {
    return Container(
      width: ResponsiveHelper.value<double>(
        context: context,
        small: 64,
        medium: 72,
        large: 80,
      ),
      height: ResponsiveHelper.value<double>(
        context: context,
        small: 64,
        medium: 72,
        large: 80,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Icon(
        Icons.smart_toy_outlined,
        color: AppColors.primary,
        size: ResponsiveHelper.value<double>(
          context: context,
          small: 32,
          medium: 36,
          large: 40,
        ),
      ),
    );
  }
}
