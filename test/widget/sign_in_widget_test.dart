import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/SignInProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/Screens/Credentials/SignInScreen.dart';

void main() {
  group('SignInScreen Widget Tests', () {
    testWidgets('Renders essential UI elements correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SignInProvider()),
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ],
          child: CupertinoApp(
            home: SignInScreen(),
          ),
        ),
      );

      // Verify the title exists
      expect(find.text('Welcome Back'), findsOneWidget);

      // Verify text fields exist
      expect(find.byType(CupertinoTextField), findsNWidgets(2)); // Email and Password

      // Verify buttons exist
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create new account'), findsOneWidget);
    });

    testWidgets('Shows error when submitting empty fields', (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SignInProvider()),
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ],
          child: CupertinoApp(
            home: SignInScreen(),
          ),
        ),
      );

      // Tap the Sign In button without entering text
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Expect to find our validation error text from SignInProvider
      expect(find.text('Please fill both the fields'), findsOneWidget);
    });
  });
}
