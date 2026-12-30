import 'package:flutter/material.dart';

import '../models/claim_conversation_model.dart';
import '../services/communication_service.dart';
import '../theme/app_theme.dart';
import 'claim_chat_screen.dart';

class ChatInboxScreen extends StatefulWidget {
  final bool embedded;

  const ChatInboxScreen({super.key, this.embedded = false});

  @override
  State<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends State<ChatInboxScreen> {
  late Stream<List<ClaimConversationModel>> _conversations;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  void _loadConversations() {
    _conversations = CommunicationService.watchConversations();
  }

  Future<void> _refresh() async {
    setState(_loadConversations);
    try {
      await CommunicationService.getConversations();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh chats: $error')),
      );
    }
  }

  String _formatTime(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return '${local.hour.toString().padLeft(2, '0')}:'
          '${local.minute.toString().padLeft(2, '0')}';
    }
    return '${local.day}/${local.month}/${local.year}';
  }

  void _openConversation(ClaimConversationModel conversation) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ClaimChatScreen(
          claimId: conversation.claimId,
          itemTitle: conversation.itemTitle,
        ),
      ),
    );
  }

  Widget _conversationCard(
    BuildContext context,
    ClaimConversationModel conversation,
  ) {
    return Card(
      color: context.findItSurface.withValues(
        alpha: context.isFindItDark ? 0.98 : 0.94,
      ),
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: context.findItBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openConversation(conversation),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: context.findItSurfaceSoft,
                child: Icon(
                  Icons.chat_bubble_outline,
                  color: context.findItAccent,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.otherUserName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.findItText,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(conversation.lastMessageAt),
                          style: TextStyle(
                            color: context.findItTextSoft,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      conversation.itemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.findItAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.latestMessage.isEmpty
                                ? 'Start the conversation'
                                : conversation.latestMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.findItTextSoft,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (conversation.canAccept) ...[
                          const SizedBox(width: 8),
                          const Text(
                            'REQUEST',
                            style: TextStyle(
                              color: AppColors.coral,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                        if (conversation.unreadCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            constraints: const BoxConstraints(minWidth: 21),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.coral,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              conversation.unreadCount > 99
                                  ? '99+'
                                  : conversation.unreadCount.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                color: context.findItTextSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Chats'),
              actions: [
                IconButton(
                  tooltip: 'Refresh chats',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      body: StreamBuilder<List<ClaimConversationModel>>(
        stream: _conversations,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final errorDetails = snapshot.error.toString();
            final inboxRpcMissing = errorDetails.contains('PGRST202');
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: AppColors.coral,
                      size: 44,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      inboxRpcMissing
                          ? 'The Supabase chat inbox migration is missing or its schema cache is stale. '
                                'Apply migration 20261229195600_chat_inbox_acceptance_push.sql '
                                'in the Supabase SQL Editor, then reload the schema cache.'
                          : 'Could not load chats:\n$errorDetails',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => setState(_loadConversations),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final conversations = snapshot.data ?? [];
          if (conversations.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(28),
                children: [
                  SizedBox(height: 105),
                  Icon(
                    Icons.forum_outlined,
                    size: 76,
                    color: context.findItAccent,
                  ),
                  SizedBox(height: 18),
                  Text(
                    'No chats yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.findItText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Chats for approved claims will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.findItTextSoft),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: conversations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _conversationCard(context, conversations[index]),
            ),
          );
        },
      ),
    );
  }
}
