import 'package:flutter/material.dart';

import '../../core/utils/enums/service_status.dart';

/// Domain entity representing a single conversational assistant / chatbot
/// shown on the chat list screen.
class ChatAssistantEntity {
  const ChatAssistantEntity({
    required this.id,
    required this.name,
    required this.typeLabel,
    required this.lastMessage,
    required this.status,
    required this.iconData,
    this.welcomeMessage,
    this.themeColor,
    this.tone,
    this.isActive = true,
    this.botType,
  });

  /// Unique identifier for the assistant.
  final String id;

  /// Display name of the assistant (e.g. "Test chatbot").
  final String name;

  /// Type label shown next to the name (e.g. "CONVERSATIONAL").
  final String typeLabel;

  /// Last message preview shown on the card.
  final String lastMessage;

  /// Current operational status of the assistant.
  final ServiceStatus status;

  /// Icon displayed at the top of the card.
  final IconData? iconData;

  /// Welcome message returned by the API, used as the message preview when
  /// there is no conversation history yet.
  final String? welcomeMessage;

  /// Theme color (hex) returned by the API, e.g. "#64748B".
  final String? themeColor;

  /// Tone configured for the bot, e.g. "friendly", "corp".
  final String? tone;

  /// Whether the bot is currently active on the backend.
  final bool isActive;

  /// Raw `bot_type` value returned by the API, e.g.
  /// `corporate_chat_assistant_bot`.
  final String? botType;
}
