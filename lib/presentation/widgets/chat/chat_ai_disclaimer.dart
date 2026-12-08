import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';

/// A small disclaimer label shown below the chat input bar.
///
/// Displays "Conversations are managed by an AI Agent\nPowered by IAMISMO"
/// where "IAMISMO" is a tappable link.
class ChatAiDisclaimer extends StatelessWidget {
  const ChatAiDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    final fontSize = ResponsiveHelper.value<double>(
      context: context,
      small: 9,
      medium: 10,
      large: 11,
    );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.horizontalPadding(context),
      ),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textTertiary,
            fontSize: fontSize,
            height: 1.3,
          ),
          children: const [
            TextSpan(text: '${AppStrings.aiDisclaimerPrefix}'),
            TextSpan(
              text: AppStrings.aiDisclaimerBrand,
              style: TextStyle(
                color: AppColors.link,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.link,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
