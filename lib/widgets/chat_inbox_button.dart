import 'package:flutter/material.dart';

import '../services/communication_service.dart';
import '../theme/app_theme.dart';

class ChatInboxBadgeIcon extends StatefulWidget {
  const ChatInboxBadgeIcon({super.key});

  @override
  State<ChatInboxBadgeIcon> createState() => _ChatInboxBadgeIconState();
}

class _ChatInboxBadgeIconState extends State<ChatInboxBadgeIcon> {
  late final Stream<int> _unreadCount = CommunicationService.watchUnreadCount();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unreadCount,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return Semantics(
          label: count > 0 ? 'Chats, $count unread messages' : 'Chats',
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.forum_outlined),
              if (count > 0)
                Positioned(
                  right: -7,
                  top: -5,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 19),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      count > 99 ? '99+' : count.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
