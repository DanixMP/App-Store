import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/api.dart';
import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/classroom.dart';
import '../../data/models.dart';
import '../../widgets/layout.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _composer = TextEditingController();
  final _scroll = ScrollController();
  Timer? _poll;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) {
      if (TickerMode.getNotifier(context).value) {
        ref.read(classroomStoreProvider.notifier).refreshChat();
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _composer.text.trim();
    if (body.isEmpty || _sending) return;
    if (body.runes.length > 500) {
      showNotice(context, context.l10n.messageLength);
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(classroomStoreProvider.notifier).sendMessage(body);
    } catch (error) {
      if (mounted) showNotice(context, apiErrorMessage(context, error));
      return;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
    if (!mounted) return;
    if (_composer.text.trim() == body) setState(_composer.clear);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _delete(ChatMessage message) async {
    try {
      await ref.read(classroomStoreProvider.notifier).deleteMessage(message);
    } catch (error) {
      if (mounted) showNotice(context, apiErrorMessage(context, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final classroom = ref.watch(classroomProvider);
    final l = context.l10n;
    final current = ref.watch(currentMemberProvider);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const ClassroomHeader(),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                  child: PageHeading(
                    l.classroomChat,
                    l.classroomChatDescription,
                  ),
                ),
                Expanded(
                  child: classroom.messages.isEmpty
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: EmptyState(
                            icon: Icons.chat_bubble_outline,
                            title: l.startConversation,
                            message: l.startConversationDescription,
                          ),
                        )
                      : ListView.separated(
                          controller: _scroll,
                          reverse: true,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.all(16),
                          itemCount: classroom.messages.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final message =
                                classroom.messages[classroom.messages.length -
                                    1 -
                                    index];
                            final mine = message.senderId == current?.id;
                            return _MessageBubble(
                              message: message,
                              sender: classroom.member(message.senderId),
                              mine: mine,
                              onDelete: mine || (current?.isStaff ?? false)
                                  ? () => _delete(message)
                                  : null,
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: colors.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        14,
                        5,
                        6,
                        5,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _composer,
                              minLines: 1,
                              maxLines: 4,
                              maxLength: 500,
                              textInputAction: TextInputAction.send,
                              textCapitalization: TextCapitalization.sentences,
                              textDirection: contentDirection(
                                _composer.text,
                                Directionality.of(context),
                              ),
                              onChanged: (_) => setState(() {}),
                              onSubmitted: (_) => _send(),
                              decoration: InputDecoration(
                                hintText: l.messageClassroom,
                                hintTextDirection: Directionality.of(context),
                                counterText: '',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                filled: false,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            tooltip: l.sendMessage,
                            onPressed: _sending || _composer.text.trim().isEmpty
                                ? null
                                : _send,
                            icon: const Icon(Icons.send_rounded, size: 20),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.sender,
    required this.mine,
    required this.onDelete,
  });

  final ChatMessage message;
  final Member? sender;
  final bool mine;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final colors = theme.colorScheme;
    final sender = this.sender;
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: 0.87,
        child: Row(
          mainAxisAlignment: mine
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine && sender != null) ...[
              MemberAvatar(member: sender, diameter: 34),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: mine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        mine ? l.you : sender?.name ?? l.classmate,
                        textDirection: mine || sender == null
                            ? null
                            : contentDirection(sender.name),
                        style: theme.textTheme.labelLarge,
                      ),
                      Text(
                        DateFormat.jm(
                          l.localeName,
                        ).format(message.sentAt.toLocal()),
                        style: metadataStyle(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Card(
                    color: mine ? colors.primary : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 13,
                      ),
                      child: Text(
                        message.body,
                        textDirection: contentDirection(message.body),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: mine ? colors.onPrimary : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (onDelete != null)
              PopupMenuButton<String>(
                tooltip: l.messageActions,
                onSelected: (_) => onDelete!(),
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'delete', child: Text(l.deleteMessage)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
