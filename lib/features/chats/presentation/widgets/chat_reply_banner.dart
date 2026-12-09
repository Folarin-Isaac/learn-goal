import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:lengoal/core/core.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_message_text.dart';

class ChatReplyBanner extends StatelessWidget {
  const new({
    required this.name,
    required this.label,
    required this.kind,
    required this.onCancel,
    this.imageUrl,
    this.localImagePath,
    super.key,
  });

  final String name;
  final String label;
  final ChatQuoteKind kind;
  final VoidCallback onCancel;
  final String? imageUrl;
  final String? localImagePath;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final local = localImagePath;
    final thumbnail = kind != ChatQuoteKind.image || url == null
        ? null
        : local != null
        ? Image.file(File(local), fit: BoxFit.cover)
        : CachedNetworkImage(imageUrl: url, fit: BoxFit.cover);
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ChatQuoteCard(
              name: name,
              label: label,
              kind: kind,
              color: context.colors.primary,
              thumbnail: thumbnail,
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: context.l10n.commonCancel,
          onPressed: onCancel,
          icon: const Icon(Icons.close_rounded, size: 18),
        ),
      ],
    );
  }
}
