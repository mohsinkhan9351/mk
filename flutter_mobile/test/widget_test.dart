// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pranag_flutter_ui/main.dart';
import 'package:pranag_flutter_ui/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('Shows login branding on first launch',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PranaGApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Welcome to PranagAi'), findsOneWidget);
  });

  testWidgets('Opens sign up page from login screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PranaGApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.ensureVisible(find.text('Create one'));
    await tester.tap(find.text('Create one'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Create account'), findsWidgets);
    expect(find.text('Sign up with Google'), findsOneWidget);
    expect(find.text('or create with email'), findsOneWidget);
  });

  testWidgets('Opens forgot password screen from login screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PranaGApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.ensureVisible(find.text('Forgot Password?'));
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset your password'), findsOneWidget);
    expect(
      find.text("Enter your email and we'll send you a password reset link."),
      findsWidgets,
    );
    expect(find.text('Send reset link'), findsWidgets);
  });

  testWidgets('Hindi auth labels stay consistent across login and sign up',
      (WidgetTester tester) async {
    final appState = AppState();

    await tester.pumpWidget(PranaGApp(appState: appState));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    appState.setSelectedLanguage('hindi');
    await tester.pumpAndSettle();

    expect(find.text('\u0938\u093e\u0907\u0928 \u0907\u0928'), findsWidgets);
    expect(find.text('\u090f\u0915 \u092c\u0928\u093e\u090f\u0902'),
        findsOneWidget);
    expect(find.text('Create one'), findsNothing);

    await tester.ensureVisible(
        find.text('\u090f\u0915 \u092c\u0928\u093e\u090f\u0902'));
    await tester.tap(find.text('\u090f\u0915 \u092c\u0928\u093e\u090f\u0902'));
    await tester.pumpAndSettle();

    expect(
      find.text(
          '\u0905\u092a\u0928\u093e \u0916\u093e\u0924\u093e \u092c\u0928\u093e\u090f\u0902'),
      findsOneWidget,
    );
    expect(
      find.text(
        '\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0915\u0940 \u092a\u0941\u0937\u094d\u091f\u093f \u0915\u0930\u0947\u0902',
      ),
      findsOneWidget,
    );
    expect(find.text('Create account'), findsNothing);
  });

  testWidgets(
      'Root rebuild triggers do not throw during theme or language changes',
      (WidgetTester tester) async {
    final appState = AppState();

    await tester.pumpWidget(PranaGApp(appState: appState));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    appState.setDarkMode(true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    appState.setSelectedLanguage('hindi');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
