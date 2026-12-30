import 'package:flutter/material.dart';

import '../screens/claim_chat_screen.dart';

class AppNavigationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static String? _pendingClaimId;
  static bool _homeIsReady = false;

  static void openClaimChat(String claimId) {
    _pendingClaimId = claimId;
    openPendingRoute();
  }

  static void setHomeReady(bool ready) {
    _homeIsReady = ready;
    if (ready) openPendingRoute();
  }

  static void openPendingRoute() {
    if (!_homeIsReady) return;
    final claimId = _pendingClaimId;
    final navigator = navigatorKey.currentState;
    if (claimId == null || navigator == null) return;
    _pendingClaimId = null;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ClaimChatScreen(claimId: claimId),
      ),
    );
  }
}
