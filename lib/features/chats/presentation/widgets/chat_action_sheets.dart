import 'package:lengoal/core/core.dart';

enum ChatMessageAction { reply, copy, edit, delete }

enum ChatAttachSource { camera, gallery, file }

Future<ChatMessageAction?> showChatMessageActions(
  BuildContext context, {
  required bool canReply,
  required bool canCopy,
  required bool canEdit,
  required bool canDelete,
}) {
  final l10n = context.l10n;
  return _showSheet<ChatMessageAction>(
    context,
    (context) => [
      if (canReply)
        _option(
          context,
          icon: Icons.reply_rounded,
          label: l10n.chatsReply,
          value: ChatMessageAction.reply,
        ),
      if (canCopy)
        _option(
          context,
          icon: Icons.copy_rounded,
          label: l10n.chatsCopy,
          value: ChatMessageAction.copy,
        ),
      if (canEdit)
        _option(
          context,
          icon: Icons.edit_outlined,
          label: l10n.chatsEditMessage,
          value: ChatMessageAction.edit,
        ),
      if (canDelete)
        ListTile(
          leading: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.errorRed,
          ),
          title: Text(
            l10n.chatsDeleteMessage,
            style: const TextStyle(color: AppColors.errorRed),
          ),
          onTap: () => Navigator.of(context).pop(ChatMessageAction.delete),
        ),
    ],
  );
}

Future<bool?> showChatRetrySheet(BuildContext context) {
  final l10n = context.l10n;
  return _showSheet<bool>(
    context,
    (context) => [
      _option(
        context,
        icon: Icons.refresh_rounded,
        label: l10n.chatsRetryMessage,
        value: true,
      ),
      _option(
        context,
        icon: Icons.close_rounded,
        label: l10n.chatsDiscardMessage,
        value: false,
      ),
    ],
  );
}

Future<ChatAttachSource?> showChatAttachSourceSheet(BuildContext context) {
  final l10n = context.l10n;
  return _showSheet<ChatAttachSource>(
    context,
    (context) => [
      _option(
        context,
        icon: Icons.photo_camera_outlined,
        label: l10n.profileTakePhoto,
        value: ChatAttachSource.camera,
      ),
      _option(
        context,
        icon: Icons.photo_library_outlined,
        label: l10n.profileChooseFromGallery,
        value: ChatAttachSource.gallery,
      ),
      _option(
        context,
        icon: Icons.insert_drive_file_outlined,
        label: l10n.chatsChooseFile,
        value: ChatAttachSource.file,
      ),
    ],
  );
}

Future<T?> _showSheet<T>(
  BuildContext context,
  List<Widget> Function(BuildContext context) options,
) {
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: options(context)),
    ),
  );
}

Widget _option<T>(
  BuildContext context, {
  required IconData icon,
  required String label,
  required T value,
}) {
  return ListTile(
    leading: Icon(icon),
    title: Text(label),
    onTap: () => Navigator.of(context).pop(value),
  );
}
