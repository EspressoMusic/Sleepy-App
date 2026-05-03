// This is a basic Flutter widget test.
//
// To perform an interaction with your widgets, use the WidgetTester
// utility in the flutter_test package.

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sleepy/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    setupFirebaseCoreMocks();
  });

  testWidgets('Sleepy app boots after Firebase init', (WidgetTester tester) async {
    await Firebase.initializeApp();
    await tester.pumpWidget(
      SleepyApp(firebaseInit: Future.value(Firebase.app())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Default first launch shows setup (no bottom NavigationBar yet).
    expect(find.text('First setup'), findsOneWidget);
  });
}
