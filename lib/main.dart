import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'l10n/sleepy_strings.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sleepy_ui_sounds.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

/// SharedPreferences key for UI language (`en` / `he`); also stored in Firestore `appData`.
const String kSleepyLocalePrefsKey = 'sleepy_locale_code';

/// English keeps the original SuperWonder body font; Hebrew uses Varela Round for readability.
String _sleepyBodyFontFamily(Locale locale) =>
    locale.languageCode == 'he' ? 'VarelaRound' : 'SuperWonder';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('en');
  await initializeDateFormatting('he');
  final firebaseInit = Firebase.initializeApp();
  runApp(SleepyApp(firebaseInit: firebaseInit));
}

class SleepyApp extends StatefulWidget {
  const SleepyApp({super.key, required this.firebaseInit});

  final Future<FirebaseApp> firebaseInit;

  @override
  State<SleepyApp> createState() => _SleepyAppState();
}

class _SleepyAppState extends State<SleepyApp> {
  static const String _lightModeKey = 'sleepy_light_mode_enabled';
  static const String _uiSoundsKey = 'sleepy_ui_sounds_enabled';
  bool _isLightMode = false;
  bool _uiSoundsEnabled = true;
  Locale _locale = const Locale('en');

  @override
  void initState() {
    super.initState();
    unawaited(_loadLightMode());
    unawaited(_loadUiSounds());
    unawaited(_loadLocale());
  }

  Future<void> _loadLightMode() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _isLightMode = prefs.getBool(_lightModeKey) ?? false);
  }

  Future<void> _loadUiSounds() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_uiSoundsKey) ?? true;
    SleepyUiSounds.setSoundsEnabled(enabled);
    if (!mounted) return;
    setState(() => _uiSoundsEnabled = enabled);
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final code = prefs.getString(kSleepyLocalePrefsKey);
    setState(() {
      if (code == 'he') {
        _locale = const Locale('he');
      } else {
        _locale = const Locale('en');
      }
    });
  }

  Future<void> _setLightMode(bool enabled) async {
    SleepyUiSounds.playClick();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lightModeKey, enabled);
    if (!mounted) return;
    setState(() => _isLightMode = enabled);
  }

  Future<void> _setLocale(Locale locale) async {
    SleepyUiSounds.playClick();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kSleepyLocalePrefsKey, locale.languageCode);
    if (!mounted) return;
    setState(() => _locale = locale);
  }

  Future<void> _setUiSounds(bool enabled) async {
    SleepyUiSounds.setSoundsEnabled(enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_uiSoundsKey, enabled);
    if (!mounted) return;
    setState(() => _uiSoundsEnabled = enabled);
    if (enabled) {
      SleepyUiSounds.playClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FirebaseApp>(
      future: widget.firebaseInit,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          final dark =
              WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                  Brightness.dark;
          final bg = dark
              ? const Color(0xFF1E293B)
              : const Color(0xFFF5FBFF);
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              scaffoldBackgroundColor: bg,
              fontFamily: _sleepyBodyFontFamily(_locale),
            ),
            home: Scaffold(backgroundColor: bg, body: const SizedBox.shrink()),
          );
        }
        if (snapshot.hasError) {
          final sysHe = WidgetsBinding
              .instance.platformDispatcher.locale.languageCode ==
              'he';
          final errMsg = sysHe
              ? 'לא ניתן להפעיל את האפליקציה: ${snapshot.error}'
              : 'Could not start app: ${snapshot.error}';
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily:
                  _sleepyBodyFontFamily(Locale(sysHe ? 'he' : 'en')),
            ),
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(errMsg, textAlign: TextAlign.center),
                ),
              ),
            ),
          );
        }

        final colorScheme = ColorScheme.fromSeed(
          seedColor: _isLightMode
              ? const Color(0xFF8CCBFF)
              : const Color(0xFF5B7CFA),
          brightness: _isLightMode ? Brightness.light : Brightness.dark,
        );

        final appTheme = ThemeData(
          useMaterial3: true,
          colorScheme: colorScheme,
          scaffoldBackgroundColor: _isLightMode
              ? const Color(0xFFF5FBFF)
              : const Color(0xFF1E293B),
          fontFamily: _sleepyBodyFontFamily(_locale),
          cardColor: _isLightMode
              ? const Color(0xFFEAF6FF)
              : const Color(0xFF0F172A),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: _isLightMode
                ? const Color(0xFFDDF1FF)
                : const Color(0xFF0F172A),
            indicatorColor: _isLightMode
                ? const Color(0xFFAEDFFF)
                : const Color(0xFF1D4ED8),
          ),
          textTheme: const TextTheme(
            displayLarge: TextStyle(fontSize: 44, fontWeight: FontWeight.w700),
            displayMedium: TextStyle(fontSize: 38, fontWeight: FontWeight.w700),
            displaySmall: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
            headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
            headlineMedium: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
            headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            titleSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            bodyLarge: TextStyle(fontSize: 20),
            bodyMedium: TextStyle(fontSize: 18),
            bodySmall: TextStyle(fontSize: 16),
            labelLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            labelMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            labelSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        );

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Sleepy',
          theme: appTheme,
          locale: _locale,
          supportedLocales: const [Locale('en'), Locale('he')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Wrap the navigator (routes + modal overlays) so dialogs/sheets keep l10n scope.
          builder: (context, child) {
            return SleepyStringsScope(
              strings: SleepyStrings(_locale),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: SleepyHome(
            isLightMode: _isLightMode,
            onLightModeChanged: _setLightMode,
            uiSoundsEnabled: _uiSoundsEnabled,
            onUiSoundsChanged: _setUiSounds,
            onLocaleChanged: _setLocale,
          ),
        );
      },
    );
  }
}

class SleepyNotifications {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static Future<void>? _initializing;
  static const int _bedtimeNotificationId = 1001;

  static Future<void> initialize() async {
    if (_initialized) return;
    if (_initializing != null) {
      await _initializing;
      return;
    }
    _initializing = _initializeInternal();
    await _initializing;
    _initializing = null;
  }

  static Future<void> _initializeInternal() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings: initSettings);

    final androidImplementation = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImplementation?.requestNotificationsPermission();
    await androidImplementation?.requestExactAlarmsPermission();

    final iosImplementation = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosImplementation?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    _initialized = true;
  }

  static Future<void> scheduleDailyBedtimeReminder({
    required TimeOfDay bedtime,
    required int minutesBefore,
    required String soundOption,
  }) async {
    await initialize();

    final bedtimeMinutes = bedtime.hour * 60 + bedtime.minute;
    final reminderTotalMinutes = (bedtimeMinutes - minutesBefore) % (24 * 60);
    final reminderHour = reminderTotalMinutes ~/ 60;
    final reminderMinute = reminderTotalMinutes % 60;

    final now = tz.TZDateTime.now(tz.local);
    var schedule = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      reminderHour,
      reminderMinute,
    );
    if (schedule.isBefore(now)) {
      schedule = schedule.add(const Duration(days: 1));
    }

    final androidSound = switch (soundOption) {
      'alarm' => const UriAndroidNotificationSound(
        'content://settings/system/alarm_alert',
      ),
      'ringtone' => const UriAndroidNotificationSound(
        'content://settings/system/ringtone',
      ),
      _ => null,
    };
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'sleepy_bedtime_channel_$soundOption',
        'Bedtime reminders',
        channelDescription: 'Reminds user to prepare for bedtime',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        sound: androidSound,
      ),
      iOS: DarwinNotificationDetails(presentSound: true),
    );

    await _plugin.zonedSchedule(
      id: _bedtimeNotificationId,
      title: 'Sleepy',
      body: 'It is almost bedtime. Start getting ready for sleep.',
      scheduledDate: schedule,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}

class DailyPerformance {
  const DailyPerformance({
    this.sleptOnTime = false,
    this.wokeOnTime = false,
    this.sleepScore = 0,
    this.wakeScore = 0,
    this.sleepAt = '--:--',
    this.wakeAt = '--:--',
    this.sleepLoggedAt,
    this.wakeLoggedAt,
  });

  final bool sleptOnTime;
  final bool wokeOnTime;
  /// Points from "Sleep Now" (stored as `sleep_score` in Firestore).
  final int sleepScore;
  /// Points from "Wake Up" (stored as `wake_score` in Firestore).
  final int wakeScore;
  final String sleepAt;
  final String wakeAt;
  /// ISO8601 when "Sleep Now" was recorded (Firestore + local history).
  final String? sleepLoggedAt;
  final String? wakeLoggedAt;

  /// Combined daily score (sleep + wake), max 150.
  int get score => (sleepScore + wakeScore).clamp(0, 150);

  DailyPerformance copyWith({
    bool? sleptOnTime,
    bool? wokeOnTime,
    int? sleepScore,
    int? wakeScore,
    String? sleepAt,
    String? wakeAt,
    String? sleepLoggedAt,
    String? wakeLoggedAt,
  }) {
    return DailyPerformance(
      sleptOnTime: sleptOnTime ?? this.sleptOnTime,
      wokeOnTime: wokeOnTime ?? this.wokeOnTime,
      sleepScore: sleepScore ?? this.sleepScore,
      wakeScore: wakeScore ?? this.wakeScore,
      sleepAt: sleepAt ?? this.sleepAt,
      wakeAt: wakeAt ?? this.wakeAt,
      sleepLoggedAt: sleepLoggedAt ?? this.sleepLoggedAt,
      wakeLoggedAt: wakeLoggedAt ?? this.wakeLoggedAt,
    );
  }
}

int _readSleepScoreFromLog(Map<String, dynamic> map) {
  final raw = map['sleep_score'] ?? map['sleepScore'];
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return 0;
}

int _readWakeScoreFromLog(Map<String, dynamic> map) {
  final raw = map['wake_score'] ?? map['wakeScore'];
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if ((map['wokeOnTime'] as bool?) == true && raw == null) {
    return 50;
  }
  return 0;
}

/// Parses a `daily_logs` document (or legacy `performanceByDay` map entry).
DailyPerformance dailyLogDocumentToPerformance(Map<String, dynamic> map) {
  return DailyPerformance(
    sleptOnTime: (map['sleptOnTime'] as bool?) ?? false,
    wokeOnTime: (map['wokeOnTime'] as bool?) ?? false,
    sleepScore: _readSleepScoreFromLog(map),
    wakeScore: _readWakeScoreFromLog(map),
    sleepAt: (map['sleepAt'] as String?) ?? '--:--',
    wakeAt: (map['wakeAt'] as String?) ?? '--:--',
    sleepLoggedAt: map['sleepLoggedAt'] as String?,
    wakeLoggedAt: map['wakeLoggedAt'] as String?,
  );
}

/// Writes the score and sleep/wake fields to
/// `users/{userId}/daily_logs/{date}` (merge).
Future<void> updateDailyScore({
  required String userId,
  required String dateKey,
  required DailyPerformance performance,
}) async {
  await FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('daily_logs')
      .doc(dateKey)
      .set(
        <String, dynamic>{
          'date': dateKey,
          'score': performance.score,
          'sleptOnTime': performance.sleptOnTime,
          'wokeOnTime': performance.wokeOnTime,
          'sleep_score': performance.sleepScore,
          'wake_score': performance.wakeScore,
          'sleepScore': performance.sleepScore,
          'wakeScore': performance.wakeScore,
          'sleepAt': performance.sleepAt,
          'wakeAt': performance.wakeAt,
          if (performance.sleepLoggedAt != null)
            'sleepLoggedAt': performance.sleepLoggedAt,
          if (performance.wakeLoggedAt != null)
            'wakeLoggedAt': performance.wakeLoggedAt,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
}

enum CalendarRange { weekly, monthly }

enum CalendarMetric { sleepTime, wakeTime }

enum ChallengeHistoryRange { weekly, monthly }

class UserChallenge {
  const UserChallenge({required this.title, this.isDone = false});

  final String title;
  final bool isDone;

  UserChallenge copyWith({String? title, bool? isDone}) {
    return UserChallenge(
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }
}

class ChallengeCompletionLog {
  const ChallengeCompletionLog({
    required this.title,
    required this.completedAt,
  });

  final String title;
  final DateTime completedAt;
}

/// Used for Rewards / achievement copy tied to schedule targets.
String formatGoalTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class SleepyHome extends StatefulWidget {
  const SleepyHome({
    super.key,
    required this.isLightMode,
    required this.onLightModeChanged,
    required this.uiSoundsEnabled,
    required this.onUiSoundsChanged,
    required this.onLocaleChanged,
  });

  final bool isLightMode;
  final ValueChanged<bool> onLightModeChanged;
  final bool uiSoundsEnabled;
  final ValueChanged<bool> onUiSoundsChanged;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<SleepyHome> createState() => _SleepyHomeState();
}

class _SleepyHomeState extends State<SleepyHome> {
  static const String _firstSetupKey = 'sleepy_show_first_setup_question';
  static const String _userNameKey = 'sleepy_user_name';
  static const String _bedtimeHourKey = 'sleepy_bedtime_hour';
  static const String _bedtimeMinuteKey = 'sleepy_bedtime_minute';
  static const String _wakeupHourKey = 'sleepy_wakeup_hour';
  static const String _wakeupMinuteKey = 'sleepy_wakeup_minute';
  static const String _bedtimeReminderMinutesKey =
      'sleepy_bedtime_reminder_minutes';
  static const String _performanceByDayJsonKey =
      'sleepy_performance_by_day_json';
  /// Bedtime notifications always use the platform default sound (no user UI).
  static const String _kBedtimeReminderSound = 'default';
  int _index = 0;
  final List<UserChallenge> _customChallenges = [];
  final List<ChallengeCompletionLog> _completionLogs = [];
  final Map<String, DailyPerformance> _performanceByDay = {};
  TimeOfDay _bedtime = const TimeOfDay(hour: 23, minute: 0);
  TimeOfDay _wakeupTime = const TimeOfDay(hour: 7, minute: 0);
  bool _showFirstSetupQuestion = true;
  String _userName = '';
  int _bedtimeReminderMinutes = 5;
  User? _signedInUser;
  bool _isAuthLoading = false;
  bool _googleInitialized = false;
  bool _cloudSyncInProgress = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dailyLogsSub;

  @override
  void initState() {
    super.initState();
    _signedInUser = FirebaseAuth.instance.currentUser;
    _loadFirstSetupFlag();
    _loadUserName();
    _loadSleepSchedule();
    _loadBedtimeReminderMinutes();
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted) return;
      _detachDailyLogsListener();
      setState(() => _signedInUser = user);
      if (user != null) {
        unawaited(_bootstrapSignedInUser(user));
      }
    });
    unawaited(_loadPerformanceLocal());
  }

  @override
  void dispose() {
    _detachDailyLogsListener();
    super.dispose();
  }

  void _detachDailyLogsListener() {
    _dailyLogsSub?.cancel();
    _dailyLogsSub = null;
  }

  void _attachDailyLogsListener(String uid) {
    _dailyLogsSub?.cancel();
    _dailyLogsSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('daily_logs')
        .snapshots()
        .listen(
      (snapshot) {
        if (!mounted) return;
        setState(() {
          for (final doc in snapshot.docs) {
            final incoming = dailyLogDocumentToPerformance(doc.data());
            _performanceByDay[doc.id] = _mergeDailyPerformance(
              _performanceByDay[doc.id],
              incoming,
            );
          }
        });
        unawaited(_persistPerformanceLocal());
      },
      onError: (_) {
        // Permission or network: keep local / appData data.
      },
    );
  }

  Future<void> _bootstrapSignedInUser(User user) async {
    await _loadCloudData();
    if (!mounted || _signedInUser?.uid != user.uid) return;
    _attachDailyLogsListener(user.uid);
  }

  Map<String, dynamic> _dailyPerformanceToMap(DailyPerformance v) {
    return <String, dynamic>{
      'sleptOnTime': v.sleptOnTime,
      'wokeOnTime': v.wokeOnTime,
      'sleepScore': v.sleepScore,
      'wakeScore': v.wakeScore,
      'sleepAt': v.sleepAt,
      'wakeAt': v.wakeAt,
      if (v.sleepLoggedAt != null) 'sleepLoggedAt': v.sleepLoggedAt,
      if (v.wakeLoggedAt != null) 'wakeLoggedAt': v.wakeLoggedAt,
    };
  }

  DailyPerformance _dailyPerformanceFromFirestoreMap(
    Map<String, dynamic> map,
  ) {
    return dailyLogDocumentToPerformance(map);
  }

  DateTime? _parseLoggedAt(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso);
  }

  DailyPerformance _mergeDailyPerformance(
    DailyPerformance? local,
    DailyPerformance? cloud,
  ) {
    if (local == null) return cloud ?? const DailyPerformance();
    if (cloud == null) return local;

    DailyPerformance pickSleepSide(DailyPerformance a, DailyPerformance b) {
      final ta = _parseLoggedAt(a.sleepLoggedAt);
      final tb = _parseLoggedAt(b.sleepLoggedAt);
      if (ta != null && tb != null) {
        return ta.isAfter(tb) ? a : b;
      }
      if (ta != null) return a;
      if (tb != null) return b;
      if (a.sleptOnTime && !b.sleptOnTime) return a;
      if (b.sleptOnTime && !a.sleptOnTime) return b;
      return a.sleepScore >= b.sleepScore ? a : b;
    }

    DailyPerformance pickWakeSide(DailyPerformance a, DailyPerformance b) {
      final ta = _parseLoggedAt(a.wakeLoggedAt);
      final tb = _parseLoggedAt(b.wakeLoggedAt);
      if (ta != null && tb != null) {
        return ta.isAfter(tb) ? a : b;
      }
      if (ta != null) return a;
      if (tb != null) return b;
      if (a.wokeOnTime && !b.wokeOnTime) return a;
      if (b.wokeOnTime && !a.wokeOnTime) return b;
      return a.wakeScore >= b.wakeScore ? a : b;
    }

    final sleepSide = pickSleepSide(local, cloud);
    final wakeSide = pickWakeSide(local, cloud);
    return DailyPerformance(
      sleptOnTime: sleepSide.sleptOnTime,
      sleepScore: sleepSide.sleepScore,
      sleepAt: sleepSide.sleepAt,
      sleepLoggedAt: sleepSide.sleepLoggedAt,
      wokeOnTime: wakeSide.wokeOnTime,
      wakeScore: wakeSide.wakeScore,
      wakeAt: wakeSide.wakeAt,
      wakeLoggedAt: wakeSide.wakeLoggedAt,
    );
  }

  Future<void> _persistPerformanceLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _performanceByDay.map((k, v) => MapEntry(k, _dailyPerformanceToMap(v))),
    );
    await prefs.setString(_performanceByDayJsonKey, encoded);
  }

  Future<void> _loadPerformanceLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_performanceByDayJsonKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final loaded = <String, DailyPerformance>{};
      decoded.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          loaded[key] = _dailyPerformanceFromFirestoreMap(value);
        }
      });
      if (!mounted || loaded.isEmpty) return;
      setState(() {
        for (final e in loaded.entries) {
          _performanceByDay[e.key] = e.value;
        }
      });
    } catch (_) {
      // Ignore corrupt local cache.
    }
  }

  Future<void> _saveCloudData() async {
    await _persistPerformanceLocal();
    final user = _signedInUser;
    if (user == null) return;

    final challenges = _customChallenges
        .map((c) => <String, dynamic>{'title': c.title, 'isDone': c.isDone})
        .toList();
    final logs = _completionLogs
        .map(
          (l) => <String, dynamic>{
            'title': l.title,
            'completedAt': l.completedAt.toIso8601String(),
          },
        )
        .toList();
    final performance = _performanceByDay.map(
      (key, value) => MapEntry(key, _dailyPerformanceToMap(value)),
    );
    final prefs = await SharedPreferences.getInstance();
    final localeCode = prefs.getString(kSleepyLocalePrefsKey) ?? 'en';
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'appData': {
        'userName': _userName,
        'showFirstSetupQuestion': _showFirstSetupQuestion,
        'bedtimeHour': _bedtime.hour,
        'bedtimeMinute': _bedtime.minute,
        'wakeupHour': _wakeupTime.hour,
        'wakeupMinute': _wakeupTime.minute,
        'bedtimeReminderMinutes': _bedtimeReminderMinutes,
        'localeCode': localeCode,
        'challenges': challenges,
        'completionLogs': logs,
        'performanceByDay': performance,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _loadCloudData() async {
    final user = _signedInUser;
    if (user == null || _cloudSyncInProgress) return;
    _cloudSyncInProgress = true;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final root = snapshot.data();
      final appData =
          (root?['appData'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

      final loadedBedtime = TimeOfDay(
        hour: (appData['bedtimeHour'] as int?) ?? _bedtime.hour,
        minute: (appData['bedtimeMinute'] as int?) ?? _bedtime.minute,
      );
      final loadedWakeup = TimeOfDay(
        hour: (appData['wakeupHour'] as int?) ?? _wakeupTime.hour,
        minute: (appData['wakeupMinute'] as int?) ?? _wakeupTime.minute,
      );
      final loadedReminderMinutes =
          (appData['bedtimeReminderMinutes'] as int?) ??
          _bedtimeReminderMinutes;

      final loadedChallenges = <UserChallenge>[];
      final rawChallenges = appData['challenges'] as List<dynamic>? ?? const [];
      for (final item in rawChallenges) {
        final map = item as Map<String, dynamic>;
        loadedChallenges.add(
          UserChallenge(
            title: (map['title'] as String?) ?? '',
            isDone: (map['isDone'] as bool?) ?? false,
          ),
        );
      }

      final loadedLogs = <ChallengeCompletionLog>[];
      final rawLogs = appData['completionLogs'] as List<dynamic>? ?? const [];
      for (final item in rawLogs) {
        final map = item as Map<String, dynamic>;
        final when = DateTime.tryParse((map['completedAt'] as String?) ?? '');
        if (when != null) {
          loadedLogs.add(
            ChallengeCompletionLog(
              title: (map['title'] as String?) ?? '',
              completedAt: when,
            ),
          );
        }
      }

      final loadedPerformance = <String, DailyPerformance>{};
      final rawPerformance =
          appData['performanceByDay'] as Map<String, dynamic>? ?? const {};
      rawPerformance.forEach((key, value) {
        final map = value as Map<String, dynamic>;
        loadedPerformance[key] = _dailyPerformanceFromFirestoreMap(map);
      });

      final localBefore = Map<String, DailyPerformance>.from(_performanceByDay);
      final mergedPerformance = <String, DailyPerformance>{};
      final allKeys = {
        ...localBefore.keys,
        ...loadedPerformance.keys,
      };
      for (final key in allKeys) {
        mergedPerformance[key] = _mergeDailyPerformance(
          localBefore[key],
          loadedPerformance[key],
        );
      }

      try {
        final dailySnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('daily_logs')
            .get();
        for (final doc in dailySnap.docs) {
          mergedPerformance[doc.id] = _mergeDailyPerformance(
            mergedPerformance[doc.id],
            dailyLogDocumentToPerformance(doc.data()),
          );
        }
      } catch (_) {
        // Offline or rules: rely on appData / local only.
      }

      final prefs = await SharedPreferences.getInstance();
      final cloudLocale = appData['localeCode'] as String?;
      if (!prefs.containsKey(kSleepyLocalePrefsKey) &&
          (cloudLocale == 'he' || cloudLocale == 'en')) {
        await prefs.setString(kSleepyLocalePrefsKey, cloudLocale!);
        if (mounted) {
          widget.onLocaleChanged(Locale(cloudLocale));
        }
      }

      if (!mounted) return;
      setState(() {
        _userName = (appData['userName'] as String?) ?? _userName;
        _showFirstSetupQuestion =
            (appData['showFirstSetupQuestion'] as bool?) ??
            _showFirstSetupQuestion;
        _bedtime = loadedBedtime;
        _wakeupTime = loadedWakeup;
        _bedtimeReminderMinutes = loadedReminderMinutes;
        _customChallenges
          ..clear()
          ..addAll(loadedChallenges);
        _completionLogs
          ..clear()
          ..addAll(loadedLogs);
        _performanceByDay
          ..clear()
          ..addAll(mergedPerformance);
      });
      await _persistPerformanceLocal();
      await SleepyNotifications.scheduleDailyBedtimeReminder(
        bedtime: _bedtime,
        minutesBefore: _bedtimeReminderMinutes,
        soundOption: _kBedtimeReminderSound,
      );
    } finally {
      _cloudSyncInProgress = false;
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    const serverClientId =
        '293153477845-arnv71fcslc74r7lqucmppj1am05qk6m.apps.googleusercontent.com';
    await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
    _googleInitialized = true;
  }

  Future<void> _signInWithGoogle() async {
    if (_isAuthLoading) return;
    SleepyUiSounds.playClick();
    setState(() => _isAuthLoading = true);
    try {
      await _ensureGoogleInitialized();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      final firebaseUser = userCredential.user;
      if (!mounted) return;
      setState(() {
        _signedInUser = userCredential.user ?? FirebaseAuth.instance.currentUser;
      });
      if (firebaseUser != null) {
        unawaited(
          FirebaseFirestore.instance
              .collection('users')
              .doc(firebaseUser.uid)
              .set({
                'displayName': firebaseUser.displayName ?? '',
                'email': firebaseUser.email ?? '',
                'photoUrl': firebaseUser.photoURL ?? '',
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true)),
        );
      }
      if (!mounted) return;
      SleepyUiSounds.playClick();
      final s = SleepyStrings.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.connectedGoogleSuccess)),
      );
    } catch (e) {
      if (!mounted) return;
      final s = SleepyStrings.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.googleSignInFailed(e))));
    } finally {
      if (mounted) {
        setState(() => _isAuthLoading = false);
      }
    }
  }

  Future<void> _signOutGoogle() async {
    if (_isAuthLoading) return;
    _detachDailyLogsListener();
    setState(() => _isAuthLoading = true);
    try {
      await _ensureGoogleInitialized();
      await GoogleSignIn.instance.signOut();
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      final s = SleepyStrings.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.signedOutGoogle)));
    } catch (e) {
      if (!mounted) return;
      final s = SleepyStrings.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.signOutFailed(e))));
    } finally {
      if (mounted) {
        setState(() => _isAuthLoading = false);
      }
    }
  }

  Future<void> _loadFirstSetupFlag() async {
    final prefs = await SharedPreferences.getInstance();
    final savedValue = prefs.getBool(_firstSetupKey);
    if (!mounted) return;
    setState(() => _showFirstSetupQuestion = savedValue ?? true);
  }

  Future<void> _completeInitialSetupIfNeeded() async {
    if (!_showFirstSetupQuestion) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_firstSetupKey, false);
    if (!mounted) return;
    setState(() => _showFirstSetupQuestion = false);
    await _saveCloudData();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString(_userNameKey) ?? '';
    if (!mounted) return;
    setState(() => _userName = savedName);
  }

  Future<void> _updateUserName(String name) async {
    final cleaned = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, cleaned);
    if (!mounted) return;
    setState(() => _userName = cleaned);
    await _saveCloudData();
  }

  Future<void> _loadBedtimeReminderMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    final savedValue = prefs.getInt(_bedtimeReminderMinutesKey) ?? 5;
    if (!mounted) return;
    setState(() => _bedtimeReminderMinutes = savedValue);
    await SleepyNotifications.scheduleDailyBedtimeReminder(
      bedtime: _bedtime,
      minutesBefore: _bedtimeReminderMinutes,
      soundOption: _kBedtimeReminderSound,
    );
  }

  Future<void> _updateBedtimeReminderMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bedtimeReminderMinutesKey, minutes);
    if (!mounted) return;
    setState(() => _bedtimeReminderMinutes = minutes);
    await SleepyNotifications.scheduleDailyBedtimeReminder(
      bedtime: _bedtime,
      minutesBefore: _bedtimeReminderMinutes,
      soundOption: _kBedtimeReminderSound,
    );
    await _saveCloudData();
  }

  Future<void> _updateBedtime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bedtimeHourKey, time.hour);
    await prefs.setInt(_bedtimeMinuteKey, time.minute);
    if (!mounted) return;
    setState(() => _bedtime = time);
    await SleepyNotifications.scheduleDailyBedtimeReminder(
      bedtime: _bedtime,
      minutesBefore: _bedtimeReminderMinutes,
      soundOption: _kBedtimeReminderSound,
    );
    await _completeInitialSetupIfNeeded();
    await _saveCloudData();
  }

  Future<void> _updateWakeupTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_wakeupHourKey, time.hour);
    await prefs.setInt(_wakeupMinuteKey, time.minute);
    if (!mounted) return;
    setState(() => _wakeupTime = time);
    await _completeInitialSetupIfNeeded();
    await _saveCloudData();
  }

  Future<void> _loadSleepSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    final bedtimeHour = prefs.getInt(_bedtimeHourKey);
    final bedtimeMinute = prefs.getInt(_bedtimeMinuteKey);
    final wakeupHour = prefs.getInt(_wakeupHourKey);
    final wakeupMinute = prefs.getInt(_wakeupMinuteKey);
    if (!mounted) return;
    setState(() {
      if (bedtimeHour != null && bedtimeMinute != null) {
        _bedtime = TimeOfDay(hour: bedtimeHour, minute: bedtimeMinute);
      }
      if (wakeupHour != null && wakeupMinute != null) {
        _wakeupTime = TimeOfDay(hour: wakeupHour, minute: wakeupMinute);
      }
    });
  }

  Future<void> _completeFirstTimeSetup({
    required String name,
    required TimeOfDay bedtime,
    required TimeOfDay wakeupTime,
  }) async {
    final cleanedName = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, cleanedName);
    await prefs.setInt(_bedtimeHourKey, bedtime.hour);
    await prefs.setInt(_bedtimeMinuteKey, bedtime.minute);
    await prefs.setInt(_wakeupHourKey, wakeupTime.hour);
    await prefs.setInt(_wakeupMinuteKey, wakeupTime.minute);
    await prefs.setBool(_firstSetupKey, false);
    if (!mounted) return;
    setState(() {
      _userName = cleanedName;
      _bedtime = bedtime;
      _wakeupTime = wakeupTime;
      _showFirstSetupQuestion = false;
    });
    await SleepyNotifications.scheduleDailyBedtimeReminder(
      bedtime: _bedtime,
      minutesBefore: _bedtimeReminderMinutes,
      soundOption: _kBedtimeReminderSound,
    );
    await _saveCloudData();
  }

  String _dayKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  void _markSleptOnTime(int sleepScore, String sleepAt) {
    final key = _dayKey(DateTime.now());
    final current = _performanceByDay[key] ?? const DailyPerformance();
    final before = Map<String, DailyPerformance>.from(_performanceByDay);
    final loggedAt = DateTime.now().toIso8601String();
    setState(() {
      _performanceByDay[key] = current.copyWith(
        sleptOnTime: true,
        sleepScore: sleepScore,
        sleepAt: sleepAt,
        sleepLoggedAt: loggedAt,
      );
    });
    _playAchievementSoundIfNewlyUnlocked(before, _performanceByDay);
    final u = _signedInUser;
    if (u != null) {
      unawaited(
        updateDailyScore(
          userId: u.uid,
          dateKey: key,
          performance: _performanceByDay[key]!,
        ),
      );
    }
    unawaited(_saveCloudData());
  }

  void _markWokeOnTime(int wakeScore, String wakeAt) {
    final key = _dayKey(DateTime.now());
    final current = _performanceByDay[key] ?? const DailyPerformance();
    final before = Map<String, DailyPerformance>.from(_performanceByDay);
    final loggedAt = DateTime.now().toIso8601String();
    setState(() {
      _performanceByDay[key] = current.copyWith(
        wokeOnTime: true,
        wakeScore: wakeScore,
        wakeAt: wakeAt,
        wakeLoggedAt: loggedAt,
      );
    });
    _playAchievementSoundIfNewlyUnlocked(before, _performanceByDay);
    final u = _signedInUser;
    if (u != null) {
      unawaited(
        updateDailyScore(
          userId: u.uid,
          dateKey: key,
          performance: _performanceByDay[key]!,
        ),
      );
    }
    unawaited(_saveCloudData());
  }

  int _totalXp() {
    const challengeXp = 40;
    const sleepGoalXp = 35;
    const wakeGoalXp = 25;
    const achievementXp = 120;

    final completedChallenges = _completionLogs.length;
    final sleepGoals = _performanceByDay.values
        .where((entry) => entry.sleptOnTime)
        .length;
    final wakeGoals = _performanceByDay.values
        .where((entry) => entry.wokeOnTime)
        .length;

    final perfectDays = _performanceByDay.values
        .where((entry) => entry.sleepScore >= 100 && entry.wokeOnTime)
        .length;
    final trackedDays = _performanceByDay.values
        .where((entry) => entry.score > 0)
        .length;
    final currentStreak = _currentPerfectStreak();
    final wakeGoalHitDays = _performanceByDay.values
        .where((entry) => entry.wokeOnTime)
        .length;
    final sleepGoalHitDays = _performanceByDay.values
        .where((entry) => entry.sleptOnTime)
        .length;
    final score150PlusDays = _performanceByDay.values
        .where((entry) => entry.score >= 150)
        .length;
    final sleepOnTimeRunStreak =
        _consecutiveSleepOnTimeStreak(_performanceByDay);
    final strongAverageScore =
        _averageScoreAtLeast90(_performanceByDay, minTrackedDays: 5);
    final unlockedAchievements =
        (trackedDays >= 1 ? 1 : 0) +
        (perfectDays >= 1 ? 1 : 0) +
        (wakeGoalHitDays >= 5 ? 1 : 0) +
        (sleepGoalHitDays >= 5 ? 1 : 0) +
        (score150PlusDays >= 5 ? 1 : 0) +
        (perfectDays >= 3 ? 1 : 0) +
        (perfectDays >= 7 ? 1 : 0) +
        (currentStreak >= 3 ? 1 : 0) +
        (sleepOnTimeRunStreak >= 7 ? 1 : 0) +
        (strongAverageScore ? 1 : 0);

    return completedChallenges * challengeXp +
        sleepGoals * sleepGoalXp +
        wakeGoals * wakeGoalXp +
        unlockedAchievements * achievementXp;
  }

  int _currentPerfectStreak() {
    var streak = 0;
    var day = DateTime.now();
    while (true) {
      final key = _dayKey(day);
      final score = (_performanceByDay[key] ?? const DailyPerformance()).score;
      if (score >= 150) {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  String? _tryAddChallenge(String value) {
    final s = SleepyStrings.of(context);
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return s.challengeEmptyError;
    }
    if (_customChallenges.length >= 2) {
      return s.challengeMaxError;
    }
    setState(() => _customChallenges.add(UserChallenge(title: trimmed)));
    SleepyUiSounds.playClick();
    unawaited(_saveCloudData());
    return null;
  }

  void _removeChallengeAt(int index) {
    if (index < 0 || index >= _customChallenges.length) return;
    setState(() => _customChallenges.removeAt(index));
    unawaited(_saveCloudData());
  }

  void _toggleChallengeDone(int index) {
    if (index < 0 || index >= _customChallenges.length) return;
    final current = _customChallenges[index];
    final nextDone = !current.isDone;
    setState(() {
      _customChallenges[index] = current.copyWith(isDone: nextDone);
      if (nextDone) {
        _completionLogs.add(
          ChallengeCompletionLog(
            title: current.title,
            completedAt: DateTime.now(),
          ),
        );
      }
    });
    if (nextDone) {
      SleepyUiSounds.playClick();
    }
    unawaited(_saveCloudData());
  }

  Widget _buildCurrentPage() {
    switch (_index) {
      case 0:
        final todayPerf =
            _performanceByDay[_dayKey(DateTime.now())] ??
            const DailyPerformance();
        return HomeScreen(
          challenges: _customChallenges,
          onToggleChallengeDone: _toggleChallengeDone,
          bedtime: _bedtime,
          wakeupTime: _wakeupTime,
          userName: _userName,
          bedtimeReminderMinutes: _bedtimeReminderMinutes,
          showFirstSetupQuestion: _showFirstSetupQuestion,
          onSleepOnTime: _markSleptOnTime,
          onWakeOnTime: _markWokeOnTime,
          todaySleepScore: todayPerf.sleepScore,
          todayWakeScore: todayPerf.wakeScore,
          todayTotalScore: todayPerf.score,
          xp: _totalXp(),
        );
      case 1:
        return ChallengesScreen(
          challenges: _customChallenges,
          completionLogs: _completionLogs,
          onAddChallenge: _tryAddChallenge,
          onRemoveChallenge: _removeChallengeAt,
          onToggleChallengeDone: _toggleChallengeDone,
        );
      case 2:
        return CalendarScreen(performanceByDay: _performanceByDay);
      case 3:
        return SettingsScreen(
          bedtime: _bedtime,
          wakeupTime: _wakeupTime,
          userName: _userName,
          signedInUser: _signedInUser,
          isAuthLoading: _isAuthLoading,
          isLightMode: widget.isLightMode,
          uiSoundsEnabled: widget.uiSoundsEnabled,
          bedtimeReminderMinutes: _bedtimeReminderMinutes,
          onUserNameChanged: (name) {
            _updateUserName(name);
          },
          onLightModeChanged: widget.onLightModeChanged,
          onUiSoundsChanged: widget.onUiSoundsChanged,
          onLocaleChanged: widget.onLocaleChanged,
          onBedtimeReminderMinutesChanged: (minutes) {
            _updateBedtimeReminderMinutes(minutes);
          },
          onGoogleSignIn: _signInWithGoogle,
          onGoogleSignOut: _signOutGoogle,
          onBedtimeChanged: (time) {
            _updateBedtime(time);
          },
          onWakeupTimeChanged: (time) {
            _updateWakeupTime(time);
          },
        );
      default:
        return RewardsScreen(
          performanceByDay: _performanceByDay,
          bedtime: _bedtime,
          wakeupTime: _wakeupTime,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showFirstSetupQuestion) {
      return _FirstTimeSetupScreen(
        initialName: _userName,
        initialBedtime: _bedtime,
        initialWakeupTime: _wakeupTime,
        onComplete: _completeFirstTimeSetup,
      );
    }
    final s = SleepyStrings.of(context);
    return Scaffold(
      body: _buildCurrentPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          SleepyUiSounds.playClick();
          setState(() => _index = value);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_rounded),
            label: s.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.flag_rounded),
            label: s.navChallenges,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_rounded),
            label: s.navCalendar,
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_rounded),
            label: s.navSettings,
          ),
          NavigationDestination(
            icon: const Icon(Icons.emoji_events_rounded),
            label: s.navRewards,
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.challenges,
    required this.onToggleChallengeDone,
    required this.bedtime,
    required this.wakeupTime,
    required this.userName,
    required this.bedtimeReminderMinutes,
    required this.showFirstSetupQuestion,
    required this.onSleepOnTime,
    required this.onWakeOnTime,
    required this.todaySleepScore,
    required this.todayWakeScore,
    required this.todayTotalScore,
    required this.xp,
  });

  final List<UserChallenge> challenges;
  final void Function(int) onToggleChallengeDone;
  final TimeOfDay bedtime;
  final TimeOfDay wakeupTime;
  final String userName;
  final int bedtimeReminderMinutes;
  final bool showFirstSetupQuestion;
  final void Function(int score, String sleepAt) onSleepOnTime;
  final void Function(int wakeScore, String wakeAt) onWakeOnTime;
  final int todaySleepScore;
  final int todayWakeScore;
  /// Combined score when both sleep + wake exist; otherwise whichever side has points.
  final int todayTotalScore;
  final int xp;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const int _fillStartsBeforeBedMinutes = 60;
  static const int _fillStartsBeforeWakeMinutes = 480;
  /// Same calendar day: allow logging sleep up to this many minutes after bedtime.
  static const int _sleepGraceAfterBedMinutes = 120;
  static const int _confettiCount = 30;
  static const Duration _wakeButtonCooldown = Duration(minutes: 20);
  late Timer _ticker;
  late final AnimationController _confettiController;
  List<_SleepConfettiParticle> _confettiParticles = const [];
  DateTime _now = DateTime.now();
  bool _isSleepPhase = true;
  DateTime? _wakeAllowedAt;

  @override
  void initState() {
    super.initState();
    _confettiController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2200),
        )..addStatusListener((status) {
          if (!mounted) return;
          if (status == AnimationStatus.completed ||
              status == AnimationStatus.dismissed) {
            setState(() {});
          }
        });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  DateTime _nextOccurrence(TimeOfDay time) {
    final todayTarget = DateTime(
      _now.year,
      _now.month,
      _now.day,
      time.hour,
      time.minute,
    );
    return todayTarget.isAfter(_now)
        ? todayTarget
        : todayTarget.add(const Duration(days: 1));
  }

  int _minutesUntilBedtime() {
    final secondsLeft = _nextOccurrence(
      widget.bedtime,
    ).difference(_now).inSeconds;
    if (secondsLeft <= 0) return 0;
    return (secondsLeft / 60).ceil();
  }

  /// Today's scheduled bedtime on the calendar date of [_now]. Used for the
  /// SLEEP NOW window (not [_nextOccurrence], which jumps to tomorrow after bed passes).
  DateTime _bedtimeTodayOnCalendar() {
    return DateTime(
      _now.year,
      _now.month,
      _now.day,
      widget.bedtime.hour,
      widget.bedtime.minute,
    );
  }

  /// Allowed: up to 60 minutes *before* today's bedtime, or up to
  /// [_sleepGraceAfterBedMinutes] *after* today's bedtime (same calendar day).
  bool _isSleepNowAllowed() {
    final bedtimeToday = _bedtimeTodayOnCalendar();
    final minutesUntilTodayBed = bedtimeToday.difference(_now).inMinutes;
    if (minutesUntilTodayBed > 60) return false;
    if (minutesUntilTodayBed >= 0) return true;
    final minutesLate = -minutesUntilTodayBed;
    return minutesLate <= _sleepGraceAfterBedMinutes;
  }

  double _bedtimeFillPercent() {
    final secondsLeft = _nextOccurrence(
      widget.bedtime,
    ).difference(_now).inSeconds;
    final fillStartSeconds = _fillStartsBeforeBedMinutes * 60;
    final alertSeconds = widget.bedtimeReminderMinutes * 60;
    final fillWindow = fillStartSeconds - alertSeconds;
    if (secondsLeft >= fillStartSeconds) {
      return 0;
    }
    if (secondsLeft <= alertSeconds) {
      return 1;
    }
    return ((fillStartSeconds - secondsLeft) / fillWindow).clamp(0, 1);
  }

  double _wakeupFillPercent() {
    final secondsLeft = _nextOccurrence(
      widget.wakeupTime,
    ).difference(_now).inSeconds;
    final fillStartSeconds = _fillStartsBeforeWakeMinutes * 60;
    if (secondsLeft >= fillStartSeconds) {
      return 0;
    }
    if (secondsLeft <= 0) {
      return 1;
    }
    return ((fillStartSeconds - secondsLeft) / fillStartSeconds).clamp(0, 1);
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _countdownText() {
    final s = SleepyStrings.of(context);
    final minutesLeft = _minutesUntilBedtime();
    if (minutesLeft <= 0) {
      return s.bedtimeNow;
    }
    if (minutesLeft == 1) {
      return s.minutesLeftOne;
    }
    return s.minutesLeftN(minutesLeft);
  }

  int _sleepScoreNow() {
    final bedtimeToday = DateTime(
      _now.year,
      _now.month,
      _now.day,
      widget.bedtime.hour,
      widget.bedtime.minute,
    );
    final minutesDiff = _now.difference(bedtimeToday).inMinutes;
    // On time or early: full 100. Each minute after scheduled bedtime costs 1 point.
    if (minutesDiff <= 0) {
      return 100;
    }
    return (100 - minutesDiff).clamp(0, 100);
  }

  int _wakeScoreNow() {
    final wakeTargetToday = DateTime(
      _now.year,
      _now.month,
      _now.day,
      widget.wakeupTime.hour,
      widget.wakeupTime.minute,
    );
    final minutesDiff = _now.difference(wakeTargetToday).inMinutes;
    // On time or early: full 50. Each minute after scheduled wake costs 1 point.
    if (minutesDiff <= 0) {
      return 50;
    }
    return (50 - minutesDiff).clamp(0, 50);
  }

  void _triggerSleepConfetti() {
    final random = math.Random();
    _confettiParticles = List.generate(_confettiCount, (index) {
      return _SleepConfettiParticle(
        xStart: random.nextDouble(),
        fallSpeed: 0.7 + random.nextDouble() * 0.6,
        sway: 14 + random.nextDouble() * 26,
        size: 10 + random.nextDouble() * 14,
        rotationStart: random.nextDouble() * math.pi,
        rotationSpeed: (random.nextDouble() - 0.5) * 3,
        isMoon: index.isEven,
        color: index.isEven ? const Color(0xFFD9F6FF) : const Color(0xFF93C5FD),
      );
    });
    _confettiController
      ..reset()
      ..forward();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.userName.trim().isNotEmpty
                          ? s.welcomeNamed(widget.userName.trim())
                          : s.sleepTrackerTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1220),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF60A5FA)),
                  ),
                  child: Text(
                    s.xpValue(widget.xp),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFBFDBFE),
                    ),
                  ),
                ),
              ),
              if (widget.todaySleepScore > 0 ||
                  widget.todayWakeScore > 0) ...[
                const SizedBox(height: 10),
                Card(
                  color: const Color(0xFF1E293B),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.dailySummaryTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.todaySleepScore > 0 &&
                                  widget.todayWakeScore > 0
                              ? s.dailySummaryBoth(
                                  widget.todaySleepScore,
                                  widget.todayWakeScore,
                                  widget.todayTotalScore,
                                )
                              : widget.todaySleepScore > 0
                              ? s.dailySummarySleepOnly(widget.todaySleepScore)
                              : s.dailySummaryWakeOnly(widget.todayWakeScore),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Color(0xFFCBD5E1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const SizedBox(height: 8),
              if (_isSleepPhase)
                _BedtimeQuestionCard(
                  fillPercent: _bedtimeFillPercent(),
                  selectedTime: _formatTime(widget.bedtime),
                  countdownLabel: _countdownText(),
                  showQuestionTitle: false,
                )
              else
                _WakeupQuestionCard(
                  fillPercent: _wakeupFillPercent(),
                  selectedTime: _formatTime(widget.wakeupTime),
                ),
              const SizedBox(height: 16),
              if (_isSleepPhase)
                _PrimaryActionButton(
                  label: s.sleepNow,
                  onPressed: () {
                    SleepyUiSounds.playClick();
                    if (!_isSleepNowAllowed()) {
                      final bedtimeToday = _bedtimeTodayOnCalendar();
                      final minutesUntilTodayBed =
                          bedtimeToday.difference(_now).inMinutes;
                      if (minutesUntilTodayBed > 60) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.sleepWindowTooEarly(
                                minutesUntilTodayBed.clamp(0, 9999),
                              ),
                            ),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.sleepTooLate(_sleepGraceAfterBedMinutes),
                            ),
                          ),
                        );
                      }
                      return;
                    }
                    final sleepAt =
                        '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
                    final sleepScore = _sleepScoreNow();
                    widget.onSleepOnTime(sleepScore, sleepAt);
                    if (sleepScore == 100) {
                      _triggerSleepConfetti();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(s.sleepSavedPoints(sleepScore)),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            s.sleepSavedLate(sleepScore),
                          ),
                        ),
                      );
                    }
                    setState(() {
                      _isSleepPhase = false;
                      _wakeAllowedAt = DateTime.now().add(_wakeButtonCooldown);
                    });
                  },
                )
              else
                _PrimaryActionButton(
                  label: s.wakeNow,
                  onPressed: () {
                    SleepyUiSounds.playClick();
                    final now = DateTime.now();
                    if (_wakeAllowedAt != null &&
                        now.isBefore(_wakeAllowedAt!)) {
                      final minutesLeft =
                          _wakeAllowedAt!.difference(now).inMinutes + 1;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            s.wakeWaitMinutes(minutesLeft),
                          ),
                        ),
                      );
                      return;
                    }
                    final wakeAt =
                        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
                    final wakeScore = _wakeScoreNow();
                    widget.onWakeOnTime(wakeScore, wakeAt);
                    setState(() => _isSleepPhase = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          wakeScore >= 50
                              ? s.wakeSavedOnTime(wakeScore)
                              : s.wakeSavedLate(wakeScore),
                        ),
                      ),
                    );
                  },
                ),
              if (widget.challenges.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(
                          s.yourChallenges,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        ...widget.challenges.asMap().entries.map(
                          (entry) => ListTile(
                            dense: true,
                            leading: IconButton(
                              onPressed: () {
                                widget.onToggleChallengeDone(entry.key);
                                setState(() {});
                              },
                              icon: Icon(
                                entry.value.isDone
                                    ? Icons.check_circle_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: entry.value.isDone
                                    ? const Color(0xFF7DD3FC)
                                    : const Color(0xFF94A3B8),
                              ),
                            ),
                            title: Text(
                              entry.value.title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                decoration: entry.value.isDone
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_confettiController.isAnimating)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confettiController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _SleepConfettiPainter(
                        particles: _confettiParticles,
                        progress: _confettiController.value,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SleepConfettiParticle {
  const _SleepConfettiParticle({
    required this.xStart,
    required this.fallSpeed,
    required this.sway,
    required this.size,
    required this.rotationStart,
    required this.rotationSpeed,
    required this.isMoon,
    required this.color,
  });

  final double xStart;
  final double fallSpeed;
  final double sway;
  final double size;
  final double rotationStart;
  final double rotationSpeed;
  final bool isMoon;
  final Color color;
}

class _SleepConfettiPainter extends CustomPainter {
  const _SleepConfettiPainter({
    required this.particles,
    required this.progress,
  });

  final List<_SleepConfettiParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (particles.isEmpty) return;
    final clampedProgress = progress.clamp(0.0, 1.0);
    final opacity = (1 - clampedProgress).clamp(0.0, 1.0);
    for (var i = 0; i < particles.length; i++) {
      final particle = particles[i];
      final localProgress = (clampedProgress * particle.fallSpeed).clamp(
        0.0,
        1.0,
      );
      final x =
          particle.xStart * size.width +
          math.sin((localProgress * 2 * math.pi) + i) * particle.sway;
      final y = -30 + (size.height + 60) * localProgress;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(
        particle.rotationStart + localProgress * particle.rotationSpeed,
      );

      final color = particle.color.withValues(alpha: opacity);
      if (particle.isMoon) {
        _drawMoon(canvas, particle.size, color);
      } else {
        _drawStar(canvas, particle.size, color);
      }
      canvas.restore();
    }
  }

  void _drawStar(Canvas canvas, double size, Color color) {
    final paint = Paint()..color = color;
    final path = Path();
    final outerRadius = size;
    final innerRadius = size * 0.45;
    for (int i = 0; i < 10; i++) {
      final isOuter = i.isEven;
      final radius = isOuter ? outerRadius : innerRadius;
      final angle = -math.pi / 2 + (math.pi / 5) * i;
      final point = Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawMoon(Canvas canvas, double size, Color color) {
    final paint = Paint()..color = color;
    canvas.drawCircle(Offset.zero, size, paint);
    final cutout = Paint()..color = const Color(0xFF1E293B);
    canvas.drawCircle(Offset(size * 0.45, -size * 0.2), size * 0.9, cutout);
  }

  @override
  bool shouldRepaint(covariant _SleepConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.particles != particles;
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 300,
        height: 88,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF4F8DFF),
            elevation: 16,
            shadowColor: const Color(0xFF1E3A8A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          ),
          onPressed: onPressed,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x804F8DFF),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFF8FBFF),
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BedtimeQuestionCard extends StatelessWidget {
  const _BedtimeQuestionCard({
    required this.fillPercent,
    required this.selectedTime,
    required this.countdownLabel,
    required this.showQuestionTitle,
  });

  final double fillPercent;
  final String selectedTime;
  final String countdownLabel;
  final bool showQuestionTitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (showQuestionTitle)
              Text(
                SleepyStrings.of(context).whenSleepQuestion,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: 16),
            _LiquidSleepCircle(fillPercent: fillPercent),
            const SizedBox(height: 12),
            Text(SleepyStrings.of(context).sleepAtLabel(selectedTime)),
            const SizedBox(height: 4),
            Text(countdownLabel),
          ],
        ),
      ),
    );
  }
}

class _LiquidSleepCircle extends StatefulWidget {
  const _LiquidSleepCircle({required this.fillPercent});

  final double fillPercent;

  @override
  State<_LiquidSleepCircle> createState() => _LiquidSleepCircleState();
}

class _LiquidSleepCircleState extends State<_LiquidSleepCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      height: 190,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: 0.15,
          end: widget.fillPercent.clamp(0.0, 1.0),
        ),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF87A9FF), width: 2),
            ),
            child: ClipOval(
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _LiquidWavePainter(
                      fillPercent: value,
                      phase: _waveController.value * 2 * math.pi,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WakeupQuestionCard extends StatelessWidget {
  const _WakeupQuestionCard({
    required this.fillPercent,
    required this.selectedTime,
  });

  final double fillPercent;
  final String selectedTime;

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              s.whenWakeQuestion,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            _LiquidSleepCircle(fillPercent: fillPercent),
            const SizedBox(height: 12),
            Text(s.wakeSelectedLabel(selectedTime)),
            const SizedBox(height: 16),
            Text(s.changeTimeFromSettings),
          ],
        ),
      ),
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  _LiquidWavePainter({required this.fillPercent, required this.phase});

  final double fillPercent;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xFF0E1F38);
    canvas.drawRect(Offset.zero & size, background);

    final baseY = size.height * (1 - fillPercent);
    final amplitude = math.max(4.0, 10.0 - (fillPercent * 3));
    final waveLength = size.width / 1.1;

    final pathBack = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x++) {
      final y =
          baseY + amplitude * math.sin((2 * math.pi * x / waveLength) + phase);
      pathBack.lineTo(x, y);
    }
    pathBack.lineTo(size.width, size.height);
    pathBack.close();

    final pathFront = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x++) {
      final y =
          baseY +
          (amplitude * 0.65) *
              math.sin((2 * math.pi * x / waveLength) + phase + 1.3);
      pathFront.lineTo(x, y);
    }
    pathFront.lineTo(size.width, size.height);
    pathFront.close();

    final backPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
      ).createShader(Offset.zero & size);
    final frontPaint = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: 0.45);
    final highlightPaint = Paint()..color = Colors.white.withValues(alpha: 0.2);

    canvas.drawPath(pathBack, backPaint);
    canvas.drawPath(pathFront, frontPaint);
    canvas.drawCircle(Offset(size.width * 0.5, baseY - 2), 3.5, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) {
    return oldDelegate.fillPercent != fillPercent || oldDelegate.phase != phase;
  }
}

class ChallengeTile extends StatelessWidget {
  const ChallengeTile({super.key, required this.title, required this.points});

  final String title;
  final int points;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.check_circle_outline_rounded),
        title: Text(title),
        subtitle: Text(SleepyStrings.of(context).pointsLabel(points)),
        trailing: Checkbox(value: false, onChanged: (_) {}),
      ),
    );
  }
}

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({
    super.key,
    required this.challenges,
    required this.completionLogs,
    required this.onAddChallenge,
    required this.onRemoveChallenge,
    required this.onToggleChallengeDone,
  });

  final List<UserChallenge> challenges;
  final List<ChallengeCompletionLog> completionLogs;
  final String? Function(String) onAddChallenge;
  final void Function(int) onRemoveChallenge;
  final void Function(int) onToggleChallengeDone;

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final TextEditingController _challengeController = TextEditingController();
  ChallengeHistoryRange _historyRange = ChallengeHistoryRange.weekly;

  @override
  void dispose() {
    _challengeController.dispose();
    super.dispose();
  }

  void _submitChallenge() {
    final s = SleepyStrings.of(context);
    final errorMessage = widget.onAddChallenge(_challengeController.text);
    if (errorMessage == null) {
      _challengeController.clear();
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.challengeAdded)));
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(errorMessage)));
  }

  bool _isInCurrentWeek(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));
    return !date.isBefore(startOfWeek) && date.isBefore(endOfWeek);
  }

  bool _isInCurrentMonth(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  List<ChallengeCompletionLog> _filteredLogs() {
    final logs = widget.completionLogs.where((log) {
      if (_historyRange == ChallengeHistoryRange.weekly) {
        return _isInCurrentWeek(log.completedAt);
      }
      return _isInCurrentMonth(log.completedAt);
    }).toList();
    logs.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return logs;
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    final historyLogs = _filteredLogs();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            s.challengesTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _challengeController,
            decoration: InputDecoration(
              hintText: s.challengeHint,
              filled: true,
              fillColor: const Color(0xFF0F172A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _submitChallenge,
            child: Text(s.addChallengeCount(widget.challenges.length)),
          ),
          const SizedBox(height: 14),
          if (widget.challenges.isEmpty)
            Text(
              s.noChallengesYet,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            )
          else
            ...widget.challenges.asMap().entries.map(
                  (entry) => Card(
                    color: entry.value.isDone
                        ? const Color(0xFF020617)
                        : Theme.of(context).cardColor,
                    child: ListTile(
                      onTap: () {
                        widget.onToggleChallengeDone(entry.key);
                        setState(() {});
                      },
                      leading: Icon(
                        entry.value.isDone
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: entry.value.isDone
                            ? const Color(0xFF7DD3FC)
                            : const Color(0xFF94A3B8),
                      ),
                      title: Text(
                        entry.value.title,
                        style: TextStyle(
                          color: entry.value.isDone
                              ? const Color(0xFFE2E8F0)
                              : null,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          decoration: entry.value.isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () {
                          widget.onRemoveChallenge(entry.key);
                          setState(() {});
                        },
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 18),
          Text(
            s.completedHistory,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          SegmentedButton<ChallengeHistoryRange>(
            segments: [
              ButtonSegment(
                value: ChallengeHistoryRange.weekly,
                label: Text(s.thisWeek),
              ),
              ButtonSegment(
                value: ChallengeHistoryRange.monthly,
                label: Text(s.thisMonth),
              ),
            ],
            selected: {_historyRange},
            onSelectionChanged: (selection) {
              setState(() => _historyRange = selection.first);
            },
          ),
          const SizedBox(height: 10),
          if (historyLogs.isEmpty)
            Text(
              s.noCompletedInPeriod,
              textAlign: TextAlign.center,
            )
          else
            ...historyLogs.map(
              (log) => Card(
                color: const Color(0xFF020617),
                child: ListTile(
                  leading: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF7DD3FC),
                  ),
                  title: Text(
                    log.title,
                    style: const TextStyle(
                      color: Color(0xFFE2E8F0),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.performanceByDay});

  final Map<String, DailyPerformance> performanceByDay;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarRange _selectedRange = CalendarRange.weekly;
  CalendarMetric _selectedMetric = CalendarMetric.sleepTime;

  /// Calendar day shown in the header; weekly mode uses the week that contains this date.
  late DateTime _calendarCursor;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _calendarCursor = DateTime(n.year, n.month, n.day);
  }

  void _shiftCalendarMonth(int deltaMonths) {
    final cur = _calendarCursor;
    final targetFirst = DateTime(cur.year, cur.month + deltaMonths, 1);
    final dim = DateTime(targetFirst.year, targetFirst.month + 1, 0).day;
    final d = cur.day.clamp(1, dim);
    _calendarCursor = DateTime(targetFirst.year, targetFirst.month, d);
  }

  void _shiftCalendarWeek(int deltaWeeks) {
    _calendarCursor = _calendarCursor.add(Duration(days: 7 * deltaWeeks));
  }

  void _goPrevCalendar() {
    SleepyUiSounds.playClick();
    setState(() {
      if (_selectedRange == CalendarRange.weekly) {
        _shiftCalendarWeek(-1);
      } else {
        _shiftCalendarMonth(-1);
      }
    });
  }

  void _goNextCalendar() {
    SleepyUiSounds.playClick();
    setState(() {
      if (_selectedRange == CalendarRange.weekly) {
        _shiftCalendarWeek(1);
      } else {
        _shiftCalendarMonth(1);
      }
    });
  }

  List<_PerformancePoint?> _weeklyPoints() {
    final anchor = _calendarCursor;
    final daysFromSunday = anchor.weekday % 7;
    final startOfWeek =
        DateTime(anchor.year, anchor.month, anchor.day - daysFromSunday);
    return List<_PerformancePoint?>.generate(7, (index) {
      final day = DateTime(
        startOfWeek.year,
        startOfWeek.month,
        startOfWeek.day + index,
      );
      final key = _dayKey(day);
      final performance =
          widget.performanceByDay[key] ?? const DailyPerformance();
      return _PerformancePoint(
        label: '${day.day}',
        sleepScore: performance.sleepScore,
        wakeScore: performance.wakeScore,
        sleepAt: performance.sleepAt,
        wakeAt: performance.wakeAt,
      );
    });
  }

  /// Days of [_calendarCursor]'s month in a Sun–Sat grid (leading/trailing null padding).
  List<_PerformancePoint?> _monthlyPoints() {
    final y = _calendarCursor.year;
    final m = _calendarCursor.month;
    final first = DateTime(y, m, 1);
    final leadingBlanks = first.weekday % 7;
    final daysInMonth = DateTime(y, m + 1, 0).day;
    final out = <_PerformancePoint?>[...List.filled(leadingBlanks, null)];
    for (var d = 1; d <= daysInMonth; d++) {
      final day = DateTime(y, m, d);
      final key = _dayKey(day);
      final performance =
          widget.performanceByDay[key] ?? const DailyPerformance();
      out.add(
        _PerformancePoint(
          label: '$d',
          sleepScore: performance.sleepScore,
          wakeScore: performance.wakeScore,
          sleepAt: performance.sleepAt,
          wakeAt: performance.wakeAt,
        ),
      );
    }
    while (out.length % 7 != 0) {
      out.add(null);
    }
    return out;
  }

  String _dayKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  List<_PerformancePoint?> _currentPoints() {
    switch (_selectedRange) {
      case CalendarRange.weekly:
        return _weeklyPoints();
      case CalendarRange.monthly:
        return _monthlyPoints();
    }
  }

  Color _scoreToTile(int score, CalendarMetric metric) {
    final max = metric == CalendarMetric.sleepTime ? 100 : 50;
    final t = max <= 0 ? 0.0 : (score.clamp(0, max)) / max;
    return Color.lerp(const Color(0xFF3A2F63), const Color(0xFFA78BFA), t)!;
  }

  String _metricLabel(SleepyStrings s) =>
      _selectedMetric == CalendarMetric.sleepTime
      ? s.sleepTimes
      : s.wakeTimes;

  String _monthTitle(BuildContext context) {
    final loc = Localizations.localeOf(context).toString();
    return DateFormat.yMMMM(loc).format(_calendarCursor);
  }

  List<String> _weekDayLabels(BuildContext context) {
    final loc = Localizations.localeOf(context).toString();
    final refSunday = DateTime(2023, 1, 1);
    return List.generate(
      7,
      (i) => DateFormat.E(loc).format(refSunday.add(Duration(days: i))),
    );
  }

  String _rangeLabel(SleepyStrings s) {
    switch (_selectedRange) {
      case CalendarRange.weekly:
        return s.weekly;
      case CalendarRange.monthly:
        return s.monthly;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    final points = _currentPoints();
    final weekLabels = _weekDayLabels(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF9C6BFF), Color(0xFF6D4ED6)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x551F1147),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  children: [
                    Text(
                      s.weeklyJournalTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _goPrevCalendar,
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                          tooltip: MaterialLocalizations.of(context)
                              .previousMonthTooltip,
                        ),
                        Expanded(
                          child: Text(
                            _monthTitle(context),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _goNextCalendar,
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                          ),
                          tooltip:
                              MaterialLocalizations.of(context).nextMonthTooltip,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SegmentedButton<CalendarRange>(
                  style: ButtonStyle(
                    side: WidgetStateProperty.all(
                      const BorderSide(color: Color(0xFFCBBAFF)),
                    ),
                    backgroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return const Color(0x99FFFFFF);
                      }
                      return const Color(0x33FFFFFF);
                    }),
                    foregroundColor: WidgetStateProperty.all(Colors.white),
                  ),
                  segments: [
                    ButtonSegment(
                      value: CalendarRange.weekly,
                      label: Text(s.weekly),
                    ),
                    ButtonSegment(
                      value: CalendarRange.monthly,
                      label: Text(s.monthly),
                    ),
                  ],
                  selected: {_selectedRange},
                  onSelectionChanged: (selection) {
                    SleepyUiSounds.playClick();
                    setState(() => _selectedRange = selection.first);
                  },
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SegmentedButton<CalendarMetric>(
                  style: ButtonStyle(
                    side: WidgetStateProperty.all(
                      const BorderSide(color: Color(0xFFCBBAFF)),
                    ),
                    backgroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return const Color(0x99FFFFFF);
                      }
                      return const Color(0x33FFFFFF);
                    }),
                    foregroundColor: WidgetStateProperty.all(Colors.white),
                  ),
                  segments: [
                    ButtonSegment(
                      value: CalendarMetric.sleepTime,
                      icon: const Icon(Icons.nightlight_round),
                      label: Text(s.calendarSleep),
                    ),
                    ButtonSegment(
                      value: CalendarMetric.wakeTime,
                      icon: const Icon(Icons.wb_sunny_rounded),
                      label: Text(s.calendarWake),
                    ),
                  ],
                  selected: {_selectedMetric},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedMetric = selection.first);
                  },
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '${_rangeLabel(s)} ${_metricLabel(s)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2EEFF),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: weekLabels
                            .map(
                              (label) => Expanded(
                                child: Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    color: Color(0xFF8B7AB8),
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: GridView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: points.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                crossAxisSpacing: 2,
                                mainAxisSpacing: 2,
                                childAspectRatio: 0.72,
                              ),
                          itemBuilder: (context, index) {
                            final point = points[index];
                            if (point == null) {
                              return const SizedBox.expand();
                            }
                            final metricPts =
                                point.metricScore(_selectedMetric);
                            return Container(
                              decoration: BoxDecoration(
                                color: _scoreToTile(
                                  metricPts,
                                  _selectedMetric,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0x55FFFFFF),
                                  width: 2.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    if (_selectedRange ==
                                        CalendarRange.monthly) {
                                      return Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.center,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                point.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              if (metricPts > 0) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  '$metricPts',
                                                  maxLines: 1,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      );
                                    }
                                    final veryCompact =
                                        constraints.maxHeight < 42;
                                    // Above ~70px the large font Column still exceeds typical cell height.
                                    final compact =
                                        constraints.maxHeight < 96;
                                    final dayFont = compact ? 19.0 : 22.0;
                                    final timeFont = compact ? 13.0 : 17.0;
                                    if (veryCompact) {
                                      return Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.center,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                point.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              if (metricPts > 0) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  '$metricPts',
                                                  maxLines: 1,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      );
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                        horizontal: 2,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.center,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              point.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: dayFont,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            SizedBox(height: compact ? 2 : 6),
                                            Text(
                                              _selectedMetric ==
                                                      CalendarMetric.sleepTime
                                                  ? point.sleepAt
                                                  : point.wakeAt,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: timeFont,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            if (metricPts > 0) ...[
                                              SizedBox(height: compact ? 2 : 4),
                                              Text(
                                                s.pointsShort(metricPts),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: compact ? 11 : 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformancePoint {
  const _PerformancePoint({
    required this.label,
    required this.sleepScore,
    required this.wakeScore,
    required this.sleepAt,
    required this.wakeAt,
  });

  final String label;
  final int sleepScore;
  final int wakeScore;
  final String sleepAt;
  final String wakeAt;

  int metricScore(CalendarMetric metric) {
    return metric == CalendarMetric.sleepTime ? sleepScore : wakeScore;
  }
}

class _FirstTimeSetupScreen extends StatefulWidget {
  const _FirstTimeSetupScreen({
    required this.initialName,
    required this.initialBedtime,
    required this.initialWakeupTime,
    required this.onComplete,
  });

  final String initialName;
  final TimeOfDay initialBedtime;
  final TimeOfDay initialWakeupTime;
  final Future<void> Function({
    required String name,
    required TimeOfDay bedtime,
    required TimeOfDay wakeupTime,
  })
  onComplete;

  @override
  State<_FirstTimeSetupScreen> createState() => _FirstTimeSetupScreenState();
}

class _FirstTimeSetupScreenState extends State<_FirstTimeSetupScreen> {
  late final TextEditingController _nameController;
  late TimeOfDay _bedtime;
  late TimeOfDay _wakeupTime;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _bedtime = widget.initialBedtime;
    _wakeupTime = widget.initialWakeupTime;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickBedtime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _bedtime,
    );
    if (picked == null) return;
    setState(() => _bedtime = picked);
  }

  Future<void> _pickWakeupTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _wakeupTime,
    );
    if (picked == null) return;
    setState(() => _wakeupTime = picked);
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    await widget.onComplete(
      name: name,
      bedtime: _bedtime,
      wakeupTime: _wakeupTime,
    );
    if (!mounted) return;
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    final canContinue = _nameController.text.trim().isNotEmpty && !_saving;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.firstSetup,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: s.nameOrNickname,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.whatTimeSleep),
                        trailing: Text(
                          _formatTime(_bedtime),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        onTap: _pickBedtime,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.whatTimeWake),
                        trailing: Text(
                          _formatTime(_wakeupTime),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        onTap: _pickWakeupTime,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: canContinue ? _submit : null,
                        child: Text(_saving ? s.saving : s.continueLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const String _sleepyContactRecipient = 'shilohdhd1@gmail.com';
const String _sleepyContactSubject = 'New Contact Inquiry from Sleepy App';

String _sleepyContactBody(String name, String email, String message) {
  return 'Name: $name\n'
      'Reply-to / email: $email\n\n'
      'Message:\n$message';
}

Future<bool> _launchContactMailto(String name, String email, String message) {
  final uri = Uri(
    scheme: 'mailto',
    path: _sleepyContactRecipient,
    queryParameters: <String, String>{
      'subject': _sleepyContactSubject,
      'body': _sleepyContactBody(name, email, message),
    },
  );
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

void showSleepyContactForm(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SleepyContactFormContent(scaffoldMessenger: messenger),
      );
    },
  );
}

class SleepyContactFormContent extends StatefulWidget {
  const SleepyContactFormContent({
    super.key,
    required this.scaffoldMessenger,
  });

  final ScaffoldMessengerState scaffoldMessenger;

  @override
  State<SleepyContactFormContent> createState() =>
      _SleepyContactFormContentState();
}

class _SleepyContactFormContentState extends State<SleepyContactFormContent> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _sending = true);
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final message = _messageController.text.trim();

    try {
      await FlutterEmailSender.send(
        Email(
          subject: _sleepyContactSubject,
          body: _sleepyContactBody(name, email, message),
          recipients: const [_sleepyContactRecipient],
        ),
      );
      if (!mounted) return;
      final s = SleepyStrings.of(context);
      Navigator.of(context).pop();
      widget.scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            s.emailOpenedHint,
          ),
        ),
      );
    } catch (_) {
      try {
        final ok = await _launchContactMailto(name, email, message);
        if (!mounted) return;
        final s = SleepyStrings.of(context);
        if (ok) {
          Navigator.of(context).pop();
          widget.scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(
                s.emailOpenedHint,
              ),
            ),
          );
        } else {
          widget.scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(s.couldNotOpenEmailApp),
            ),
          );
        }
      } catch (e) {
        if (!mounted) return;
        final s = SleepyStrings.of(context);
        widget.scaffoldMessenger.showSnackBar(
          SnackBar(content: Text(s.couldNotOpenEmail(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = SleepyStrings.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.contactUs,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${s.contactIntro}$_sleepyContactRecipient.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: s.nameLabel,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return s.pleaseEnterName;
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: s.emailLabel,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return s.pleaseEnterEmail;
                }
                if (!v.contains('@') || !v.contains('.')) {
                  return s.pleaseValidEmail;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _messageController,
              minLines: 4,
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                labelText: s.messageLabel,
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return s.pleaseEnterMessage;
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _sending ? null : _send,
              child: _sending
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(s.send),
            ),
          ],
        ),
      ),
    );
  }
}

/// Legal / accessibility declaration (informational; not legal advice).
class AccessibilityDeclarationScreen extends StatelessWidget {
  const AccessibilityDeclarationScreen({super.key});

  static const String _declarationBody = '''
Accessibility statement, limitation of liability, and usage clarifications — Sleepy app

Purpose of the app
The app is intended to help you track sleep habits and daily routines in a general, recreational way only. Content, notifications, data, and suggestions shown in the app do not constitute medical, psychological, nutritional, legal, or any other professional advice, and are not a substitute for examination, diagnosis, or treatment by a physician, qualified professional, or appropriate advisor.

Use at your own risk
Use of the app, including reliance on information displayed in it, is solely at your own discretion and risk. The developers do not guarantee any particular outcome, complete accuracy, or full suitability for every health or personal situation.

Limitation of liability
To the maximum extent permitted by law, there shall be no liability toward the developers, operators, or infrastructure providers for any direct, indirect, incidental, consequential, or special damages, including loss of profit, data, or use, arising from the app, its use, or reliance on the software.

Accessibility
We work to improve app accessibility for users with diverse needs, within reason and subject to technological, business, and regulatory constraints. There is no commitment to meet a specific accessibility standard or to achieve full accessibility at all times on every platform.

Changes
App features, terms, and statements may be updated from time to time. Continued use after an update constitutes acceptance of the updated version, where permitted by law.

Legal advice
This document is for general clarification only and does not constitute legal advice. For binding legal opinion, consult a qualified attorney in the relevant jurisdiction.
''';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Force English UI chrome (back tooltip, etc.) and LTR even when the device locale is Hebrew.
    return Localizations.override(
      context: context,
      locale: const Locale('en'),
      child: Directionality(
        textDirection: ui.TextDirection.ltr,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Accessibility and legal notice'),
          ),
          body: Scrollbar(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: SelectableText(
                _declarationBody,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.userName,
    required this.signedInUser,
    required this.isAuthLoading,
    required this.onUserNameChanged,
    required this.isLightMode,
    required this.onLightModeChanged,
    required this.uiSoundsEnabled,
    required this.onUiSoundsChanged,
    required this.onLocaleChanged,
    required this.bedtimeReminderMinutes,
    required this.onBedtimeReminderMinutesChanged,
    required this.onGoogleSignIn,
    required this.onGoogleSignOut,
    required this.bedtime,
    required this.wakeupTime,
    required this.onBedtimeChanged,
    required this.onWakeupTimeChanged,
  });

  final String userName;
  final User? signedInUser;
  final bool isAuthLoading;
  final ValueChanged<String> onUserNameChanged;
  final bool isLightMode;
  final ValueChanged<bool> onLightModeChanged;
  final bool uiSoundsEnabled;
  final ValueChanged<bool> onUiSoundsChanged;
  final ValueChanged<Locale> onLocaleChanged;
  final int bedtimeReminderMinutes;
  final ValueChanged<int> onBedtimeReminderMinutesChanged;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onGoogleSignOut;
  final TimeOfDay bedtime;
  final TimeOfDay wakeupTime;
  final ValueChanged<TimeOfDay> onBedtimeChanged;
  final ValueChanged<TimeOfDay> onWakeupTimeChanged;

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _googleAccountLabel(User user, SleepyStrings s) {
    final email = user.email;
    if (email != null && email.isNotEmpty) return email;
    final name = user.displayName;
    if (name != null && name.isNotEmpty) return name;
    return s.googleAccountFallback;
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Text(
              s.settingsTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.googleAccountSection,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    signedInUser == null
                        ? s.notConnected
                        : s.connectedAs(
                            _googleAccountLabel(signedInUser!, s),
                          ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: isAuthLoading
                        ? null
                        : (signedInUser == null
                              ? onGoogleSignIn
                              : onGoogleSignOut),
                    child: Text(
                      isAuthLoading
                          ? s.pleaseWait
                          : (signedInUser == null
                                ? s.connectGoogle
                                : s.disconnectGoogle),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: SwitchListTile(
              title: Text(s.lightMode),
              subtitle: Text(s.lightModeSubtitle),
              value: isLightMode,
              onChanged: onLightModeChanged,
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.volume_up_rounded),
              title: Text(s.uiSoundsTitle),
              subtitle: Text(s.uiSoundsSubtitle),
              value: uiSoundsEnabled,
              onChanged: onUiSoundsChanged,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.language_rounded),
              title: Text(s.languageChangeTitle),
              subtitle: Text(
                s.languageActiveLine(
                  Localizations.localeOf(context).languageCode == 'he'
                      ? s.hebrew
                      : s.english,
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                final loc = Localizations.localeOf(context);
                showModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (sheetCtx) {
                    final ss = SleepyStrings.of(sheetCtx);
                    return SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                            child: Text(
                              ss.chooseLanguageTitle,
                              style: Theme.of(sheetCtx).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          ListTile(
                            leading: const Icon(Icons.translate_rounded),
                            title: Text(ss.hebrew),
                            trailing: loc.languageCode == 'he'
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF7DD3FC),
                                  )
                                : null,
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              onLocaleChanged(const Locale('he'));
                            },
                          ),
                          ListTile(
                            leading: const Icon(Icons.translate_outlined),
                            title: Text(ss.english),
                            trailing: loc.languageCode == 'en'
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF7DD3FC),
                                  )
                                : null,
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              onLocaleChanged(const Locale('en'));
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              title: Text(s.bedtimeReminder),
              subtitle: Text(s.bedtimeReminderMinutes(bedtimeReminderMinutes)),
              trailing: DropdownButton<int>(
                value: bedtimeReminderMinutes,
                underline: const SizedBox.shrink(),
                items: const [5, 10, 15, 30, 45, 60]
                    .map(
                      (minutes) => DropdownMenuItem<int>(
                        value: minutes,
                        child: Text('$minutes'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    onBedtimeReminderMinutesChanged(value);
                  }
                },
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.mail_outline_rounded),
              title: Text(s.contactUs),
              subtitle: Text(s.contactUsSubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showSleepyContactForm(context),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.accessibility_new_rounded),
              title: Text(s.accessibility),
              subtitle: Text(s.accessibilitySubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (context) => const AccessibilityDeclarationScreen(),
                  ),
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              title: Text(s.userName),
              subtitle: Text(userName.isEmpty ? s.notSet : userName),
              trailing: const Icon(Icons.edit_rounded),
              onTap: () async {
                final controller = TextEditingController(text: userName);
                final saved = await showDialog<String>(
                  context: context,
                  builder: (dialogContext) {
                    final ds = SleepyStrings.of(dialogContext);
                    return AlertDialog(
                      title: Text(ds.enterUserName),
                      content: TextField(
                        controller: controller,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: ds.typeYourName,
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: Text(ds.cancel),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(controller.text),
                          child: Text(ds.save),
                        ),
                      ],
                    );
                  },
                );
                if (saved != null) {
                  onUserNameChanged(saved);
                }
              },
            ),
          ),
          Card(
            child: ListTile(
              title: Text(s.bedtimeTarget),
              trailing: Text(_formatTime(bedtime)),
              onTap: () async {
                final selected = await showTimePicker(
                  context: context,
                  initialTime: bedtime,
                );
                if (selected != null) {
                  onBedtimeChanged(selected);
                }
              },
            ),
          ),
          Card(
            child: ListTile(
              title: Text(s.wakeupTarget),
              trailing: Text(_formatTime(wakeupTime)),
              onTap: () async {
                final selected = await showTimePicker(
                  context: context,
                  initialTime: wakeupTime,
                );
                if (selected != null) {
                  onWakeupTimeChanged(selected);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

int _perfectDaysForRewards(Map<String, DailyPerformance> performanceByDay) {
  return performanceByDay.values
      .where((entry) => entry.score == 150)
      .length;
}

int _streakDaysForRewards(Map<String, DailyPerformance> performanceByDay) {
  var streak = 0;
  var day = DateTime.now();
  while (true) {
    final key =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    final score =
        (performanceByDay[key] ?? const DailyPerformance()).score;
    if (score == 150) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    } else {
      break;
    }
  }
  return streak;
}

/// Consecutive calendar days ending today where sleep was logged on time.
int _consecutiveSleepOnTimeStreak(Map<String, DailyPerformance> m) {
  var streak = 0;
  var day = DateTime.now();
  while (true) {
    final key =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    if ((m[key] ?? const DailyPerformance()).sleptOnTime) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    } else {
      break;
    }
  }
  return streak;
}

/// Average combined daily score across days with any logged score (score > 0).
bool _averageScoreAtLeast90(
  Map<String, DailyPerformance> m, {
  required int minTrackedDays,
}) {
  final scores = m.values.map((e) => e.score).where((s) => s > 0).toList();
  if (scores.length < minTrackedDays) return false;
  final sum = scores.fold<int>(0, (a, b) => a + b);
  return sum >= 90 * scores.length;
}

/// Matches [RewardsScreen] `rewards` list order; index 0 is always true (First Step).
List<bool> _rewardUnlockStates(
  Map<String, DailyPerformance> m, {
  required int wakeGoalHitDays,
  required int sleepGoalHitDays,
  required int score150PlusDays,
}) {
  final perfectDays = _perfectDaysForRewards(m);
  final streak = _streakDaysForRewards(m);
  final sleepRun = _consecutiveSleepOnTimeStreak(m);
  final strongAvg = _averageScoreAtLeast90(m, minTrackedDays: 5);
  return [
    true,
    perfectDays >= 1,
    wakeGoalHitDays >= 5,
    sleepGoalHitDays >= 5,
    score150PlusDays >= 5,
    perfectDays >= 3,
    perfectDays >= 7,
    streak >= 3,
    sleepRun >= 7,
    strongAvg,
  ];
}

int _goalHitDays(
  Map<String, DailyPerformance> m, {
  required bool Function(DailyPerformance) predicate,
}) {
  return m.values.where(predicate).length;
}

bool _hadAnyNewAchievementUnlock(
  Map<String, DailyPerformance> before,
  Map<String, DailyPerformance> after,
) {
  final oldFlags = _rewardUnlockStates(
    before,
    wakeGoalHitDays: _goalHitDays(before, predicate: (e) => e.wokeOnTime),
    sleepGoalHitDays: _goalHitDays(before, predicate: (e) => e.sleptOnTime),
    score150PlusDays: _goalHitDays(before, predicate: (e) => e.score >= 150),
  );
  final newFlags = _rewardUnlockStates(
    after,
    wakeGoalHitDays: _goalHitDays(after, predicate: (e) => e.wokeOnTime),
    sleepGoalHitDays: _goalHitDays(after, predicate: (e) => e.sleptOnTime),
    score150PlusDays: _goalHitDays(after, predicate: (e) => e.score >= 150),
  );
  final n = oldFlags.length < newFlags.length ? oldFlags.length : newFlags.length;
  for (var i = 1; i < n; i++) {
    if (!oldFlags[i] && newFlags[i]) return true;
  }
  return false;
}

void _playAchievementSoundIfNewlyUnlocked(
  Map<String, DailyPerformance> before,
  Map<String, DailyPerformance> after,
) {
  if (_hadAnyNewAchievementUnlock(before, after)) {
    SleepyUiSounds.playAchievement();
  }
}

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({
    super.key,
    required this.performanceByDay,
    required this.bedtime,
    required this.wakeupTime,
  });

  final Map<String, DailyPerformance> performanceByDay;
  final TimeOfDay bedtime;
  final TimeOfDay wakeupTime;

  int _perfectDays() {
    return _perfectDaysForRewards(performanceByDay);
  }

  int _currentStreak() {
    return _streakDaysForRewards(performanceByDay);
  }

  Future<void> _showRewardDetails(
    BuildContext context,
    _RewardItem reward,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _RewardDetailsDialog(reward: reward),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    final perfectDays = _perfectDays();
    final streak = _currentStreak();
    final sleepOnTimeRunStreak =
        _consecutiveSleepOnTimeStreak(performanceByDay);
    final strongAverage =
        _averageScoreAtLeast90(performanceByDay, minTrackedDays: 5);
    final wakeGoalDays =
        performanceByDay.values.where((e) => e.wokeOnTime).length;
    final sleepGoalDays =
        performanceByDay.values.where((e) => e.sleptOnTime).length;
    final score150Days =
        performanceByDay.values.where((e) => e.score >= 150).length;
    final w = formatGoalTime(wakeupTime);
    final b = formatGoalTime(bedtime);

    final rewards = [
      _RewardItem(
        title: s.rewardFirstStep,
        subtitle: s.rewardFirstStepSub,
        unlocked: true,
      ),
      _RewardItem(
        title: s.rewardPerfectDay,
        subtitle: s.rewardPerfectDaySub,
        unlocked: perfectDays >= 1,
      ),
      _RewardItem(
        title: s.rewardWakeRhythmTitle,
        subtitle: s.rewardWakeRhythmSub(w),
        unlocked: wakeGoalDays >= 5,
      ),
      _RewardItem(
        title: s.rewardSleepRhythm,
        subtitle: s.rewardSleepRhythmSub(b),
        unlocked: sleepGoalDays >= 5,
      ),
      _RewardItem(
        title: s.rewardScoreMilestone,
        subtitle: s.rewardScoreMilestoneSub,
        unlocked: score150Days >= 5,
      ),
      _RewardItem(
        title: s.rewardConsistency3,
        subtitle: s.rewardConsistency3Sub,
        unlocked: perfectDays >= 3,
      ),
      _RewardItem(
        title: s.rewardConsistency7,
        subtitle: s.rewardConsistency7Sub,
        unlocked: perfectDays >= 7,
      ),
      _RewardItem(
        title: s.rewardHotStreak,
        subtitle: s.rewardHotStreakSub,
        unlocked: streak >= 3,
      ),
      _RewardItem(
        title: s.rewardSleepOnTimeStreak7Title,
        subtitle: s.rewardSleepOnTimeStreak7Sub,
        unlocked: sleepOnTimeRunStreak >= 7,
      ),
      _RewardItem(
        title: s.rewardStrongAverageTitle,
        subtitle: s.rewardStrongAverageSub,
        unlocked: strongAverage,
      ),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Text(
              s.rewardsTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              s.perfectDaysStreakLine(perfectDays, streak),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 14),
          ...rewards.map(
            (reward) => Card(
              child: ListTile(
                leading: Icon(
                  reward.unlocked
                      ? Icons.emoji_events_rounded
                      : Icons.lock_outline_rounded,
                  color: reward.unlocked
                      ? const Color(0xFF7DD3FC)
                      : const Color(0xFF64748B),
                ),
                title: Text(reward.title),
                subtitle: Text(reward.subtitle),
                minLeadingWidth: 56,
                trailing: Text(
                  reward.unlocked ? s.unlocked : s.locked,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: reward.unlocked
                        ? const Color(0xFF7DD3FC)
                        : const Color(0xFF94A3B8),
                  ),
                ),
                onTap: () {
                  if (reward.unlocked) {
                    SleepyUiSounds.playAchievement();
                  }
                  _showRewardDetails(context, reward);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardItem {
  const _RewardItem({
    required this.title,
    required this.subtitle,
    required this.unlocked,
  });

  final String title;
  final String subtitle;
  final bool unlocked;
}

class _RewardDetailsDialog extends StatefulWidget {
  const _RewardDetailsDialog({required this.reward});

  final _RewardItem reward;

  @override
  State<_RewardDetailsDialog> createState() => _RewardDetailsDialogState();
}

class _RewardDetailsDialogState extends State<_RewardDetailsDialog>
    with SingleTickerProviderStateMixin {
  final GlobalKey _shareCardKey = GlobalKey();
  late final AnimationController _confettiController;
  late final List<_SleepConfettiParticle> _confettiParticles;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _confettiParticles = List.generate(28, (index) {
      return _SleepConfettiParticle(
        xStart: (index + 0.5) / 28,
        fallSpeed: 0.75 + (index % 6) * 0.15,
        sway: 14 + (index % 5) * 3,
        size: 5 + (index % 4) * 2.0,
        rotationStart: index * 0.4,
        rotationSpeed: 1.1 + (index % 5) * 0.5,
        isMoon: index.isEven,
        color: index.isEven ? const Color(0xFFFDE68A) : const Color(0xFFBFDBFE),
      );
    });
    if (widget.reward.unlocked) {
      _confettiController.forward();
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _shareAsImage() async {
    if (_isSharing) return;
    final s = SleepyStrings.of(context);
    setState(() => _isSharing = true);
    try {
      final boundary =
          _shareCardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/sleepy_reward_${widget.reward.title}.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          text: s.achievementShareLine(widget.reward.title),
          files: [XFile(file.path)],
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    final statusColor = widget.reward.unlocked
        ? const Color(0xFF22C55E)
        : const Color(0xFF94A3B8);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Stack(
        children: [
          RepaintBoundary(
            key: _shareCardKey,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                ),
                border: Border.all(color: const Color(0xFF334155)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        widget.reward.unlocked
                            ? Icons.workspace_premium_rounded
                            : Icons.lock_outline_rounded,
                        color: const Color(0xFF7DD3FC),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.reward.title,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.reward.subtitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFCFE3FF),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1220),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.reward.unlocked
                          ? s.statusUnlocked
                          : s.statusLocked,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(s.close),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: widget.reward.unlocked && !_isSharing
                              ? _shareAsImage
                              : null,
                          icon: const Icon(Icons.share_rounded),
                          label: Text(_isSharing ? s.preparing : s.share),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (widget.reward.unlocked)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confettiController,
                  builder: (context, child) {
                    if (_confettiController.isDismissed ||
                        _confettiController.isCompleted) {
                      return const SizedBox.shrink();
                    }
                    return CustomPaint(
                      painter: _SleepConfettiPainter(
                        particles: _confettiParticles,
                        progress: _confettiController.value,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label),
        trailing: Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
