import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import '../constants/firebase_constants.dart';
import 'user_session.dart';

/// Top-level background handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  debugPrint('FCM background message: ${message.messageId}');
}

/// Manages Firebase Cloud Messaging (FCM) device tokens, foreground system tray
/// notifications, strict logged-in/role filtering, and Vercel push dispatch.
class PushNotificationService {
  PushNotificationService._internal();
  static final PushNotificationService instance =
      PushNotificationService._internal();

  /// Replace with your deployed Vercel function URL or pass via:
  /// `--dart-define=CARFIX_PUSH_URL=https://your-app.vercel.app/api/send-notification`
  static const String vercelPushEndpoint = String.fromEnvironment(
    'CARFIX_PUSH_URL',
    defaultValue: 'https://vercelpushapi.vercel.app/api/send-notification',
  );

  static const String _channelId = 'carfix_urgent_alerts';
  static const String _channelName = 'CARfix Urgent Alerts';
  static const String _channelDesc =
      'Urgent booking, approval, and part hold alerts';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler);

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _localNotifications.initialize(settings: initSettings);

      const channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      // Request OS notification permission (Android 13+ & iOS)
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      // Foreground messages -> show real phone tray notification ONLY if
      // the user is logged in and matches target_uid / target_role.
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Keep Firestore token synced on refresh while logged in.
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        if (UserSession.instance.isLoggedIn &&
            UserSession.instance.userId != null) {
          unawaited(_saveTokenForUser(
            uid: UserSession.instance.userId!,
            role: UserSession.instance.role ?? FirebaseConstants.roleClient,
            token: newToken,
          ));
        }
      });
    } catch (e) {
      debugPrint('PushNotificationService init note: $e');
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final session = UserSession.instance;
    if (!session.isLoggedIn || session.userId == null) {
      return;
    }

    final data = message.data;
    final targetUid = (data['target_uid'] as String?)?.trim() ?? '';
    final targetRole = (data['target_role'] as String?)?.trim() ?? '';

    if (targetUid.isNotEmpty && targetUid != session.userId) {
      return;
    }
    if (targetRole.isNotEmpty && targetRole != session.role) {
      return;
    }

    final title =
        message.notification?.title ?? data['title'] as String? ?? 'CARfix';
    final body =
        message.notification?.body ?? data['body'] as String? ?? '';
    if (title.isEmpty && body.isEmpty) return;

    await _localNotifications.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.status,
          ticker: 'CARfix Urgent Alert',
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  /// Registers the current device's FCM token under `users/{uid}` and
  /// removes it from any other user doc that previously held this token.
  Future<void> registerForCurrentUser() async {
    final session = UserSession.instance;
    final uid = session.userId;
    if (!session.isLoggedIn || uid == null || uid.isEmpty) return;

    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await _saveTokenForUser(
        uid: uid,
        role: session.role ?? FirebaseConstants.roleClient,
        token: token,
      );
    } catch (e) {
      debugPrint('FCM register token note: $e');
    }
  }

  Future<void> _saveTokenForUser({
    required String uid,
    required String role,
    required String token,
  }) async {
    try {
      final usersCol =
          FirebaseFirestore.instance.collection(FirebaseConstants.colUsers);

      // Remove this device token from any other user doc so logged-out or
      // previous accounts on the same phone never receive notifications.
      final duplicates =
          await usersCol.where('fcm_token', isEqualTo: token).get();
      for (final doc in duplicates.docs) {
        if (doc.id != uid) {
          await doc.reference.update({
            'fcm_token': FieldValue.delete(),
            'fcm_role': FieldValue.delete(),
          });
        }
      }

      await usersCol.doc(uid).set({
        'fcm_token': token,
        'fcm_role': role,
        'fcm_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('FCM save token note: $e');
    }
  }

  /// Clears the FCM token from Firestore and deletes the local instance token
  /// on sign-out so no notifications arrive while logged out.
  Future<void> unregisterCurrentUser() async {
    final uid = UserSession.instance.userId;
    if (uid != null && uid.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseConstants.colUsers)
            .doc(uid)
            .set({
          'fcm_token': FieldValue.delete(),
          'fcm_role': FieldValue.delete(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('FCM unregister Firestore note: $e');
      }
    }

    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('FCM deleteToken note: $e');
    }
  }

  /// Dispatches a cross-role push notification through the Vercel serverless API.
  Future<void> sendPush({
    String? targetUserId,
    String? targetRole,
    required String title,
    required String body,
    Map<String, String>? extraData,
  }) async {
    if (vercelPushEndpoint.isEmpty) return;
    if ((targetUserId == null || targetUserId.isEmpty) &&
        (targetRole == null || targetRole.isEmpty)) {
      return;
    }

    // Persist in-app notification record so the Notification Page displays it.
    unawaited(
      FirebaseFirestore.instance.collection('notifications').add({
        'target_uid': targetUserId ?? '',
        'target_role': targetRole ?? '',
        'title': title,
        'body': body,
        'type': extraData?['type'] ?? 'general',
        'is_read': false,
        'created_at': FieldValue.serverTimestamp(),
      }).then<void>((_) {}, onError: (_) {}),
    );

    try {
      await http
          .post(
            Uri.parse(vercelPushEndpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              if (targetUserId != null && targetUserId.isNotEmpty)
                'targetUserId': targetUserId,
              if (targetRole != null && targetRole.isNotEmpty)
                'targetRole': targetRole,
              'title': title,
              'body': body,
              'data': {
                if (targetUserId != null && targetUserId.isNotEmpty)
                  'target_uid': targetUserId,
                if (targetRole != null && targetRole.isNotEmpty)
                  'target_role': targetRole,
                ...?extraData,
              },
            }),
          )
          .timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('Push dispatch note: $e');
    }
  }
}
