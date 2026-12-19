import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:tsl/constants/app_logger.dart';
import 'package:tsl/constants/secure_storage.dart';
import 'package:tsl/features/auth/login/view/login.dart';
import 'package:tsl/services/api_client.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tsl/features/festive/festive_layer.dart';
import 'package:tsl/features/splash_screen/initial_splash.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tsl/provider/locale_provider.dart';
import 'package:tsl/provider/theme_provider.dart';
import 'firebase_options.dart'; // ← ADD THIS

// ── Global navigator ──────────────────────────────────────────────────────────
// Lets ApiClient bounce the user to the login screen when a 401 survives a
// token refresh, without needing a BuildContext at the call site.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ── Local notifications plugin instance ───────────────────────────────────────
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

// ── Android notification channel ──────────────────────────────────────────────
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'This channel is used for important notifications.',
  importance: Importance.high,
);

// ── Background message handler (must be top-level) ────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform, // ← FIXED
  );
  AppLogger.info('Background message: ${message.messageId}');
}

// ── Notification service ──────────────────────────────────────────────────────
class NotificationService {
  static Future<void> initialize() async {
    final messaging = FirebaseMessaging.instance;

    // 1. Request permission
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    AppLogger.info('Permission status: ${settings.authorizationStatus}');

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      AppLogger.warn('Notification permission denied.');
      return;
    }

    // 2. Get FCM token (wait for APNS token on iOS first)
    await _logFCMToken(messaging);

    // 3. Setup local notifications
    await _setupLocalNotifications();

    // 4. Foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 5. App opened from background notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // 6. App opened from terminated state via notification
    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpenedApp(initialMessage);
    }
  }

  // Logs FCM token — waits for APNS token on iOS to avoid crash
  static Future<void> _logFCMToken(FirebaseMessaging messaging) async {
    try {
      String? token;

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        String? apnsToken;
        for (int i = 0; i < 10; i++) {
          apnsToken = await messaging.getAPNSToken();
          if (apnsToken != null) break;
          AppLogger.debug('Waiting for APNS token... (${i + 1}/10)');
          await Future.delayed(const Duration(milliseconds: 500));
        }

        if (apnsToken == null) {
          AppLogger.warn('APNS token not available — skipping FCM token fetch.');
          return;
        }

        token = await messaging.getToken();
      } else {
        token = await messaging.getToken();
      }

      AppLogger.info('FCM Token obtained');
    } catch (e) {
      AppLogger.error('Failed to get FCM token', e);
    }
  }

  static Future<void> _setupLocalNotifications() async {
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await flutterLocalNotificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        AppLogger.debug('Notification tapped: ${details.payload}');
      },
    );

    // Create Android high-importance channel
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Show notifications while app is in foreground on iOS
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    final android = message.notification?.android;

    if (notification != null) {
      flutterLocalNotificationsPlugin.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            icon: android?.smallIcon ?? '@mipmap/ic_launcher',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data.toString(),
      );
    }
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    AppLogger.debug('App opened from notification: ${message.data}');
  }
}

// ── Entry point ───────────────────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase core only — it is fast, local, and everything else needs it.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e, st) {
    AppLogger.error('Firebase init failed — continuing without push', e);
    debugPrintStack(stackTrace: st);
  }

  // The FMS API now issues a short-lived login token (see
  // TSL_MOBILE_LOGIN_TOKEN.md). Mint one up front so the first call already
  // carries it; sign-up and password reset need it too, and they run before
  // the user has logged in. This is fire-and-forget — the server is still in
  // Dual mode, so a failure just means calls fall back to the API password.
  ApiClient.onSessionExpired = _returnToLogin;
  unawaited(ApiClient.ensureToken());

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: const TSLApp(),
    ),
  );

  // Notification setup runs *after* the first frame, never before it.
  //
  // requestPermission() blocks until the user answers the system dialog, and
  // the APNS wait below it costs up to 5s more. Awaiting all that ahead of
  // runApp() means no frame is drawn until it finishes — and iOS kills an app
  // that takes too long to render its first frame (Android has no such
  // watchdog, which is why this only ever showed up on iOS).
  WidgetsBinding.instance.addPostFrameCallback((_) {
    NotificationService.initialize().catchError((Object e, StackTrace st) {
      AppLogger.error('Notification setup failed — push disabled', e);
      debugPrintStack(stackTrace: st);
    });
  });
}

// ── Session expiry ────────────────────────────────────────────────────────────
// A 401 that survives a token refresh means the app cannot authenticate at all
// any more. Clear the session and send the user back to the login screen.
void _returnToLogin() {
  final navigator = navigatorKey.currentState;
  if (navigator == null) return;
  SecureStorage.clear();
  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => LoginScreen()),
    (route) => false,
  );
}

// ── Root app widget ───────────────────────────────────────────────────────────
class TSLApp extends StatelessWidget {
  const TSLApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();

    return MaterialApp(
      title: 'TSL',
      debugShowCheckedModeBanner: false,
      theme: ThemeProvider.light,
      darkTheme: ThemeProvider.dark,
      themeMode: themeProvider.themeMode,
      locale: localeProvider.locale,
      supportedLocales: LocaleProvider.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      navigatorKey: navigatorKey,
      home: const InitialSplashScreen(),
      builder: (context, child) {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
        // Seasonal snow + the 1 January fireworks greeting, app-wide.
        // Self-disabling outside 1 Dec – 3 Jan (see FestiveSeason).
        return FestiveLayer(child: child!);
      },
    );
  }
}