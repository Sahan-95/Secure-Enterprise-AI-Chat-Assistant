import 'package:equatable/equatable.dart';

sealed class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the login screen is first built.
///
/// Triggers a background fetch of the server public key so it is available
/// before any subsequent API call that depends on it.
class LoginStarted extends LoginEvent {
  const LoginStarted();
}

class LoginEmailChanged extends LoginEvent {
  const LoginEmailChanged(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

class LoginSubmitted extends LoginEvent {
  const LoginSubmitted();
}

class LoginOtpCodeChanged extends LoginEvent {
  const LoginOtpCodeChanged(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

class LoginOtpVerified extends LoginEvent {
  const LoginOtpVerified(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

class LoginOtpDialogDismissed extends LoginEvent {
  const LoginOtpDialogDismissed();
}

class LoginAccountNotFoundDialogDismissed extends LoginEvent {
  const LoginAccountNotFoundDialogDismissed();
}
