import 'package:lengoal/features/chats/domain/entities/chat_message.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_thread/chat_thread_cubit.dart';
import 'package:lengoal/features/chats/presentation/models/chat_time.dart';

sealed class ChatThreadEntry {
  const new();

  static const Duration groupWindow = Duration(minutes: 5);

  static List<ChatThreadEntry> build(ChatThreadState state) {
    final items =
        <({DateTime at, ChatMessage? message, PendingChatMessage? pending})>[
          for (final m in state.messages)
            (at: m.createdOn, message: m, pending: null),
          for (final p in state.pending)
            (at: p.createdOn, message: null, pending: p),
        ]..sort((a, b) => a.at.compareTo(b.at));
    final unreadAfter = state.unreadAfter;
    final result = <ChatThreadEntry>[];
    DateTime? lastDay;
    String? lastSender;
    DateTime? lastAt;
    var newMarked = false;
    for (final item in items) {
      final message = item.message;
      final isMine = message == null || state.identity.owns(message);
      final sender = isMine ? '' : (message.sender?.userId ?? '?');
      final local = item.at.toLocal();
      var startsGroup = false;
      if (lastDay == null || !ChatTime.isSameDay(lastDay, local)) {
        result.add(ChatDayEntry(local));
        lastDay = local;
        startsGroup = true;
      }
      if (!newMarked &&
          unreadAfter != null &&
          message != null &&
          !isMine &&
          item.at.isAfter(unreadAfter)) {
        result.add(const ChatNewEntry());
        newMarked = true;
        startsGroup = true;
      }
      if (lastSender != sender ||
          lastAt == null ||
          item.at.difference(lastAt) > groupWindow) {
        startsGroup = true;
      }
      result.add(
        message != null
            ? ChatMessageEntry(message, showHeader: startsGroup)
            : ChatPendingEntry(item.pending!, showHeader: startsGroup),
      );
      lastSender = sender;
      lastAt = item.at;
    }
    return result;
  }
}

final class ChatDayEntry extends ChatThreadEntry {
  const new(this.at);

  final DateTime at;
}

final class ChatNewEntry extends ChatThreadEntry {
  const new();
}

final class ChatMessageEntry extends ChatThreadEntry {
  const new(this.message, {required this.showHeader});

  final ChatMessage message;
  final bool showHeader;
}

final class ChatPendingEntry extends ChatThreadEntry {
  const new(this.message, {required this.showHeader});

  final PendingChatMessage message;
  final bool showHeader;
}
