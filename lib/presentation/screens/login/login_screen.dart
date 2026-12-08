import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/managers/service_locator.dart';
import '../../../core/utils/constants/app_assets.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/constants/app_text_styles.dart';
import '../../../core/utils/helpers/responsive_helper.dart';
import '../../../core/utils/routes/app_routes.dart';
import '../../blocs/login/login_bloc.dart';
import '../../blocs/login/login_event.dart';
import '../../blocs/login/login_state.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/dialogs/account_not_found_dialog.dart';
import '../../widgets/dialogs/otp_verification_dialog.dart';
import '../../widgets/inputs/app_text_field.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LoginBloc>(),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Kick off the background fetch of the server public key as soon as the
    // login screen is reached so it is available before any subsequent API
    // call that depends on it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<LoginBloc>().add(const LoginStarted());
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onContinuePressed() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<LoginBloc>().add(const LoginSubmitted());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<LoginBloc, LoginState>(
          listenWhen: (previous, current) =>
              !previous.showOtpDialog && current.showOtpDialog,
          listener: (context, state) {
            if (state.successMessage != null) {
              OtpVerificationDialog.show(
                context,
                message: state.successMessage!,
                bloc: context.read<LoginBloc>(),
                onVerify: (code) {
                  context.read<LoginBloc>().add(LoginOtpVerified(code));
                },
                onResend: () {
                  context.read<LoginBloc>().add(const LoginSubmitted());
                },
              );
            }
          },
        ),
        BlocListener<LoginBloc, LoginState>(
          listenWhen: (previous, current) =>
              !previous.isOtpVerified && current.isOtpVerified,
          listener: (context, state) {
            // Dismiss the OTP dialog before navigating so it does not remain
            // in the route history.
            Navigator.of(context).pop();
            // Navigate directly to the default AI assistant.
            context.go(
              AppRoutes.aiAssistantWithArgs(
                botId: AppStrings.defaultAssistantId,
                botName: AppStrings.defaultAssistantName,
                serviceId: AppStrings.defaultAssistantServiceId,
                welcomeMessage: AppStrings.defaultAssistantWelcomeMessage,
              ),
            );
          },
        ),
        BlocListener<LoginBloc, LoginState>(
          listenWhen: (previous, current) =>
              !previous.showAccountNotFoundDialog &&
              current.showAccountNotFoundDialog,
          listener: (context, state) {
            AccountNotFoundDialog.show(
              context,
              onTryAgain: () {
                context.read<LoginBloc>().add(
                  const LoginAccountNotFoundDialogDismissed(),
                );
              },
              onContactSupport: () {
                // TODO: Navigate to support screen or open support URL.
              },
            );
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                      maxWidth: AppConstants.maxContentWidth,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.horizontalPadding(context),
                          vertical: AppConstants.defaultVerticalSpacing(
                            context,
                          ),
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              height: AppConstants.extraLargeVerticalSpacing(
                                context,
                              ),
                            ),
                            _buildLogo(),
                            SizedBox(
                              height: AppConstants.extraLargeVerticalSpacing(
                                context,
                              ),
                            ),
                            _buildLoginCard(),
                            const Spacer(),
                            // _buildStatusIndicator(),
                            SizedBox(
                              height: AppConstants.defaultVerticalSpacing(
                                context,
                              ),
                            ),
                            _buildPoweredBy(),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Image.asset(
      AppAssets.logo,
      width: ResponsiveHelper.value<double>(
        context: context,
        small: 160,
        medium: 180,
        large: 200,
      ),
      fit: BoxFit.contain,
    );
  }

  Widget _buildLoginCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.defaultRadius),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(
          AppConstants.defaultVerticalSpacing(context) * 1.5,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.welcome,
                style: AppTextStyles.headingLarge.copyWith(
                  fontSize: ResponsiveHelper.value<double>(
                    context: context,
                    small: 32,
                    medium: 36,
                    large: 40,
                  ),
                ),
              ),
              SizedBox(height: AppConstants.smallVerticalSpacing(context)),
              Text(
                AppStrings.signInToContinue,
                style: AppTextStyles.bodyLarge,
                textAlign: TextAlign.center,
              ),
              SizedBox(
                height: AppConstants.largeVerticalSpacing(context) * 1.2,
              ),
              AppTextField(
                controller: _emailController,
                labelText: AppStrings.emailAddress,
                hintText: AppStrings.emailHint,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                prefixIcon: Icon(
                  Icons.mail_outline,
                  color: AppColors.textSecondary,
                  size: ResponsiveHelper.value<double>(
                    context: context,
                    small: 20,
                    medium: 22,
                    large: 24,
                  ),
                ),
                validator: _validateEmail,
                onChanged: (value) {
                  context.read<LoginBloc>().add(LoginEmailChanged(value));
                },
                onSubmitted: (_) => _onContinuePressed(),
              ),
              SizedBox(height: AppConstants.largeVerticalSpacing(context)),
              BlocBuilder<LoginBloc, LoginState>(
                builder: (context, state) {
                  return PrimaryButton(
                    label: AppStrings.continueButton,
                    isLoading: state.isLoading,
                    icon: const Icon(
                      Icons.arrow_forward,
                      color: AppColors.surface,
                      size: 20,
                    ),
                    onPressed: _onContinuePressed,
                  );
                },
              ),
              SizedBox(height: AppConstants.largeVerticalSpacing(context)),
              const Divider(color: AppColors.border, height: 1),
              SizedBox(height: AppConstants.defaultVerticalSpacing(context)),
              _buildFooterLinks(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooterLinks() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // TODO: Re-enable when access request flow is implemented.
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.center,
        //   children: [
        //     Text(
        //       AppStrings.dontHaveAccount,
        //       style: AppTextStyles.bodyMedium,
        //     ),
        //     const SizedBox(width: 4),
        //     TextButton(
        //       onPressed: () {
        //         // TODO: Navigate to access request screen.
        //       },
        //       style: TextButton.styleFrom(
        //         foregroundColor: AppColors.link,
        //         padding: EdgeInsets.zero,
        //         minimumSize: Size.zero,
        //         tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        //       ),
        //       child: Text(
        //         AppStrings.getAccess,
        //         style: AppTextStyles.linkMedium,
        //       ),
        //     ),
        //   ],
        // ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildTextLink(
              label: AppStrings.privacyPolicy,
              onTap: () {
                // TODO: Navigate to privacy policy screen.
              },
            ),
            SizedBox(width: AppConstants.defaultHorizontalGap(context)),
            _buildTextLink(
              label: AppStrings.termsOfService,
              onTap: () {
                // TODO: Navigate to terms of service screen.
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPoweredBy() {
    final fontSize = ResponsiveHelper.value<double>(
      context: context,
      small: 9,
      medium: 10,
      large: 11,
    );

    return Center(
      child: RichText(
        text: TextSpan(
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textTertiary,
            fontSize: fontSize,
            height: 1.3,
          ),
          children: const [
            TextSpan(text: 'Powered by '),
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

  Widget _buildTextLink({required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildStatusIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: AppConstants.smallHorizontalGap(context)),
        Text(AppStrings.systemsOperational, style: AppTextStyles.caption),
      ],
    );
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }

    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null;
  }
}
