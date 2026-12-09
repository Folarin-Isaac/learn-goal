import 'package:lengoal/features/chats/domain/entities/chat_message.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_message_bubble.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_message_text.dart';
import 'package:lengoal/features/classes/presentation/models/class_detail.dart';
import 'package:lengoal/features/classes/presentation/models/class_material.dart';

extension ChatMessageQuoting on ChatMessage {
  String get snippet => ChatMessageText.withoutMention(text).trim();

  bool get isImage {
    final url = mediaUrl;
    return url != null && materialFileTypeFor(url) == MaterialFileType.image;
  }

  bool get canReply =>
      (sender?.name.trim().isNotEmpty ?? false) &&
      (hasMedia || snippet.isNotEmpty);

  ChatQuoteKind get quoteKind {
    if (snippet.isNotEmpty || !hasMedia) return ChatQuoteKind.text;
    return isImage ? ChatQuoteKind.image : ChatQuoteKind.file;
  }
}

ChatMessage? findQuotedMessage(
  List<ChatMessage> messages,
  String text,
  DateTime sentAt, {
  String? excludeId,
}) {
  final quote = ChatReplyQuote.parse(text);
  if (quote == null) return null;
  final name = quote.name.toLowerCase();
  for (final m in messages.reversed) {
    if (m.id == excludeId || m.createdOn.isAfter(sentAt)) continue;
    if ((m.sender?.name.trim().toLowerCase() ?? '') != name) continue;
    final matches = switch (quote.kind) {
      ChatQuoteKind.text => quote.labelMatches(m.snippet),
      ChatQuoteKind.image => m.isImage && m.snippet.isEmpty,
      ChatQuoteKind.file =>
        m.hasMedia &&
            !m.isImage &&
            quote.labelMatches(chatAttachmentName(m.mediaUrl) ?? ''),
    };
    if (matches) return m;
  }
  return null;
}
