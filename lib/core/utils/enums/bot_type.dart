/// The type of chatbot to fetch from the `/chatbots` endpoint.
///
/// The backend exposes these bot types:
/// - [conversational] → `conversational_assistant_bot`
/// - [configuration] → `configured_assistant_bot`
/// - [corporate] → `corporate_chat_assistant_bot`
/// - [setupGuide] → `setup_guide_assistant_bot`
///
/// Each value exposes the [queryParam] string expected by the API so the
/// UI layer never needs to know about the raw backend value.
enum BotType {
  /// Conversational assistant bot.
  conversational('conversational_assistant_bot'),

  /// Configuration guide assistant bot.
  configuration('configured_assistant_bot'),

  /// Corporate chat assistant bot (used by the AI assistant screen).
  corporate('corporate_chat_assistant_bot'),

  /// Setup guide assistant bot.
  setupGuide('setup_guide_assistant_bot');

  const BotType(this.queryParam);

  /// The raw `bot_type` query parameter value sent to the API.
  final String queryParam;
}
