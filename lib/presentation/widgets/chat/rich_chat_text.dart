import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/link_detector.dart';
import '../../../core/utils/helpers/responsive_helper.dart';

/// A rich-text widget that renders [text] with detected URLs styled as bold,
/// colored, and tappable links.
///
/// Non-link portions use the standard chat bubble text style. Link portions
/// use a bold weight and the app's link color (or [AppColors.surface] when
/// [isFromUser] is `true`, so links remain readable on the orange user bubble).
///
/// This widget is designed to replace the plain [Text] widget inside
/// [ChatMessageBubble] for bot messages.
class RichChatText extends StatelessWidget {
  const RichChatText({
    super.key,
    required this.text,
    this.isFromUser = false,
    this.onLinkTap,
  });

  /// The raw message text that may contain URLs.
  final String text;

  /// Whether this message was sent by the current user.
  ///
  /// Controls the link color: [AppColors.surface] for user bubbles (orange
  /// background), [AppColors.link] for bot bubbles (white background).
  final bool isFromUser;

  /// Called when the user taps a detected link.
  ///
  /// The callback receives the full URL string. If `null`, links are not
  /// tappable but still rendered with the link style.
  final ValueChanged<String>? onLinkTap;

  @override
  Widget build(BuildContext context) {
    final links = LinkDetector.detectLinks(text);

    // Fast path: no links — render as plain text.
    if (links.isEmpty) {
      return Text(text, style: _baseStyle(context));
    }

    return RichText(
      text: TextSpan(
        style: _baseStyle(context),
        children: _buildSpans(context, links),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Style
  // ------------------------------------------------------------------

  TextStyle _baseStyle(BuildContext context) {
    return AppTextStyles.bodyLarge.copyWith(
      color: isFromUser ? AppColors.surface : AppColors.textPrimary,
      fontSize: ResponsiveHelper.value<double>(
        context: context,
        small: 14,
        medium: 15,
        large: 16,
      ),
    );
  }

  TextStyle _linkStyle(BuildContext context) {
    return _baseStyle(context).copyWith(
      color: isFromUser ? AppColors.surface : AppColors.link,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: isFromUser
          ? AppColors.surface.withValues(alpha: 0.7)
          : AppColors.link,
    );
  }

  // ------------------------------------------------------------------
  // Span building
  // ------------------------------------------------------------------

  /// Splits [text] into alternating normal-text and link [InlineSpan]s.
  List<InlineSpan> _buildSpans(BuildContext context, List<DetectedLink> links) {
    final spans = <InlineSpan>[];
    int cursor = 0;

    for (final link in links) {
      // Normal text before this link.
      if (link.startIndex > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, link.startIndex)));
      }

      // The link itself.
      final displayUrl = text.substring(link.startIndex, link.endIndex);
      spans.add(
        TextSpan(
          text: displayUrl,
          style: _linkStyle(context),
          recognizer: TapGestureRecognizer()
            ..onTap = () => onLinkTap?.call(link.url),
        ),
      );

      cursor = link.endIndex;
    }

    // Remaining text after the last link.
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return spans;
  }
}
