import 'package:flutter/material.dart';

import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../blocs/voice_recording/voice_recording_state.dart';
import 'voice_wave_animation.dart';

/// Bottom input bar for the AI assistant chat screen.
///
/// Includes attachment, text field, mic and send actions. The layout
/// automatically switches from a single row to a column when the text field
/// needs more than one line, keeping the action buttons on a bottom row.
///
/// In addition to the text-entry layout, the bar supports two voice-related
/// visual states driven by [voiceRecordingState]:
/// - [VoiceRecordingStatus.recording] — the attach button and text field are
///   replaced by a cancel button, a running timer, a voice-wave animation,
///   and a stop button.
/// - [VoiceRecordingStatus.recorded] — the text field is replaced by a
///   recorded-file summary and a send button is shown on the right.
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    super.key,
    this.controller,
    this.focusNode,
    this.onSend,
    this.onAttach,
    this.onMic,
    this.onSendVoice,
    this.onCancelVoice,
    this.onStopVoice,
    this.voiceRecordingState = const VoiceRecordingState(),
    this.hintText = AppStrings.aiAssistantInputHint,
    this.enabled = true,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSend;
  final VoidCallback? onAttach;
  final VoidCallback? onMic;

  /// Called when the user taps the send button on a recorded clip. The
  /// absolute file path is supplied by [voiceRecordingState.filePath].
  final ValueChanged<String>? onSendVoice;

  /// Called when the user taps the cancel (✕) button while recording or
  /// while a recording is being reviewed.
  final VoidCallback? onCancelVoice;

  /// Called when the user taps the stop button while recording.
  final VoidCallback? onStopVoice;

  /// Current state of the voice-recording flow.
  final VoiceRecordingState voiceRecordingState;

  final String hintText;

  /// When `false` the text field and all action buttons are disabled
  /// (taps are ignored and the visual opacity is reduced).
  ///
  /// Used by the AI assistant screen to block chat interactions while the
  /// `token_limit_exceeded` banner is visible.
  final bool enabled;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  late final TextEditingController _fallbackController;
  late final FocusNode _fallbackFocusNode;

  TextEditingController get _effectiveController =>
      widget.controller ?? _fallbackController;

  FocusNode get _effectiveFocusNode => widget.focusNode ?? _fallbackFocusNode;

  /// Whether the text field has expanded beyond a single line.
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _fallbackController = TextEditingController();
    _fallbackFocusNode = FocusNode();
    _effectiveController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_onTextChanged);
    _fallbackController.dispose();
    _fallbackFocusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleSend() {
    final text = _effectiveController.text.trim();
    if (text.isNotEmpty) {
      widget.onSend?.call(text);
      _effectiveController.clear();
    }
  }

  void _onExpandedChanged(bool value) {
    if (_isExpanded != value) {
      setState(() => _isExpanded = value);
    }
  }

  /// Measures the current text against the single-row text field width and
  /// returns whether the text wraps to more than one line.
  bool _shouldExpand({
    required double maxWidth,
    required double buttonSize,
    required double horizontalGap,
    required TextStyle textStyle,
  }) {
    final availableTextFieldWidth =
        maxWidth - (buttonSize * 3) - (horizontalGap * 3);

    if (availableTextFieldWidth <= 0) {
      return false;
    }

    final text = _effectiveController.text;
    final painter = TextPainter(
      text: TextSpan(text: text.isEmpty ? ' ' : text, style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: availableTextFieldWidth);

    final isMultiline = painter.height > painter.preferredLineHeight * 1.1;
    painter.dispose();
    return isMultiline;
  }

  @override
  Widget build(BuildContext context) {
    final buttonSize = ResponsiveHelper.value<double>(
      context: context,
      small: 30,
      medium: 34,
      large: 38,
    );
    final horizontalGap = AppConstants.smallHorizontalGap(context);
    final textStyle = AppTextStyles.bodyLarge.copyWith(
      color: AppColors.textPrimary,
      fontSize: ResponsiveHelper.value<double>(
        context: context,
        small: 14,
        medium: 15,
        large: 16,
      ),
    );

    final recordingStatus = widget.voiceRecordingState.status;
    final isEnabled = widget.enabled;

    return IgnorePointer(
      ignoring: !isEnabled,
      child: AnimatedOpacity(
        opacity: isEnabled ? 1.0 : 0.45,
        duration: const Duration(milliseconds: 250),
        child: SafeArea(
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: AppConstants.horizontalPadding(context),
          vertical: AppConstants.defaultVerticalSpacing(context),
        ),
        padding: EdgeInsets.all(AppConstants.defaultHorizontalGap(context)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.buttonRadius),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: switch (recordingStatus) {
          VoiceRecordingStatus.recording =>
            _buildRecordingLayout(context, textStyle),
          VoiceRecordingStatus.recorded =>
            _buildRecordedLayout(context, textStyle),
          _ => LayoutBuilder(
              builder: (context, constraints) {
                final shouldExpand = _shouldExpand(
                  maxWidth: constraints.maxWidth,
                  buttonSize: buttonSize,
                  horizontalGap: horizontalGap,
                  textStyle: textStyle,
                );
                // Schedule the state update after the current build to avoid
                // calling setState during build.
                if (_isExpanded != shouldExpand) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _onExpandedChanged(shouldExpand);
                  });
                }

                return _ChatInputLayout(
                  isExpanded: _isExpanded,
                  textField: _buildTextField(context, textStyle),
                  attachButton: _buildAttachButton(context),
                  micButton: _buildMicButton(context),
                  sendButton: _buildSendButton(context),
                  horizontalGap: horizontalGap,
                );
              },
            ),
        },
      ),
    ),
      ),
    );
  }

  // -- Voice recording layouts -------------------------------------------

  /// Layout shown while a recording is in progress:
  /// `✕ | timer | wave animation | stop`.
  Widget _buildRecordingLayout(BuildContext context, TextStyle textStyle) {
    final horizontalGap = AppConstants.smallHorizontalGap(context);

    return Row(
      children: [
        _buildCancelButton(context),
        SizedBox(width: horizontalGap),
        Text(
          widget.voiceRecordingState.formattedElapsed,
          style: AppTextStyles.labelLarge.copyWith(
            color: AppColors.textPrimary,
            fontSize: ResponsiveHelper.value<double>(
              context: context,
              small: 13,
              medium: 14,
              large: 15,
            ),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        SizedBox(width: horizontalGap),
        Expanded(
          child: VoiceWaveAnimation(
            active: true,
            color: AppColors.primary,
          ),
        ),
        SizedBox(width: horizontalGap),
        _buildStopButton(context),
      ],
    );
  }

  /// Layout shown after a recording is stopped, while the user reviews it:
  /// `✕ | file info | send`.
  Widget _buildRecordedLayout(BuildContext context, TextStyle textStyle) {
    final horizontalGap = AppConstants.smallHorizontalGap(context);
    final iconSize = ResponsiveHelper.value<double>(
      context: context,
      small: 18,
      medium: 20,
      large: 22,
    );

    return Row(
      children: [
        _buildCancelButton(context),
        SizedBox(width: horizontalGap),
        Icon(
          Icons.audio_file,
          color: AppColors.primary,
          size: iconSize,
        ),
        SizedBox(width: horizontalGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.voiceRecordedLabel,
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
              Text(
                widget.voiceRecordingState.formattedElapsed,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 11,
                    medium: 12,
                    large: 13,
                  ),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: horizontalGap),
        _buildSendVoiceButton(context),
      ],
    );
  }

  Widget _buildCancelButton(BuildContext context) {
    return _buildCircularButton(
      context: context,
      icon: Icons.close,
      iconColor: AppColors.surface,
      backgroundColor: AppColors.error,
      onTap: widget.onCancelVoice,
      size: _smallCircularButtonSize(context),
      iconSize: ResponsiveHelper.value<double>(
        context: context,
        small: 14,
        medium: 16,
        large: 18,
      ),
    );
  }

  /// Smaller circular button size used for the cancel (✕) action so it does
  /// not visually dominate the recording and recorded layouts.
  double _smallCircularButtonSize(BuildContext context) {
    return ResponsiveHelper.value<double>(
      context: context,
      small: 24,
      medium: 28,
      large: 32,
    );
  }

  Widget _buildStopButton(BuildContext context) {
    return _buildCircularButton(
      context: context,
      icon: Icons.stop,
      iconColor: AppColors.surface,
      backgroundColor: AppColors.primary,
      onTap: widget.onStopVoice,
    );
  }

  Widget _buildSendVoiceButton(BuildContext context) {
    return _buildCircularButton(
      context: context,
      icon: Icons.send,
      iconColor: AppColors.surface,
      backgroundColor: AppColors.primary,
      onTap: () {
        final path = widget.voiceRecordingState.filePath;
        if (path != null && path.isNotEmpty) {
          widget.onSendVoice?.call(path);
        }
      },
    );
  }

  Widget _buildTextField(BuildContext context, TextStyle textStyle) {
    return TextField(
      controller: _effectiveController,
      focusNode: _effectiveFocusNode,
      enabled: widget.enabled,
      minLines: 1,
      maxLines: 6,
      textInputAction: TextInputAction.newline,
      keyboardType: TextInputType.multiline,
      style: textStyle,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: textStyle.copyWith(color: AppColors.textHint),
        filled: false,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(
          vertical: AppConstants.smallVerticalSpacing(context),
          horizontal: AppConstants.smallHorizontalGap(context),
        ),
      ),
    );
  }

  Widget _buildAttachButton(BuildContext context) {
    return _buildCircularButton(
      context: context,
      icon: Icons.add,
      iconColor: AppColors.textSecondary,
      backgroundColor: AppColors.surface,
      onTap: widget.onAttach,
    );
  }

  Widget _buildMicButton(BuildContext context) {
    return _buildCircularButton(
      context: context,
      icon: Icons.mic,
      iconColor: AppColors.textSecondary,
      backgroundColor: AppColors.surface,
      onTap: widget.onMic,
    );
  }

  Widget _buildSendButton(BuildContext context) {
    final isEmpty = _effectiveController.text.trim().isEmpty;
    return _buildCircularButton(
      context: context,
      icon: Icons.send,
      iconColor: isEmpty ? AppColors.textHint : AppColors.surface,
      backgroundColor: isEmpty ? AppColors.background : AppColors.primary,
      onTap: isEmpty ? null : _handleSend,
    );
  }

  Widget _buildCircularButton({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    required VoidCallback? onTap,
    double? size,
    double? iconSize,
  }) {
    final buttonSize = size ??
        ResponsiveHelper.value<double>(
          context: context,
          small: 30,
          medium: 34,
          large: 38,
        );
    final effectiveIconSize = iconSize ??
        ResponsiveHelper.value<double>(
          context: context,
          small: 18,
          medium: 20,
          large: 22,
        );

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(AppConstants.smallRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
        child: Container(
          width: buttonSize,
          height: buttonSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.smallRadius),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: effectiveIconSize,
          ),
        ),
      ),
    );
  }
}

/// Layout delegate that switches between a single row and a column based on
/// whether the entered text fits within the single-row text field width.
class _ChatInputLayout extends StatelessWidget {
  const _ChatInputLayout({
    required this.isExpanded,
    required this.textField,
    required this.attachButton,
    required this.micButton,
    required this.sendButton,
    required this.horizontalGap,
  });

  final bool isExpanded;
  final Widget textField;
  final Widget attachButton;
  final Widget micButton;
  final Widget sendButton;

  /// Horizontal gap between inline items.
  final double horizontalGap;

  @override
  Widget build(BuildContext context) {
    final actionRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        micButton,
        SizedBox(width: horizontalGap),
        sendButton,
      ],
    );

    // The text field always lives inside the same persistent [Row], wrapped in
    // a keyed [Expanded]. Keeping it in a stable position in the widget tree
    // means Flutter reuses the same element across layout transitions, so the
    // [FocusNode] never detaches and the keyboard stays open while the user
    // keeps typing. Only the action buttons relocate between the inline row
    // and the bottom row.
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (!isExpanded) ...[
                attachButton,
                SizedBox(width: horizontalGap),
              ],
              Expanded(
                key: const ValueKey('chat_input_text_field'),
                child: textField,
              ),
              if (!isExpanded) ...[
                SizedBox(width: horizontalGap),
                actionRow,
              ],
            ],
          ),
          if (isExpanded) ...[
            SizedBox(height: horizontalGap),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                attachButton,
                actionRow,
              ],
            ),
          ],
        ],
      ),
    );
  }
}
