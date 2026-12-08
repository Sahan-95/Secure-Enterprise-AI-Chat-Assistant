import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_assets.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/helpers/responsive_helper.dart';

/// The type of leading icon shown by [CustomAppBar].
enum CustomAppBarLeading { menu, back }

/// A reusable app bar used across the main screens of the app.
///
/// Shows either a hamburger menu (for the home screen) or a back button
/// (for inner screens) on the left, the centered logo, and an optional
/// profile avatar on the right.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    this.leading = CustomAppBarLeading.menu,
    this.onLeadingPressed,
    this.onProfilePressed,
    this.showProfile = true,
    this.profileImageUrl,
  });

  /// The type of leading icon to display.
  final CustomAppBarLeading leading;

  /// Called when the leading icon (menu or back) is tapped.
  ///
  /// When [leading] is [CustomAppBarLeading.back] and this is null, the
  /// navigator pops the current route by default.
  final VoidCallback? onLeadingPressed;

  /// Called when the profile avatar is tapped.
  final VoidCallback? onProfilePressed;

  /// Whether to show the profile avatar.
  final bool showProfile;

  /// Optional network image URL for the profile avatar.
  ///
  /// When null or empty, a default person icon is shown.
  final String? profileImageUrl;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      title: Image.asset(
        AppAssets.logo,
        height: ResponsiveHelper.value<double>(
          context: context,
          small: 28,
          medium: 32,
          large: 36,
        ),
        fit: BoxFit.contain,
      ),
      leading: IconButton(
        onPressed: onLeadingPressed ?? _defaultLeadingAction(context),
        icon: Icon(
          leading == CustomAppBarLeading.back ? Icons.arrow_back : Icons.menu,
          color: AppColors.primary,
          size: ResponsiveHelper.value<double>(
            context: context,
            small: 26,
            medium: 28,
            large: 30,
          ),
        ),
      ),
      actions: [
        if (showProfile)
          Padding(
            padding: EdgeInsets.only(
              right: AppConstants.horizontalPadding(context),
            ),
            child: GestureDetector(
              onTap: onProfilePressed,
              child: CircleAvatar(
                radius: ResponsiveHelper.value<double>(
                  context: context,
                  small: 18,
                  medium: 20,
                  large: 22,
                ),
                backgroundColor: AppColors.border,
                backgroundImage: _profileImage,
                child: _profileImage == null
                    ? Icon(
                        Icons.person_outline,
                        color: AppColors.textSecondary,
                        size: ResponsiveHelper.value<double>(
                          context: context,
                          small: 20,
                          medium: 22,
                          large: 24,
                        ),
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }

  VoidCallback? _defaultLeadingAction(BuildContext context) {
    if (leading == CustomAppBarLeading.back) {
      return () => Navigator.maybePop(context);
    }
    return null;
  }

  ImageProvider? get _profileImage {
    final url = profileImageUrl;
    if (url != null && url.isNotEmpty) {
      return NetworkImage(url);
    }
    return null;
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
