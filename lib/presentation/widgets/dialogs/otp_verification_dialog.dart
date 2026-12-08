import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../blocs/login/login_bloc.dart';
import '../../blocs/login/login_event.dart';
import '../../blocs/login/login_state.dart';
import '../buttons/primary_button.dart';
import '../inputs/otp_input_field.dart';

/// A modal dialog that prompts the user to enter the OTP sent to their email.
///
/// The dialog is non-dismissible and blocks background interaction. When a
/// [LoginBloc] is available in the widget tree, the dialog reacts to its
/// state: it shows the loading spinner while verification is in flight,
/// displays the latest [LoginState.errorMessage] below the OTP boxes, and
/// clears the boxes when the server rejects the submitted code.
class OtpVerificationDialog extends StatefulWidget {
  const OtpVerificationDialog({
    super.key,
    required this.message,
    this.onVerify,
    this.onResend,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Message displayed below the title
  final String message;

  /// Called when the user taps Verify with a complete OTP code.
  final ValueChanged<String>? onVerify;

  /// Called when the user taps Resend Code.
  final VoidCallback? onResend;

  /// Whether the verify request is in progress.
  final bool isLoading;

  /// Error message to display below the OTP input.
  final String? errorMessage;

  /// Shows the dialog as a non-dismissible overlay.
  ///
  /// [bloc] should be the [LoginBloc] instance driving the OTP flow so the
  /// dialog can react to its state (loading, error, cleared input). When
  /// omitted, the dialog falls back to its static constructor values.
  static Future<void> show(
    BuildContext context, {
    required String message,
    LoginBloc? bloc,
    ValueChanged<String>? onVerify,
    VoidCallback? onResend,
    bool isLoading = false,
    String? errorMessage,
  }) {
    final dialog = OtpVerificationDialog(
      message: message,
      onVerify: onVerify,
      onResend: onResend,
      isLoading: isLoading,
      errorMessage: errorMessage,
    );

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => bloc == null
          ? dialog
          : BlocProvider<LoginBloc>.value(
              value: bloc,
              child: dialog,
            ),
    );
  }

  @override
  State<OtpVerificationDialog> createState() => _OtpVerificationDialogState();
}

class _OtpVerificationDialogState extends State<OtpVerificationDialog> {
  final GlobalKey<OtpInputFieldState> _otpKey = GlobalKey<OtpInputFieldState>();
  String _otpCode = '';
  String? _previousError;

  void _onOtpChanged(String code) {
    setState(() {
      _otpCode = code;
    });
    // Notify the bloc of the new code. The bloc keeps the previous error
    // visible while the input is empty (e.g. right after a rejection clears
    // the boxes) and only clears it once the user types a new digit.
    context.read<LoginBloc>().add(LoginOtpCodeChanged(code));
  }

  void _onVerifyPressed() {
    if (_otpCode.length == 6) {
      widget.onVerify?.call(_otpCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoginBloc, LoginState>(
      buildWhen: (previous, current) =>
          previous.isOtpVerificationLoading != current.isOtpVerificationLoading ||
          previous.errorMessage != current.errorMessage ||
          previous.isOtpVerified != current.isOtpVerified,
      builder: (context, state) {
        // Prefer live bloc state when available so the dialog reflects the
        // latest verification result (loading, error, cleared input). Fall back
        // to the static constructor values for callers that don't provide a
        // LoginBloc.
        final isLoading = state.isOtpVerificationLoading;
        final errorMessage = state.errorMessage;
        final isRejected =
            state.isOtpVerified == false && errorMessage != null;

        // Clear the OTP boxes once when a server rejection arrives so the user
        // can re-enter the code, and reset the tracked error so we don't clear
        // again on every rebuild.
        if (isRejected && _previousError != errorMessage) {
          _previousError = errorMessage;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _otpKey.currentState?.clear();
          });
        } else if (!isRejected) {
          _previousError = null;
        }

        return GestureDetector(
          onTap: () => _hideKeyboard(context),
          behavior: HitTestBehavior.translucent,
          child: Dialog(
            backgroundColor: AppColors.surface,
            insetPadding: EdgeInsets.symmetric(
              horizontal: AppConstants.horizontalPadding(context),
              vertical: AppConstants.horizontalPadding(context),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.defaultRadius),
              side: const BorderSide(color: AppColors.inputBorder),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 360,
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildIcon(),
                      const SizedBox(height: 16),
                      Text(
                        AppStrings.verifyYourEmail,
                        style: AppTextStyles.headingLarge.copyWith(
                          fontSize: ResponsiveHelper.value<double>(
                            context: context,
                            small: 20,
                            medium: 22,
                            large: 24,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.message,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontSize: ResponsiveHelper.value<double>(
                            context: context,
                            small: 13,
                            medium: 14,
                            large: 15,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      OtpInputField(
                        key: _otpKey,
                        length: 6,
                        onChanged: _onOtpChanged,
                      ),
                      if (errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          errorMessage,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.error,
                            fontSize: ResponsiveHelper.value<double>(
                              context: context,
                              small: 12,
                              medium: 13,
                              large: 14,
                            ),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: AppStrings.verify,
                        height: 48,
                        isLoading: isLoading,
                        onPressed: _otpCode.length == 6 && !isLoading
                            ? _onVerifyPressed
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: widget.onResend,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          AppStrings.resendCode,
                          style: AppTextStyles.linkMedium.copyWith(
                            fontSize: ResponsiveHelper.value<double>(
                              context: context,
                              small: 14,
                              medium: 15,
                              large: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSecurityFooter(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _hideKeyboard(BuildContext context) {
    final currentFocus = FocusScope.of(context);
    if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
      currentFocus.unfocus();
    }
  }

  Widget _buildIcon() {
    final iconSize = ResponsiveHelper.value<double>(
      context: context,
      small: 22,
      medium: 24,
      large: 26,
    );

    return Container(
      width: ResponsiveHelper.value<double>(
        context: context,
        small: 48,
        medium: 52,
        large: 56,
      ),
      height: ResponsiveHelper.value<double>(
        context: context,
        small: 48,
        medium: 52,
        large: 56,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          Icons.mail_outline,
          color: AppColors.primary,
          size: iconSize,
        ),
      ),
    );
  }

  Widget _buildSecurityFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppConstants.smallRadius),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline,
            color: AppColors.textSecondary,
            size: ResponsiveHelper.value<double>(
              context: context,
              small: 13,
              medium: 14,
              large: 15,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            AppStrings.secureVerification,
            style: AppTextStyles.bodyMedium.copyWith(
              fontSize: ResponsiveHelper.value<double>(
                context: context,
                small: 12,
                medium: 13,
                large: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
