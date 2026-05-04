import 'package:flutter/material.dart';

/// App copy for English and Hebrew. Material [locale] drives RTL/LTR via
/// [MaterialApp]; this class supplies custom strings.
class SleepyStrings {
  SleepyStrings(this.locale);

  final Locale locale;

  bool get isHebrew => locale.languageCode == 'he';

  String _e(String en, String he) => isHebrew ? he : en;

  // --- Navigation & shell ---
  String get appTitle => _e('Sleepy', 'Sleepy');
  String get navHome => _e('Home', 'בית');
  String get navChallenges => _e('Challenges', 'אתגרים');
  String get navCalendar => _e('Calendar', 'לוח שנה');
  String get navSettings => _e('Settings', 'הגדרות');
  String get navRewards => _e('Rewards', 'פרסים');

  /// Drag-only furniture mini-game (wall + floor; four PNG pieces).
  String get roomArrangeTitle => _e('Arrange the room', 'סידור החדר');
  String get roomArrangeHint => _e(
        'Drag the pieces — only these four items in an empty room (wall & floor).',
        'גרור את ארבעת החפצים בלבד בחדר ריק — רק קיר ורצפה, בלי רהיטים אחרים.',
      );

  // --- Home ---
  String welcomeNamed(String name) =>
      _e('Welcome $name, good to see you', 'שלום $name, טוב לראות אותך');
  String get sleepTrackerTitle => _e('Sleep Tracker', 'מעקב שינה');
  String get xpLabel => _e('XP', 'נק׳ ניסיון');
  String xpValue(int xp) => '$xpLabel $xp';
  String get dailySummaryTitle => _e('Daily summary', 'סיכום יומי');
  String dailySummaryBoth(int sleep, int wake, int total) => _e(
        'Sleep $sleep pts · Wake $wake pts · Total $total pts',
        'שינה $sleep נק׳ · קימה $wake נק׳ · סה״כ $total נק׳',
      );
  String dailySummarySleepOnly(int sleep) =>
      _e('Sleep $sleep pts', 'שינה $sleep נק׳');
  String dailySummaryWakeOnly(int wake) =>
      _e('Wake $wake pts', 'קימה $wake נק׳');
  String get sleepNow => _e('SLEEP NOW!', 'לישון עכשיו');
  String get wakeNow => _e('WOKE UP NOW!', 'קימה');
  String get yourChallenges => _e('Your Challenges', 'האתגרים שלך');
  String sleepWindowTooEarly(int minutes) => _e(
        'Sleep can be logged from one hour before until one hour after bedtime. Window opens in $minutes min.',
        'ניתן לרשום שינה משעה לפני ועד שעה אחרי שעת השינה שהוגדרה. החלון נפתח בעוד $minutes דק׳.',
      );
  String get sleepOutsideBedtimeWindow => _e(
        'Sleep can only be logged within one hour before or one hour after your set bedtime.',
        'ניתן לרשום שינה רק משעה לפני ועד שעה אחרי שעת השינה שהוגדרה.',
      );
  String wakeWindowTooEarly(int minutes) => _e(
        'Wake can be logged from one hour before until one hour after wake time. Window opens in $minutes min.',
        'ניתן לרשום קימה משעה לפני ועד שעה אחרי שעת ההקמה שהוגדרה. החלון נפתח בעוד $minutes דק׳.',
      );
  String get wakeOutsideWakeWindow => _e(
        'Wake can only be logged within one hour before or one hour after your set wake time.',
        'ניתן לרשום קימה רק משעה לפני ועד שעה אחרי שעת ההקמה שהוגדרה.',
      );
  String sleepSavedPoints(int p) =>
      _e('Sleep saved: $p points.', 'שינה נשמרה: $p נק׳.');
  String sleepSavedLate(int p) =>
      _e('Sleep saved with late score: $p.', 'שינה נשמרה עם ציון מאוחר: $p.');
  String wakeWaitMinutes(int minutes) => _e(
        'Please wait about $minutes more minutes before pressing WOKE UP NOW!',
        'המתן בערך $minutes דק׳ נוספות לפני לחיצה על קימה!',
      );
  String wakeSavedOnTime(int p) =>
      _e('Wake saved: $p pts.', 'קימה נשמרה: $p נק׳.');
  String wakeSavedLate(int p) =>
      _e('Wake saved with late score: $p pts.', 'קימה נשמרה עם ציון מאוחר: $p נק׳.');

  String get bedtimeNow => _e('It is bedtime now', 'זו שעת השינה');
  String get minutesLeftOne =>
      _e('1 minute left to bedtime', 'נותרה דקה אחת לשינה');
  String minutesLeftN(int n) =>
      _e('$n minutes left to bedtime', 'נותרו $n דקות לשינה');

  // --- Bedtime / wake cards ---
  String get whenSleepQuestion =>
      _e('When do you want to go to sleep?', 'מתי תרצה ללכת לישון?');
  String sleepAtLabel(String time) =>
      _e('You should sleep at $time', 'מומלץ לישון ב־$time');
  String get whenWakeQuestion =>
      _e('When do you want to wake up?', 'מתי תרצה להתעורר?');
  String wakeSelectedLabel(String time) =>
      _e('Selected time: $time', 'שעה נבחרת: $time');
  String get changeTimeFromSettings =>
      _e('Change this time from Settings', 'ניתן לשנות ב״הגדרות״');

  // --- Challenges ---
  String get challengesTitle => _e('Challenges', 'אתגרים');
  String get challengeHint => _e('Write your challenge', 'כתוב את האתגר שלך');
  String addChallengeCount(int n) =>
      _e('Add Challenge ($n/2)', 'הוסף אתגר ($n/2)');
  String get noChallengesYet => _e('No challenges yet', 'אין אתגרים עדיין');
  String get completedHistory => _e('Completed History', 'היסטוריית השלמות');
  String get thisWeek => _e('This Week', 'השבוע');
  String get thisMonth => _e('This Month', 'החודש');
  String get noCompletedInPeriod => _e(
        'No completed challenges in selected period',
        'אין אתגרים שהושלמו בתקופה שנבחרה',
      );
  String get challengeAdded => _e('Challenge added.', 'האתגר נוסף.');
  String get challengeEmptyError =>
      _e('Please write a challenge first.', 'נא לכתוב אתגר לפני ההוספה.');
  String get challengeMaxError => _e(
        'You can add up to 2 challenges only.',
        'ניתן להוסיף עד 2 אתגרים בלבד.',
      );
  String pointsLabel(int p) => _e('$p points', '$p נק׳');

  // --- Calendar ---
  String get weeklyJournalTitle => _e('Weekly Journal', 'יומן שבועי');
  String get sleepTimes => _e('Sleep times', 'זמני שינה');
  String get wakeTimes => _e('Wake times', 'זמני קימה');
  String get weekly => _e('Weekly', 'שבועי');
  String get monthly => _e('Monthly', 'חודשי');
  String get calendarSleep => _e('Sleep', 'שינה');
  String get calendarWake => _e('Wake', 'קימה');
  String pointsShort(int p) => _e('$p pts', '$p נק׳');

  // --- First setup ---
  String get firstSetup => _e('First setup', 'הגדרה ראשונה');
  String get nameOrNickname => _e('Name or nickname', 'שם או כינוי');
  String get whatTimeSleep => _e('What time do you want to sleep?', 'באיזו שעה תרצה לישון?');
  String get whatTimeWake => _e('What time do you want to wake up?', 'באיזו שעה תרצה להתעורר?');
  String get saving => _e('Saving...', 'שומר...');
  String get continueLabel => _e('Continue', 'המשך');

  // --- Google / settings ---
  String get connectedGoogleSuccess =>
      _e('Connected with Google successfully.', 'התחברות לגוגל הצליחה.');
  String googleSignInFailed(Object e) =>
      _e('Google sign-in failed: $e', 'התחברות לגוגל נכשלה: $e');
  String get signedOutGoogle => _e('Signed out from Google.', 'התנתקת מגוגל.');
  String signOutFailed(Object e) =>
      _e('Sign-out failed: $e', 'התנתקות נכשלה: $e');

  String get settingsTitle => _e('Settings', 'הגדרות');
  String get googleAccountSection => _e('Google account', 'חשבון גוגל');
  String get notConnected => _e('Not connected', 'לא מחובר');
  String connectedAs(String label) =>
      _e('Connected: $label', 'מחובר: $label');
  String get pleaseWait => _e('Please wait...', 'המתן...');
  String get connectGoogle => _e('Connect with Google', 'התחבר עם גוגל');
  String get disconnectGoogle => _e('Disconnect Google', 'התנתק מגוגל');
  String get googleAccountFallback => _e('Google account', 'חשבון גוגל');
  String get lightMode => _e('Light mode', 'מצב בהיר');
  String get lightModeSubtitle =>
      _e('White and light-cyan colors', 'צבעים בהירים ותכלת');
  String get uiSoundsTitle => _e('Sound effects', 'אפקטי סאונד');
  String get uiSoundsSubtitle => _e(
        'Button taps and achievement sounds in the app',
        'צלילי לחיצות והישגים באפליקציה',
      );
  String get bedtimeReminder => _e('Bedtime reminder', 'תזכורת לשינה');
  String bedtimeReminderMinutes(int m) =>
      _e('$m min before bedtime', '$m דק׳ לפני שינה');
  String get contactUs => _e('Contact us', 'צור קשר');
  String get contactUsSubtitle => _e(
        'Name, email, and message to our team',
        'שם, אימייל והודעה לצוות',
      );
  String get accessibility => _e('Accessibility', 'נגישות');
  String get accessibilitySubtitle => _e(
        'Legal notice and accessibility statement',
        'הצהרה משפטית ונגישות',
      );
  String get userName => _e('User name', 'שם משתמש');
  String get notSet => _e('Not set', 'לא הוגדר');
  String get enterUserName => _e('Enter user name', 'הזן שם משתמש');
  String get typeYourName => _e('Type your name', 'הקלד את שמך');
  String get cancel => _e('Cancel', 'ביטול');
  String get save => _e('Save', 'שמירה');
  String get bedtimeTarget => _e('Bedtime target', 'יעד שעת שינה');
  String get wakeupTarget => _e('Wake-up target', 'יעד שעת התעוררות');

  String get languageTitle => _e('Language', 'שפה');
  String get languageSubtitle =>
      _e('Hebrew (RTL) or English (LTR)', 'עברית (ימין־שמאל) או אנגלית');
  /// Settings tile: opens language picker (עברית / English).
  String get languageChangeTitle =>
      _e('Change interface language', 'שינוי שפת הממשק');
  String languageActiveLine(String displayName) => _e(
        'Active: $displayName · tap to switch',
        'שפה פעילה: $displayName · לחץ להחלפה',
      );
  String get chooseLanguageTitle =>
      _e('Choose language', 'בחר שפה');
  String get english => _e('English', 'English');
  String get hebrew => _e('Hebrew', 'עברית');

  // --- Contact form ---
  String get contactIntro => _e(
        'We will open your email app with this message addressed to ',
        'נפתח את אפליקציית המייל עם ההודעה לכתובת ',
      );
  String get nameLabel => _e('Name', 'שם');
  String get emailLabel => _e('Email', 'אימייל');
  String get messageLabel => _e('Message', 'הודעה');
  String get send => _e('Send', 'שליחה');
  String get emailOpenedHint => _e(
        'Your email app opened. Tap Send there to deliver your message.',
        'אפליקציית המייל נפתחה. לחץ ״שלח״ שם כדי לשלוח.',
      );
  String get couldNotOpenEmailApp => _e(
        'Could not open an email app on this device.',
        'לא ניתן לפתוח אפליקציית מייל במכשיר זה.',
      );
  String couldNotOpenEmail(Object e) =>
      _e('Could not open email: $e', 'לא ניתן לפתוח מייל: $e');
  String get pleaseEnterName => _e('Please enter your name', 'נא להזין שם');
  String get pleaseEnterEmail => _e('Please enter your email', 'נא להזין אימייל');
  String get pleaseValidEmail =>
      _e('Please enter a valid email address', 'נא להזין כתובת אימייל תקינה');
  String get pleaseEnterMessage => _e('Please enter a message', 'נא להזין הודעה');

  // --- Rewards ---
  String get rewardsTitle => _e('Rewards', 'פרסים');
  String perfectDaysStreakLine(int perfect, int streak) => _e(
        'Perfect days: $perfect | Current streak: $streak',
        'ימים מושלמים: $perfect | רצף נוכחי: $streak',
      );
  String get rewardFirstStep => _e('First Step', 'צעד ראשון');
  String get rewardFirstStepSub => _e(
        'Complete your first tracked day',
        'השלם את יום המעקב הראשון שלך',
      );
  String get rewardPerfectDay => _e('Perfect Day', 'יום מושלם');
  String get rewardPerfectDaySub => _e(
        'Complete both sleep and wake goals in one day',
        'השלם יעדי שינה וקימה באותו יום',
      );
  String get rewardWakeRhythmTitle => _e(
        'Wake rhythm (goal-based)',
        'קצב קימה (לפי יעד)',
      );
  String rewardWakeRhythmSub(String w) => _e(
        'Log wake on time on 5+ days — your target is before $w',
        'רשום קימה בזמן ב־5+ ימים — היעד שלך לפני $w',
      );
  String rewardSleepRhythmSub(String b) => _e(
        'Log sleep on time on 5+ nights — your target is before $b',
        'רשום שינה בזמן ב־5+ לילות — היעד שלך לפני $b',
      );
  String get rewardSleepRhythm => _e(
        'Sleep rhythm (goal-based)',
        'קצב שינה (לפי יעד)',
      );
  String get rewardScoreMilestone => _e('Score milestone', 'אבן דרך בציון');
  String get rewardScoreMilestoneSub => _e(
        'Reach combined score 150+ on 5+ separate days',
        'הגע לציון משולב 150+ ב־5+ ימים נפרדים',
      );
  String get rewardConsistency3 => _e('Consistency 3', 'עקביות 3');
  String get rewardConsistency3Sub => _e('3 perfect days', '3 ימים מושלמים');
  String get rewardConsistency7 => _e('Consistency 7', 'עקביות 7');
  String get rewardConsistency7Sub => _e('7 perfect days', '7 ימים מושלמים');
  String get rewardHotStreak => _e('Hot Streak', 'רצף חם');
  String get rewardHotStreakSub => _e('3-day perfect streak', 'רצף של 3 ימים מושלמים');
  String get rewardSleepOnTimeStreak7Title =>
      _e('Seven nights on time', 'שבעה לילות בזמן');
  String get rewardSleepOnTimeStreak7Sub => _e(
        'Log sleep on time 7 days in a row (including today)',
        'רשום שינה בזמן 7 ימים ברצף (כולל היום)',
      );
  String get rewardStrongAverageTitle =>
      _e('Strong average', 'ממוצע חזק');
  String get rewardStrongAverageSub => _e(
        'Average combined score of 90+ over at least 5 tracked days',
        'ממוצע ציון משולב של 90+ לפחות ב־5 ימי מעקב',
      );
  String get unlocked => _e('Unlocked', 'נפתח');
  String get locked => _e('Locked', 'נעול');
  String get statusUnlocked => _e('Status: Unlocked', 'סטטוס: נפתח');
  String get statusLocked => _e('Status: Locked', 'סטטוס: נעול');
  String get close => _e('Close', 'סגור');
  String get preparing => _e('Preparing...', 'מכין...');
  String get share => _e('Share', 'שיתוף');
  String achievementShareLine(String title) => _e(
        'Achievement unlocked in Sleepy: $title',
        'הישג נפתח ב־Sleepy: $title',
      );

  // --- Misc ---
  String get couldNotStartApp => _e('Could not start app:', 'לא ניתן להפעיל את האפליקציה:');

  static SleepyStrings of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<SleepyStringsScope>();
    assert(scope != null, 'SleepyStringsScope missing above this context');
    return scope!.strings;
  }
}

/// Provides [SleepyStrings] to the widget tree below [MaterialApp].
class SleepyStringsScope extends InheritedWidget {
  const SleepyStringsScope({
    super.key,
    required this.strings,
    required super.child,
  });

  final SleepyStrings strings;

  @override
  bool updateShouldNotify(covariant SleepyStringsScope oldWidget) =>
      oldWidget.strings.locale.languageCode != strings.locale.languageCode;
}
