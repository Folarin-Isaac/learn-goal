import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lengoal/core/core.dart';
import 'package:lengoal/features/chats/domain/entities/chat_message.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_draft/chat_draft_store.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_thread/chat_thread_cubit.dart';
import 'package:lengoal/features/chats/presentation/models/chat_member_directory.dart';
import 'package:lengoal/features/chats/presentation/models/chat_mention.dart';
import 'package:lengoal/features/chats/presentation/models/chat_quoting.dart';
import 'package:lengoal/features/chats/presentation/models/chat_thread_entries.dart';
import 'package:lengoal/features/chats/presentation/models/chat_time.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_action_sheets.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_composer.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_day_separator.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_jump_button.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_mention_picker.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_message_bubble.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_message_text.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_reply_banner.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_swipe_to_reply.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_thread_header.dart';
import 'package:lengoal/features/classes/domain/entities/lengoal_class.dart';
import 'package:lengoal/features/classes/presentation/models/class_detail.dart';
import 'package:lengoal/features/classes/presentation/models/class_material.dart';

class ChatThreadPage extends StatelessWidget {
  const new({required this.lengoalClass, super.key});

  final LengoalClass lengoalClass;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = getIt<ChatThreadCubit>(param1: lengoalClass.id);
        unawaited(cubit.load());
        return cubit;
      },
      child: _ChatThreadView(lengoalClass: lengoalClass),
    );
  }
}

class _ChatThreadView extends StatefulWidget {
  const new({required this.lengoalClass});

  final LengoalClass lengoalClass;

  @override
  State<_ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<_ChatThreadView> {
  final ChatDraftStore _drafts = getIt<ChatDraftStore>();
  final ImagePicker _picker = ImagePicker();
  final ChatComposerController _composer = ChatComposerController();
  final FocusNode _focus = FocusNode();
  late final ChatMemberDirectory _directory = ChatMemberDirectory(
    educatorName: widget.lengoalClass.educatorName,
    educatorPhotoUrl: widget.lengoalClass.educatorImageUrl,
  );
  ChatMentionQuery? _mention;
  final ScrollController _scroll = ScrollController();
  late final AppLifecycleListener _lifecycle;
  late final Timer _clock;
  DateTime _now = DateTime.now();
  bool _showJump = false;
  bool _hasNewBelow = false;
  String _draftBeforeEdit = '';
  ChatMessage? _replyTo;
  final Map<String, GlobalKey> _messageKeys = {};
  String? _highlightId;
  Timer? _highlightTimer;

  static const double _loadOlderThreshold = 400;
  static const double _jumpThreshold = 400;
  static const double _atBottom = 120;
  static const double _compactBelow = 240;

  String get _classId => widget.lengoalClass.id;

  late final ChatThreadCubit _cubit = context.read<ChatThreadCubit>();

  @override
  void initState() {
    super.initState();
    _composer
      ..text = _drafts.of(_classId)
      ..addListener(_saveDraft)
      ..addListener(_updateMention);
    _focus.addListener(_updateMention);
    unawaited(_restoreSavedDraft());
    _scroll.addListener(_onScroll);
    _lifecycle = AppLifecycleListener(
      onPause: _cubit.pausePolling,
      onResume: () {
        _cubit.resumePolling();
        unawaited(_cubit.refresh());
      },
    );
    _clock = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _clock.cancel();
    _highlightTimer?.cancel();
    _composer
      ..removeListener(_saveDraft)
      ..removeListener(_updateMention);
    _focus.removeListener(_updateMention);
    if (_cubit.state.editing != null) {
      _drafts.save(_classId, _draftBeforeEdit);
    }
    _composer.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _restoreSavedDraft() async {
    await _drafts.ready();
    if (!mounted || _composer.text.isNotEmpty) return;
    if (_cubit.state.editing != null) return;
    final saved = _drafts.of(_classId);
    if (saved.isEmpty) return;
    _composer
      ..text = saved
      ..selection = TextSelection.collapsed(offset: saved.length);
  }

  void _saveDraft() {
    if (_cubit.state.editing != null) return;
    _drafts.save(_classId, _composer.text);
  }

  void _updateMention() {
    final next = _focus.hasFocus
        ? ChatMentionQuery.detect(_composer.value)
        : null;
    if (next != _mention) setState(() => _mention = next);
  }

  void _pickMention(String name) {
    final mention = _mention;
    if (mention == null) return;
    _composer.value = mention.apply(_composer.value, name);
  }

  RegExp? _mentionPattern(ChatThreadState state) =>
      _directory.mentionPattern(state.messages, state.identity);

  Widget? _mentionPicker(ChatThreadState state) {
    final mention = _mention;
    if (mention == null) return null;
    final members = _directory
        .members(state.messages, state.identity)
        .where((m) => mention.matches(m.name))
        .toList();
    final showEveryone = mention.matches(ChatMentionQuery.everyone);
    if (members.isEmpty && !showEveryone) return null;
    return ChatMentionPicker(
      members: members,
      showEveryone: showEveryone,
      onPick: _pickMention,
    );
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final offset = _scroll.offset;
    final showJump = offset > _jumpThreshold;
    final clearNew = offset < _atBottom && _hasNewBelow;
    if (showJump != _showJump || clearNew) {
      setState(() {
        _showJump = showJump;
        if (clearNew) _hasNewBelow = false;
      });
    }
  }

  void _jumpToLatest() {
    if (!_scroll.hasClients) return;
    AppHaptics.selection();
    setState(() => _hasNewBelow = false);
    _scroll.animateTo(0, duration: AppMotion.slow, curve: Curves.easeOutCubic);
  }

  void _scrollToLatestAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients || _scroll.offset == 0) return;
      _scroll.animateTo(0, duration: AppMotion.fast, curve: Curves.easeOut);
    });
  }

  Future<void> _submit() async {
    final cubit = context.read<ChatThreadCubit>();
    final text = _composer.text;
    if (cubit.state.editing != null) {
      if (await cubit.saveEdit(text)) _restoreDraftAfterEdit();
      return;
    }
    final replyTo = _replyTo;
    final outgoing = replyTo == null
        ? text
        : ChatReplyQuote.compose(
            name: replyTo.sender?.name.trim() ?? '',
            kind: replyTo.quoteKind,
            label: _quoteLabel(replyTo),
            body: text.trim(),
          );
    _composer.clear();
    if (replyTo != null) setState(() => _replyTo = null);
    _scrollToLatestAfterFrame();
    await cubit.send(outgoing);
  }

  String _quoteLabel(ChatMessage message) {
    if (message.quoteKind == ChatQuoteKind.text) return message.snippet;
    return message.isImage
        ? context.l10n.chatsPhoto
        : chatAttachmentName(message.mediaUrl) ??
              context.l10n.chatsAttachmentPreview;
  }

  void _cancelReply() {
    AppHaptics.selection();
    setState(() => _replyTo = null);
  }

  void _restoreDraftAfterEdit() {
    _composer
      ..text = _draftBeforeEdit
      ..selection = TextSelection.collapsed(offset: _draftBeforeEdit.length);
    _draftBeforeEdit = '';
  }

  void _cancelEdit() {
    context.read<ChatThreadCubit>().cancelEditing();
    _restoreDraftAfterEdit();
  }

  void _startEdit(ChatMessage message) {
    if (_replyTo != null) setState(() => _replyTo = null);
    final cubit = context.read<ChatThreadCubit>();
    if (cubit.state.editing == null) _draftBeforeEdit = _composer.text;
    cubit.startEditing(message);
    _composer
      ..text = message.text
      ..selection = TextSelection.collapsed(offset: message.text.length);
    _focus.requestFocus();
  }

  String Function(String name) _quoteNameFor(
    ChatThreadState state,
    ChatMessage? original,
  ) {
    final you = context.l10n.chatsYou;
    if (original != null) {
      final isMine = state.identity.owns(original);
      return (name) => isMine ? you : name;
    }
    final mine = <String>{
      state.identity.name.trim().toLowerCase(),
      for (final m in state.messages)
        if (state.identity.owns(m)) ?m.sender?.name.trim().toLowerCase(),
    }..remove('');
    return (name) => mine.contains(name.trim().toLowerCase()) ? you : name;
  }

  GlobalKey _keyFor(String messageId) =>
      _messageKeys.putIfAbsent(messageId, GlobalKey.new);

  Future<void> _jumpToMessage(String messageId) async {
    AppHaptics.selection();
    for (var attempt = 0; attempt < 8; attempt++) {
      if (!mounted) return;
      final target = _messageKeys[messageId]?.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(
          target,
          duration: AppMotion.slow,
          curve: Curves.easeOutCubic,
          alignment: 0.5,
        );
        _flash(messageId);
        return;
      }
      if (!mounted || !_scroll.hasClients) return;
      final entries = ChatThreadEntry.build(_cubit.state).reversed.toList();
      final index = entries.indexWhere(
        (e) => e is ChatMessageEntry && e.message.id == messageId,
      );
      if (index < 0) return;
      final position = _scroll.position;
      final estimate = position.maxScrollExtent * index / entries.length;
      _scroll.jumpTo(
        estimate.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  void _flash(String messageId) {
    if (!mounted) return;
    _highlightTimer?.cancel();
    setState(() => _highlightId = messageId);
    _highlightTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _highlightId = null);
    });
  }

  void _reply(ChatMessage message) {
    if (!message.canReply) return;
    if (_cubit.state.editing != null) _cancelEdit();
    setState(() => _replyTo = message);
    _focus.requestFocus();
  }

  Future<void> _copy(ChatMessage message) async {
    await Clipboard.setData(ClipboardData(text: message.text));
    if (!mounted) return;
    AppSnackbar.success(context.l10n.chatsCopied);
  }

  void _openMedia(String url, String? senderName) {
    AppHaptics.selection();
    unawaited(
      context.pushNamed(
        RouteNames.materialViewer,
        extra: ClassMaterial(
          name: senderName?.trim().isNotEmpty ?? false
              ? senderName!
              : context.l10n.chatsAttachmentPreview,
          fileType: materialFileTypeFor(url),
          url: url,
        ),
      ),
    );
  }

  static const List<String> _documentExtensions = [
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'txt',
    'csv',
    'jpg',
    'jpeg',
    'png',
  ];
  static const int _maxFileBytes = 25 * 1024 * 1024;

  Future<void> _pickAttachment() async {
    final source = await showChatAttachSourceSheet(context);
    if (source == null || !mounted) return;
    final path = source == ChatAttachSource.file
        ? await _pickDocument()
        : (await _picker.pickImage(
            source: source == ChatAttachSource.camera
                ? ImageSource.camera
                : ImageSource.gallery,
            maxWidth: 1600,
            imageQuality: 85,
          ))?.path;
    if (path == null || !mounted) return;
    _scrollToLatestAfterFrame();
    await _cubit.sendAttachment(path);
  }

  Future<String?> _pickDocument() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _documentExtensions,
    );
    final file = result?.files.firstOrNull;
    if (file == null || !mounted) return null;
    if (file.size > _maxFileBytes) {
      AppHaptics.error();
      AppSnackbar.error(context.l10n.chatsFileTooLarge);
      return null;
    }
    return file.path;
  }

  void _openClass() {
    AppHaptics.selection();
    final wentBack = context.popIfPrevious(
      RouteNames.classDetails,
      sameTarget: (extra) => extra is LengoalClass && extra.id == _classId,
    );
    if (wentBack) return;
    unawaited(
      context.pushNamed(RouteNames.classDetails, extra: widget.lengoalClass),
    );
  }

  void _onStateChanged(BuildContext context, ChatThreadState state) {
    final effect = state.effect;
    if (effect == null) return;
    switch (effect.kind) {
      case ChatThreadEffectKind.error:
        AppHaptics.error();
        AppSnackbar.error(effect.message);
      case ChatThreadEffectKind.deleted:
        AppHaptics.success();
        AppSnackbar.success(context.l10n.chatsMessageDeleted);
    }
  }

  void _onNewest(BuildContext context, ChatThreadState state) {
    final newest = state.messages.isEmpty ? null : state.messages.last;
    if (newest == null || state.identity.owns(newest)) return;
    if (_scroll.hasClients && _scroll.offset > _atBottom && !_hasNewBelow) {
      setState(() => _hasNewBelow = true);
    }
  }

  Future<void> _showActions(ChatMessage message, {required bool isMine}) async {
    final l10n = context.l10n;
    final hasText = message.text.trim().isNotEmpty;
    AppHaptics.selection();
    final action = await showChatMessageActions(
      context,
      canReply: message.canReply,
      canCopy: hasText,
      canEdit: isMine && hasText,
      canDelete: isMine,
    );
    if (!mounted || action == null) return;
    final cubit = context.read<ChatThreadCubit>();
    switch (action) {
      case ChatMessageAction.reply:
        _reply(message);
      case ChatMessageAction.copy:
        await _copy(message);
      case ChatMessageAction.edit:
        _startEdit(message);
      case ChatMessageAction.delete:
        final confirmed = await AppConfirmDialog.show(
          context,
          title: l10n.chatsDeleteConfirmTitle,
          body: l10n.chatsDeleteConfirmBody,
          cancelLabel: l10n.commonCancel,
          confirmLabel: l10n.chatsDeleteConfirm,
          confirmColor: AppColors.errorRed,
        );
        if (confirmed ?? false) await cubit.delete(message);
    }
  }

  Future<void> _showFailedActions(PendingChatMessage message) async {
    final cubit = context.read<ChatThreadCubit>();
    AppHaptics.selection();
    final retry = await showChatRetrySheet(context);
    if (retry == null) return;
    if (retry) {
      await cubit.retry(message.clientMessageId);
    } else {
      cubit.discard(message.clientMessageId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: MultiBlocListener(
          listeners: [
            BlocListener<ChatThreadCubit, ChatThreadState>(
              listenWhen: (previous, current) =>
                  previous.effectCount != current.effectCount,
              listener: _onStateChanged,
            ),
            BlocListener<ChatThreadCubit, ChatThreadState>(
              listenWhen: (previous, current) =>
                  previous.messages.isNotEmpty &&
                  current.messages.isNotEmpty &&
                  previous.messages.last.id != current.messages.last.id,
              listener: _onNewest,
            ),
          ],
          child: BlocBuilder<ChatThreadCubit, ChatThreadState>(
            builder: (context, state) {
              final cubit = context.read<ChatThreadCubit>();
              final loaded = state.status == ChatThreadStatus.loaded;
              final picker = loaded ? _mentionPicker(state) : null;
              if (loaded) {
                _composer.setMentionStyle(
                  _mentionPattern(state),
                  context.colors.primary,
                );
              }
              return LayoutBuilder(
                builder: (context, constraints) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (constraints.maxHeight >= _compactBelow) ...[
                      ChatThreadHeader(
                        title: widget.lengoalClass.cohortName,
                        onOpenClass: _openClass,
                      ),
                      const Divider(height: 1),
                    ],
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(child: _body(context, state, cubit)),
                          if (picker != null)
                            Positioned(
                              left: AppSpacing.s16,
                              right: AppSpacing.s16,
                              bottom: AppSpacing.s8,
                              child: picker,
                            ),
                        ],
                      ),
                    ),
                    if (state.status == ChatThreadStatus.loaded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s16,
                          AppSpacing.s8,
                          AppSpacing.s16,
                          AppSpacing.s16,
                        ),
                        child: ChatComposer(
                          controller: _composer,
                          focusNode: _focus,
                          isEditing: state.editing != null,
                          isBusy: state.isSavingEdit,
                          onCancelEdit: _cancelEdit,
                          onSubmit: () => unawaited(_submit()),
                          onAttach: () => unawaited(_pickAttachment()),
                          banner: _replyTo == null
                              ? null
                              : _replyBanner(context, state, _replyTo!),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _replyBanner(
    BuildContext context,
    ChatThreadState state,
    ChatMessage message,
  ) {
    final url = message.mediaUrl;
    return ChatReplyBanner(
      name: state.identity.owns(message)
          ? context.l10n.chatsYou
          : context.l10n.chatsReplyingTo(message.sender?.name.trim() ?? ''),
      label: _quoteLabel(message),
      kind: message.quoteKind,
      imageUrl: url,
      localImagePath: url == null ? null : state.localMedia[url],
      onCancel: _cancelReply,
    );
  }

  Widget _body(
    BuildContext context,
    ChatThreadState state,
    ChatThreadCubit cubit,
  ) {
    switch (state.status) {
      case ChatThreadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case ChatThreadStatus.failure:
        return ErrorView(
          message: state.errorMessage ?? context.l10n.errorGeneric,
          retryLabel: context.l10n.commonRetry,
          onRetry: () => unawaited(cubit.load()),
        );
      case ChatThreadStatus.loaded:
        if (state.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Text(
                context.l10n.chatsThreadEmpty,
                textAlign: TextAlign.center,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          );
        }
        final entries = ChatThreadEntry.build(state).reversed.toList();
        final showTop =
            state.hasOlder || state.isLoadingOlder || state.loadOlderFailed;
        return Stack(
          children: [
            NotificationListener<ScrollUpdateNotification>(
              onNotification: (notification) {
                if (notification.metrics.extentAfter < _loadOlderThreshold) {
                  unawaited(cubit.loadOlder());
                }
                return false;
              },
              child: ListView.builder(
                controller: _scroll,
                reverse: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s8,
                ),
                itemCount: entries.length + (showTop ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == entries.length) {
                    return _top(context, state, cubit);
                  }
                  return _entry(context, state, entries[index]);
                },
              ),
            ),
            if (_hasNewBelow || _showJump)
              Positioned(
                right: AppSpacing.s16,
                bottom: AppSpacing.s16,
                child: ChatJumpButton(
                  label: _hasNewBelow ? context.l10n.chatsNewMessages : null,
                  onTap: _jumpToLatest,
                ),
              ),
          ],
        );
    }
  }

  Widget _top(
    BuildContext context,
    ChatThreadState state,
    ChatThreadCubit cubit,
  ) {
    if (state.loadOlderFailed && !state.isLoadingOlder) {
      return TextButton(
        onPressed: () => unawaited(cubit.loadOlder()),
        child: Text(context.l10n.chatsLoadOlderFailed),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.s16),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _entry(
    BuildContext context,
    ChatThreadState state,
    ChatThreadEntry entry,
  ) {
    return switch (entry) {
      ChatDayEntry(:final at) => ChatDaySeparator(
        label: ChatTime.day(context, at, _now),
      ),
      ChatNewEntry() => ChatDaySeparator(
        label: context.l10n.chatsNewMessages,
        highlight: true,
      ),
      ChatMessageEntry(:final message, :final showHeader) => Padding(
        key: _keyFor(message.id),
        padding: EdgeInsets.only(
          top: showHeader ? AppSpacing.s16 : AppSpacing.s4,
        ),
        child: AnimatedContainer(
          duration: AppMotion.slow,
          decoration: BoxDecoration(
            color: _highlightId == message.id
                ? context.colors.primary.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.r8),
          ),
          child: ChatSwipeToReply(
            enabled: message.canReply && state.deletingId != message.id,
            onReply: () => _reply(message),
            child: _messageBubble(context, state, message, showHeader),
          ),
        ),
      ),
      ChatPendingEntry(:final message, :final showHeader) => Padding(
        padding: EdgeInsets.only(
          top: showHeader ? AppSpacing.s16 : AppSpacing.s4,
        ),
        child: ChatMessageBubble(
          text: message.text,
          timeLabel: ChatTime.clock(context, message.createdOn, _now),
          isMine: true,
          showHeader: showHeader,
          localImagePath: message.localPath,
          mentions: _mentionPattern(state),
          quoteName: _quoteNameFor(
            state,
            findQuotedMessage(state.messages, message.text, message.createdOn),
          ),
          isImage:
              message.localPath != null &&
              materialFileTypeFor(message.localPath!) == MaterialFileType.image,
          status: message.failed
              ? ChatBubbleStatus.failed
              : ChatBubbleStatus.sending,
          onTap: message.failed
              ? () => unawaited(_showFailedActions(message))
              : null,
        ),
      ),
    };
  }

  Widget _messageBubble(
    BuildContext context,
    ChatThreadState state,
    ChatMessage message,
    bool showHeader,
  ) {
    final isMine = state.identity.owns(message);
    final url = message.mediaUrl;
    final original = findQuotedMessage(
      state.messages,
      message.text,
      message.createdOn,
      excludeId: message.id,
    );
    return ChatMessageBubble(
      text: message.text,
      timeLabel: ChatTime.clock(context, message.createdOn, _now),
      isMine: isMine,
      showHeader: showHeader,
      senderName: message.sender?.name,
      photoUrl: message.sender?.photoUrl,
      mediaUrl: url,
      localImagePath: url == null ? null : state.localMedia[url],
      isImage: message.isImage,
      onOpenMedia: url == null
          ? null
          : () => _openMedia(url, message.sender?.name),
      isEdited: state.editedIds.contains(message.id),
      isBusy: state.deletingId == message.id || state.editing?.id == message.id,
      onLongPress: state.deletingId == message.id
          ? null
          : () => unawaited(_showActions(message, isMine: isMine)),
      mentions: _mentionPattern(state),
      quoteName: _quoteNameFor(state, original),
      onQuoteTap: original == null
          ? null
          : () => unawaited(_jumpToMessage(original.id)),
    );
  }
}
