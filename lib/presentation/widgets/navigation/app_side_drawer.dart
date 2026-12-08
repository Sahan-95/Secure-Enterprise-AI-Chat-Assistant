import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/constants/app_assets.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../domain/entities/chatbot_session_entity.dart';
import '../../blocs/recent_chats/recent_chats_bloc.dart';
import '../../blocs/recent_chats/recent_chats_event.dart';
import '../buttons/primary_button.dart';

/// A side drawer that occupies 2/3 of the screen width and matches the
/// IAOMISMO design system.
///
/// The drawer is divided into:
/// - A header row with the logo and a search icon.
/// - Primary navigation items (Images, Documents, Library, More).
/// - A "Recents" section with the user's recent chatbot sessions.
/// - A sticky bottom "New Chat" button.
class AppSideDrawer extends StatefulWidget {
  const AppSideDrawer({
    super.key,
    this.onImagesTap,
    this.onDocumentsTap,
    this.onLibraryTap,
    this.onMoreTap,
    this.onRecentTap,
    this.onNewChatTap,
    this.onSearchTap,
    this.recentSessions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  /// Called when the Images item is tapped.
  final VoidCallback? onImagesTap;

  /// Called when the Documents item is tapped.
  final VoidCallback? onDocumentsTap;

  /// Called when the Library item is tapped.
  final VoidCallback? onLibraryTap;

  /// Called when the More item is tapped.
  final VoidCallback? onMoreTap;

  /// Called when a recent session is tapped, receiving its session id.
  final ValueChanged<String>? onRecentTap;

  /// Called when the New Chat button is tapped.
  final VoidCallback? onNewChatTap;

  /// Called when the search icon in the header is tapped.
  final VoidCallback? onSearchTap;

  /// List of recent chat sessions shown under the Recents section.
  final List<ChatbotSessionEntity> recentSessions;

  /// Whether the recent sessions are currently being loaded.
  final bool isLoading;

  /// Optional error message to display when loading recent sessions fails.
  final String? errorMessage;

  @override
  State<AppSideDrawer> createState() => _AppSideDrawerState();
}

class _AppSideDrawerState extends State<AppSideDrawer> {
  @override
  void initState() {
    super.initState();
    _requestRefresh();
  }

  void _requestRefresh() {
    context.read<RecentChatsBloc>().add(const RecentChatsRequested());
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = ResponsiveHelper.width(context);
    final drawerWidth = screenWidth * (2 / 3);

    return SizedBox(
      width: drawerWidth,
      child: Drawer(
        backgroundColor: AppColors.surface,
        elevation: 0,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              Divider(
                color: AppColors.border,
                height: 1,
                thickness: 1,
              ),
              Expanded(
                child: CustomScrollView(
                  physics: const ClampingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildNavigationItems(context),
                    ),
                    SliverToBoxAdapter(
                      child: _buildRecentsSection(context),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: AppConstants.defaultVerticalSpacing(context),
                      ),
                    ),
                  ],
                ),
              ),
              _buildNewChatButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.horizontalPadding(context),
        vertical: AppConstants.defaultVerticalSpacing(context),
      ),
      child: Row(
        children: [
          Expanded(
            child: Image.asset(
              AppAssets.logo,
              height: ResponsiveHelper.value<double>(
                context: context,
                small: 28,
                medium: 32,
                large: 36,
              ),
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
            ),
          ),
          IconButton(
            onPressed: widget.onSearchTap,
            icon: Icon(
              Icons.search,
              color: AppColors.textSecondary,
              size: ResponsiveHelper.value<double>(
                context: context,
                small: 24,
                medium: 26,
                large: 28,
              ),
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationItems(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DrawerNavigationItem(
          icon: Icons.image_outlined,
          label: AppStrings.drawerImages,
          onTap: widget.onImagesTap,
        ),
        _DrawerNavigationItem(
          icon: Icons.description_outlined,
          label: AppStrings.drawerDocuments,
          onTap: widget.onDocumentsTap,
        ),
        _DrawerNavigationItem(
          icon: Icons.local_library_outlined,
          label: AppStrings.drawerLibrary,
          onTap: widget.onLibraryTap,
        ),
        _DrawerNavigationItem(
          icon: Icons.more_horiz,
          label: AppStrings.drawerMore,
          onTap: widget.onMoreTap,
        ),
      ],
    );
  }

  Widget _buildRecentsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: AppConstants.horizontalPadding(context),
            top: AppConstants.mediumVerticalSpacing(context),
            bottom: AppConstants.smallVerticalSpacing(context),
          ),
          child: Text(
            AppStrings.drawerRecents,
            style: AppTextStyles.caption.copyWith(
              fontSize: ResponsiveHelper.value<double>(
                context: context,
                small: 10,
                medium: 11,
                large: 12,
              ),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ),
        if (widget.isLoading && widget.recentSessions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (widget.errorMessage != null && widget.recentSessions.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.horizontalPadding(context),
              vertical: AppConstants.smallVerticalSpacing(context),
            ),
            child: Text(
              widget.errorMessage!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.error,
              ),
            ),
          )
        else if (widget.recentSessions.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.horizontalPadding(context),
              vertical: AppConstants.smallVerticalSpacing(context),
            ),
            child: Text(
              AppStrings.drawerNoRecentChats,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          ...widget.recentSessions.map(
            (session) => _DrawerRecentItem(
              title: (session.firstMessagePreview != null &&
                      session.firstMessagePreview!.isNotEmpty)
                  ? session.firstMessagePreview!
                  : 'Chat session',
              onTap: () => widget.onRecentTap?.call(session.id),
            ),
          ),
      ],
    );
  }

  Widget _buildNewChatButton(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(AppConstants.horizontalPadding(context)),
      child: PrimaryButton(
        label: AppStrings.drawerNewChat,
        onPressed: widget.onNewChatTap,
        height: ResponsiveHelper.value<double>(
          context: context,
          small: 48,
          medium: 52,
          large: 56,
        ),
        icon: Icon(
          Icons.chat_bubble_outline,
          color: AppColors.surface,
          size: ResponsiveHelper.value<double>(
            context: context,
            small: 18,
            medium: 20,
            large: 22,
          ),
        ),
      ),
    );
  }
}

/// A single primary navigation row inside the drawer.
class _DrawerNavigationItem extends StatelessWidget {
  const _DrawerNavigationItem({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.horizontalPadding(context),
          vertical: AppConstants.defaultVerticalSpacing(context) * 0.85,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppColors.textSecondary,
              size: ResponsiveHelper.value<double>(
                context: context,
                small: 22,
                medium: 24,
                large: 26,
              ),
            ),
            SizedBox(width: AppConstants.defaultHorizontalGap(context)),
            Text(
              label,
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textPrimary,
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

/// A single recent chat row inside the drawer.
class _DrawerRecentItem extends StatelessWidget {
  const _DrawerRecentItem({
    required this.title,
    this.onTap,
  });

  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.horizontalPadding(context),
          vertical: AppConstants.defaultVerticalSpacing(context) * 0.75,
        ),
        child: Row(
          children: [
            Icon(
              Icons.chat_bubble_outline,
              color: AppColors.textSecondary,
              size: ResponsiveHelper.value<double>(
                context: context,
                small: 20,
                medium: 22,
                large: 24,
              ),
            ),
            SizedBox(width: AppConstants.defaultHorizontalGap(context)),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 13,
                    medium: 14,
                    large: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
