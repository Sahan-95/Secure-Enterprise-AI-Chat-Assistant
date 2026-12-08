import 'package:equatable/equatable.dart';

class LoginState extends Equatable {
  const LoginState({
    this.email = '',
    this.otpCode = '',
    this.isLoading = false,
    this.isOtpVerificationLoading = false,
    this.isSuccess = false,
    this.isOtpVerified = false,
    this.showOtpDialog = false,
    this.showAccountNotFoundDialog = false,
    this.isServerPublicKeyLoading = false,
    this.isServerPublicKeyReady = false,
    this.isClientKeyPairLoading = false,
    this.isClientKeyPairReady = false,
    this.errorMessage,
    this.successMessage,
  });

  final String email;
  final String otpCode;
  final bool isLoading;
  final bool isOtpVerificationLoading;
  final bool isSuccess;
  final bool isOtpVerified;
  final bool showOtpDialog;
  final bool showAccountNotFoundDialog;

  /// True while the server public key is being fetched in the background.
  final bool isServerPublicKeyLoading;

  /// True once the server public key is available for cryptographic use.
  final bool isServerPublicKeyReady;

  /// True while the ephemeral client RSA keypair is being generated in a
  /// background isolate.
  final bool isClientKeyPairLoading;

  /// True once the ephemeral client keypair is available in memory.
  final bool isClientKeyPairReady;

  final String? errorMessage;
  final String? successMessage;

  LoginState copyWith({
    String? email,
    String? otpCode,
    bool? isLoading,
    bool? isOtpVerificationLoading,
    bool? isSuccess,
    bool? isOtpVerified,
    bool? showOtpDialog,
    bool? showAccountNotFoundDialog,
    bool? isServerPublicKeyLoading,
    bool? isServerPublicKeyReady,
    bool? isClientKeyPairLoading,
    bool? isClientKeyPairReady,
    String? errorMessage,
    String? successMessage,
  }) {
    return LoginState(
      email: email ?? this.email,
      otpCode: otpCode ?? this.otpCode,
      isLoading: isLoading ?? this.isLoading,
      isOtpVerificationLoading:
          isOtpVerificationLoading ?? this.isOtpVerificationLoading,
      isSuccess: isSuccess ?? this.isSuccess,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      showOtpDialog: showOtpDialog ?? this.showOtpDialog,
      showAccountNotFoundDialog:
          showAccountNotFoundDialog ?? this.showAccountNotFoundDialog,
      isServerPublicKeyLoading:
          isServerPublicKeyLoading ?? this.isServerPublicKeyLoading,
      isServerPublicKeyReady:
          isServerPublicKeyReady ?? this.isServerPublicKeyReady,
      isClientKeyPairLoading:
          isClientKeyPairLoading ?? this.isClientKeyPairLoading,
      isClientKeyPairReady:
          isClientKeyPairReady ?? this.isClientKeyPairReady,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        email,
        otpCode,
        isLoading,
        isOtpVerificationLoading,
        isSuccess,
        isOtpVerified,
        showOtpDialog,
        showAccountNotFoundDialog,
        isServerPublicKeyLoading,
        isServerPublicKeyReady,
        isClientKeyPairLoading,
        isClientKeyPairReady,
        errorMessage,
        successMessage,
      ];
}
