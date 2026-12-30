import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../firebase_options.dart';
import 'app_navigation_service.dart';
import 'communication_service.dart';

const _claimMessageChannelId = 'findit_chat_alerts_v2';
const _claimMessageChannelName = 'Claim messages';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class FirebaseService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static StreamSubscription<AuthState>? _authSubscription;

  static bool get _supportsAndroidPush =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    final permission = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint(
      'Push notification permission: ${permission.authorizationStatus.name}',
    );

    if (_supportsAndroidPush) {
      await _localNotifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: _onLocalNotificationTap,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _claimMessageChannelId,
              _claimMessageChannelName,
              description: 'Messages about approved FindIT claims',
              importance: Importance.high,
              playSound: true,
              enableVibration: true,
            ),
          );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();

      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();
      final launchResponse = launchDetails?.notificationResponse;
      if (launchDetails?.didNotificationLaunchApp == true &&
          launchResponse != null) {
        _onLocalNotificationTap(launchResponse);
      }
    }

    FirebaseMessaging.onMessage.listen((message) {
      unawaited(_showForegroundNotificationSafely(message));
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_openRemoteNotification);
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _openRemoteNotification(initialMessage);
    }

    final previousAuthSubscription = _authSubscription;
    if (previousAuthSubscription != null) {
      unawaited(previousAuthSubscription.cancel());
    }
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (_) => unawaited(_registerCurrentToken()),
    );
    // Firebase Admin sends to registration tokens; FIDs from the newer
    // register/onRegistered API are not accepted by that send endpoint.
    // ignore: deprecated_member_use
    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      if (_supportsAndroidPush &&
          Supabase.instance.client.auth.currentUser != null) {
        unawaited(_registerToken(token));
      }
    });
    await _registerCurrentToken();
  }

  static Future<void> _registerCurrentToken() async {
    try {
      if (!_supportsAndroidPush ||
          Supabase.instance.client.auth.currentUser == null) {
        return;
      }
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _registerToken(token);
    } catch (error) {
      debugPrint('Could not retrieve the push notification token: $error');
    }
  }

  static Future<void> _registerToken(String token) async {
    try {
      await CommunicationService.registerPushToken(token);
    } catch (error) {
      debugPrint('Could not register push notifications: $error');
      if (error.toString().contains(
        'This push token is registered to another account.',
      )) {
        await _replaceConflictingToken();
      }
    }
  }

  static Future<void> _replaceConflictingToken() async {
    try {
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
      // ignore: deprecated_member_use
      final replacementToken = await FirebaseMessaging.instance.getToken();
      if (replacementToken == null) {
        throw StateError('Firebase did not return a replacement push token.');
      }
      await CommunicationService.registerPushToken(replacementToken);
      debugPrint('Registered a refreshed push token for the current account.');
    } catch (error) {
      debugPrint('Could not replace the conflicting push token: $error');
    }
  }

  static Future<void> unregisterCurrentToken() async {
    if (!_supportsAndroidPush || Firebase.apps.isEmpty) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;

      try {
        await CommunicationService.unregisterPushToken(token);
      } catch (error) {
        debugPrint('Could not unlink the push token from this account: $error');
        try {
          // The Admin SDK sends to registration tokens, so invalidate a token
          // that could not be removed from the server before switching users.
          // ignore: deprecated_member_use
          await FirebaseMessaging.instance.deleteToken();
        } catch (tokenError) {
          debugPrint('Could not invalidate the push token: $tokenError');
        }
      }
    } catch (error) {
      debugPrint('Could not read the push token during logout: $error');
    }
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (!_supportsAndroidPush) return;

    final claimId = message.data['claim_id']?.toString();
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    await _localNotifications.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title ?? 'FindIT',
      body: body ?? 'You have a new message.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _claimMessageChannelId,
          _claimMessageChannelName,
          channelDescription: 'Messages about approved FindIT claims',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      ),
      payload: claimId,
    );
  }

  static Future<void> _showForegroundNotificationSafely(
    RemoteMessage message,
  ) async {
    try {
      await _showForegroundNotification(message);
    } catch (error, stackTrace) {
      debugPrint('Could not display the foreground notification: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static void _openRemoteNotification(RemoteMessage message) {
    final claimId = message.data['claim_id']?.toString();
    if (claimId != null && claimId.isNotEmpty) {
      AppNavigationService.openClaimChat(claimId);
    }
  }

  static void _onLocalNotificationTap(NotificationResponse response) {
    final claimId = response.payload;
    if (claimId != null && claimId.isNotEmpty) {
      AppNavigationService.openClaimChat(claimId);
    }
  }
}
