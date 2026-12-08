abstract final class AppStrings {
  AppStrings._();

  // Login Screen
  static const String welcome = 'Welcome';
  static const String signInToContinue = 'Sign in to continue';
  static const String emailAddress = 'Email Address';
  static const String emailHint = 'name@company.com';
  static const String continueButton = 'Continue';
  static const String dontHaveAccount = "Don't have an account?";
  static const String getAccess = 'Get Access';
  static const String privacyPolicy = 'Privacy Policy';
  static const String termsOfService = 'Terms of Service';
  static const String systemsOperational = 'Systems Operational';

  // OTP Verification Dialog
  static const String verifyYourEmail = 'Verify Your Email';
  static const String verify = 'Verify';
  static const String resendCode = 'Resend Code';
  static const String secureVerification = 'Secure end-to-end verification';
  static const String invalidOtpMessage = 'Please enter the correct OTP';

  // Account Not Found Dialog
  static const String accountNotFoundTitle = 'Account Not Found';
  static const String accountNotFoundMessage =
      'No account found with this email. Please check the address or contact your administrator.';
  static const String tryAgain = 'Try Again';
  static const String needHelpContactSupport = 'Need help? Contact support';

  // Services Screen
  static const String availableServicesTitle = 'Available Services';
  static const String availableServicesSubtitle =
      'Choose a service to get started';

  // Chat List Screen
  static const String conversationalAssistantsTitle =
      'Conversational Assistants';
  static const String conversationalAssistantsSubtitle =
      'Manage your Conversational Assistants.';
  static const String configurationAssistantsTitle = 'Configuration Assistants';
  static const String configurationAssistantsSubtitle =
      'Manage your Configuration Assistants.';

  // AI Assistant Screen
  static const String aiAssistantGreeting = 'Hello! How can I help you today?';
  static const String aiAssistantSubtitle =
      "I'm your corporate AI agent, ready to assist with questions, documents, and tasks.";
  static const String aiAssistantDisclaimer =
      'AI-generated responses may not always be accurate. Please verify important information.';
  static const String aiAssistantInputHint = 'Type a message...';
  static const String aiDisclaimerPrefix =
      'Conversations are managed by an AI Agent\nPowered by ';
  static const String aiDisclaimerBrand = 'IAMISMO';

  // Voice Recording
  static const String voiceRecordingLabel = 'Recording...';
  static const String voiceRecordedLabel = 'Recorded voice';
  static const String voiceRecordingPermissionDenied =
      'Microphone permission was denied. Please enable it in Settings to record voice messages.';
  static const String voiceRecordingFailed =
      'Could not start recording. Please try again.';
  static const String voiceRecordingStopFailed =
      'Could not stop recording. Please try again.';

  // Voice transcription (on-device speech-to-text)
  static const String voiceTranscriptionEmpty =
      'Could not transcribe the recording. Please try speaking more clearly.';
  static const String voiceTranscriptionUnavailable =
      'Speech recognition is not available on this device.';
  static const String voiceTranscriptionPermissionDenied =
      'Speech recognition permission was denied. Enable it in Settings to transcribe voice messages.';
  static const String voiceTranscriptionFailed =
      'Transcription failed. Please try again.';

  // Default Assistant (post-login landing)
  static const String defaultAssistantId = 'configuration_guide_assistant';
  static const String defaultAssistantName = 'Corporate Chat';
  static const String defaultAssistantServiceId =
      'configuration_guide_assistant';
  static const String defaultAssistantWelcomeMessage =
      'Welcome! I am your Corporate Chat assistant. How can I help you today?';

  // Side Drawer
  static const String drawerImages = 'Images';
  static const String drawerDocuments = 'Documents';
  static const String drawerLibrary = 'Library';
  static const String drawerMore = 'More';
  static const String drawerRecents = 'RECENTS';
  static const String drawerNewChat = 'New Chat';
  static const String drawerNoRecentChats = 'There is no chat to display';

  // Token limit exceeded
  static const String tokenLimitExceededMessage =
      "AI chat is currently paused because your company's allocated credits have been used up. Please contact your administrator.";
}
