import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/claim_chat_state_model.dart';
import '../models/claim_message_model.dart';
import '../models/user_display_profile_model.dart';
import '../services/communication_service.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';

class ClaimChatScreen extends StatefulWidget {
  final String claimId;
  final String? itemTitle;

  const ClaimChatScreen({super.key, required this.claimId, this.itemTitle});

  @override
  State<ClaimChatScreen> createState() => _ClaimChatScreenState();
}

class _ClaimChatScreenState extends State<ClaimChatScreen> {
  final _messageController = TextEditingController();
  final _messageFocusNode = FocusNode();
  late final Future<bool> _hasAccess;
  late final Future<Map<String, UserDisplayProfileModel>> _participantProfiles;
  late final Stream<List<ClaimMessageModel>> _messages;
  late final Stream<ClaimChatStateModel?> _chatState;
  bool _sending = false;
  bool _accepting = false;
  bool _markingRead = false;

  @override
  void initState() {
    super.initState();
    _hasAccess = CommunicationService.canAccessClaim(widget.claimId);
    _participantProfiles = CommunicationService.getClaimParticipantProfiles(
      widget.claimId,
    );
    _messages = CommunicationService.watchMessages(widget.claimId);
    _chatState = CommunicationService.watchChatState(widget.claimId);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(bool canSend) async {
    if (_sending || !canSend) return;
    final body = _messageController.text;
    if (body.trim().isEmpty) return;

    setState(() => _sending = true);
    try {
      await CommunicationService.sendMessage(
        claimId: widget.claimId,
        body: body,
      );
      _messageController.clear();
      _messageFocusNode.requestFocus();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not send message: $error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _acceptChatRequest() async {
    if (_accepting) return;
    setState(() => _accepting = true);
    try {
      await CommunicationService.acceptChatRequest(widget.claimId);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not accept chat request: $error')),
      );
    } finally {
      if (mounted) setState(() => _accepting = false);
    }
  }

  Future<void> _markIncomingMessagesRead(
    List<ClaimMessageModel> messages,
    String? currentUserId,
  ) async {
    if (_markingRead ||
        currentUserId == null ||
        !messages.any(
          (message) =>
              message.senderId != currentUserId && message.readAt == null,
        )) {
      return;
    }

    _markingRead = true;
    try {
      await CommunicationService.markMessagesRead(widget.claimId);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not mark messages as read: $error')),
        );
      }
    } finally {
      _markingRead = false;
    }
  }

  Widget _accessError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }

  Widget _buildMessages(
    BuildContext context,
    ClaimChatStateModel? chatState,
    String? currentUserId,
    Map<String, UserDisplayProfileModel> participantProfiles,
  ) {
    return StreamBuilder<List<ClaimMessageModel>>(
      stream: _messages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _accessError(
            'Could not load this conversation:\n${snapshot.error}',
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data ?? [];
        unawaited(_markIncomingMessagesRead(messages, currentUserId));

        final canSend = chatState?.canSend ?? true;
        final canAccept = chatState?.canAccept ?? false;
        final requestPending =
            chatState != null && chatState.acceptedAt == null;
        final isRequestInitiator =
            requestPending && chatState.initiatedBy == currentUserId;
        final limitReached =
            isRequestInitiator && chatState.initialMessageCount >= 2;
        final remainingMessages = chatState == null
            ? 2
            : (2 - chatState.initialMessageCount).clamp(0, 2);

        return Column(
          children: [
            if (canAccept)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.findItSurfaceSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chat request',
                      style: TextStyle(
                        color: context.findItText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Accept this request to continue messaging.',
                      style: TextStyle(color: context.findItTextSoft),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _accepting ? null : _acceptChatRequest,
                      icon: _accepting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check),
                      label: const Text('Accept Chat Request'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: messages.isEmpty
                  ? const Center(child: Text('Start the conversation.'))
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[messages.length - 1 - index];
                        final isMine = message.senderId == currentUserId;

                        final senderProfile =
                            participantProfiles[message.senderId];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: isMine
                                ? MainAxisAlignment.end
                                : MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (!isMine) ...[
                                ProfileAvatar(
                                  imagePath: senderProfile?.avatarPath,
                                  radius: 15,
                                ),
                                const SizedBox(width: 7),
                              ],
                              Flexible(
                                child: Container(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * 0.72,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMine
                                        ? context.findItAccent
                                        : context.findItSurface,
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.04,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        message.body,
                                        style: TextStyle(
                                          color: isMine
                                              ? Colors.white
                                              : context.findItText,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        TimeOfDay.fromDateTime(
                                          message.createdAt.toLocal(),
                                        ).format(context),
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isMine
                                              ? Colors.white.withValues(
                                                  alpha: 0.78,
                                                )
                                              : context.findItTextSoft,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isMine) ...[
                                const SizedBox(width: 7),
                                ProfileAvatar(
                                  imagePath: senderProfile?.avatarPath,
                                  radius: 15,
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (limitReached)
              Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  'The receiver must accept this chat request before you can send more messages.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.findItTextSoft,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else if (isRequestInitiator)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                child: Text(
                  '$remainingMessages introductory message(s) remaining.',
                  style: TextStyle(
                    color: context.findItTextSoft,
                    fontSize: 12,
                  ),
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        focusNode: _messageFocusNode,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 4000,
                        enabled: canSend && !_sending,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: canSend
                              ? 'Write a message'
                              : 'Accept the request to reply',
                          filled: true,
                          fillColor: context.findItSurface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                          counterText: '',
                        ),
                        onSubmitted: (_) => _sendMessage(canSend),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Send message',
                      onPressed: canSend && !_sending
                          ? () => _sendMessage(true)
                          : null,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(widget.itemTitle ?? 'Claim chat')),
      body: FutureBuilder<bool>(
        future: _hasAccess,
        builder: (context, accessSnapshot) {
          if (accessSnapshot.hasError) {
            return _accessError(
              'Could not verify chat access:\n${accessSnapshot.error}',
            );
          }
          if (accessSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (accessSnapshot.data != true) {
            return _accessError(
              'Chat is available only to the item owner and the approved claimant.',
            );
          }

          return FutureBuilder<Map<String, UserDisplayProfileModel>>(
            future: _participantProfiles,
            builder: (context, profileSnapshot) {
              if (profileSnapshot.hasError) {
                return _accessError(
                  'Could not load chat profiles:\n${profileSnapshot.error}',
                );
              }
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              return StreamBuilder<ClaimChatStateModel?>(
                stream: _chatState,
                builder: (context, stateSnapshot) {
                  if (stateSnapshot.hasError) {
                    return _accessError(
                      'Could not load chat request status:\n${stateSnapshot.error}',
                    );
                  }
                  if (stateSnapshot.connectionState ==
                          ConnectionState.waiting &&
                      !stateSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  return _buildMessages(
                    context,
                    stateSnapshot.data,
                    currentUserId,
                    profileSnapshot.data ?? const {},
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
