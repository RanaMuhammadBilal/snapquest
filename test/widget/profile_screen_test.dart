import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/ProfileProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/Screens/Tabs/ProfileScreen.dart';

import 'mocks.mocks.dart';

void main() {
  group('ProfileScreen Widget Tests', () {
    late MockProfileProvider mockProfileProvider;
    late MockThemeProvider mockThemeProvider;

    setUp(() {
      mockProfileProvider = MockProfileProvider();
      mockThemeProvider = MockThemeProvider();

      // Mock Theme
      when(mockThemeProvider.currentThemeType).thenReturn(ThemeModeType.system);
      when(mockThemeProvider.getCupertinoTheme(any)).thenReturn(const CupertinoThemeData());
    });

    testWidgets('Shows loading indicator when fetching profile', (WidgetTester tester) async {
      when(mockProfileProvider.isLoading).thenReturn(true);
      when(mockProfileProvider.userProfile).thenReturn(null);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ProfileProvider>.value(value: mockProfileProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: ProfileScreen(),
            ),
          ),
        ),
      );
      await tester.pump(Duration.zero);

      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    });

    testWidgets('Renders profile information correctly', (WidgetTester tester) async {
      when(mockProfileProvider.isLoading).thenReturn(false);
      when(mockProfileProvider.userProfile).thenReturn({
        'username': 'bilal',
        'name': 'Bilal',
        'bio': 'Software Engineer',
        'followers_count': 100,
        'following_count': 50,
        'current_streak': 0,
      });
      when(mockProfileProvider.userPosts).thenReturn([]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ProfileProvider>.value(value: mockProfileProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: ProfileScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle(); // Allow UI to settle
      
      expect(find.text('bilal'), findsWidgets);
      expect(find.text('Bilal'), findsWidgets);
      expect(find.text('Software Engineer'), findsWidgets);
    });
  });
}
