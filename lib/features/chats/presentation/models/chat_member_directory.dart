import 'package:lengoal/features/chats/domain/entities/chat_message.dart';
import 'package:lengoal/features/chats/presentation/models/chat_mention.dart';

class ChatMemberDirectory {
  new({required this.educatorName, this.educatorPhotoUrl});

  final String educatorName;
  final String? educatorPhotoUrl;

  List<ChatMessage>? _source;
  ChatIdentity? _identity;
  List<ChatMember> _members = const [];
  RegExp? _pattern;

  List<ChatMember> members(List<ChatMessage> messages, ChatIdentity identity) {
    _refresh(messages, identity);
    return _members;
  }

  RegExp? mentionPattern(List<ChatMessage> messages, ChatIdentity identity) {
    _refresh(messages, identity);
    return _pattern;
  }

  void _refresh(List<ChatMessage> messages, ChatIdentity identity) {
    if (identical(_source, messages) && _identity == identity) return;
    final byName = <String, ChatMember>{};
    void add(String name, String? photoUrl) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) return;
      final key = trimmed.toLowerCase();
      final existing = byName[key];
      if (existing == null || (existing.photoUrl == null && photoUrl != null)) {
        byName[key] = ChatMember(name: trimmed, photoUrl: photoUrl);
      }
    }

    add(educatorName, educatorPhotoUrl);
    for (final message in messages) {
      final sender = message.sender;
      if (sender == null || identity.owns(message)) continue;
      add(sender.name, sender.photoUrl);
    }
    final me = identity.name.trim().toLowerCase();
    if (me.isNotEmpty) byName.remove(me);
    final members = byName.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _source = messages;
    _identity = identity;
    _members = members;
    _pattern = chatMentionPattern([
      for (final m in members) m.name,
      identity.name,
    ]);
  }
}
