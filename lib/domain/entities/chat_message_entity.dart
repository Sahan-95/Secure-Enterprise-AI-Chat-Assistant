import 'package:equatable/equatable.dart';

/// Domain entity representing a single message in an AI assistant chat.
class ChatMessageEntity extends Equatable {
  const ChatMessageEntity({
    required this.id,
    required this.text,
    required this.isFromUser,
    required this.timestamp,
    this.attachment,
  });

  final String id;
  final String text;
  final bool isFromUser;
  final DateTime timestamp;
  final MessageAttachmentEntity? attachment;

  ChatMessageEntity copyWith({
    String? id,
    String? text,
    bool? isFromUser,
    DateTime? timestamp,
    MessageAttachmentEntity? attachment,
  }) {
    return ChatMessageEntity(
      id: id ?? this.id,
      text: text ?? this.text,
      isFromUser: isFromUser ?? this.isFromUser,
      timestamp: timestamp ?? this.timestamp,
      attachment: attachment ?? this.attachment,
    );
  }

  @override
  List<Object?> get props => [id, text, isFromUser, timestamp, attachment];
}

/// Domain entity representing an attachment in a chat message.
class MessageAttachmentEntity {
  const MessageAttachmentEntity({
    required this.name,
    required this.extension,
    required this.size,
    this.url,
  });

  /// Display name of the attachment.
  final String name;

  /// File extension (e.g. pdf, docx).
  final String extension;

  /// Human-readable file size.
  final String size;

  /// Optional URL to download the attachment.
  final String? url;
}
