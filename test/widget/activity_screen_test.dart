import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/NotificationProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/Screens/Tabs/ActivityScreen.dart';

import 'mocks.mocks.dart';

void main() {
  group('ActivityScreen Widget Tests', () {
    late MockNotificationProvider mockNotificationProvider;
    late MockThemeProvider mockThemeProvider;

    setUp(() {
      mockNotificationProvider = MockNotificationProvider();
      mockThemeProvider = MockThemeProvider();

      // Mock Theme
      when(mockThemeProvider.currentThemeType).thenReturn(ThemeModeType.system);
      when(mockThemeProvider.getCupertinoTheme(any)).thenReturn(const CupertinoThemeData());
    });

    testWidgets('Shows activity notifications correctly', (WidgetTester tester) async {
      // Arrange
      when(mockNotificationProvider.isLoading).thenReturn(false);
      when(mockNotificationProvider.notifications).thenReturn([
        {
          'id': '1',
          'type': 'streak_warning_6h',
          'created_at': DateTime.now().toIso8601String(),
          'is_read': false,
          'actor': null, // Streak warnings have no actor
        },
        {
          'id': '2',
          'type': 'like',
          'created_at': DateTime.now().toIso8601String(),
          'is_read': true,
          'actor': {
            'username': 'bilal',
          },
        }
      ]);
      when(mockNotificationProvider.unreadCount).thenReturn(1);

      // Act
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<NotificationProvider>.value(value: mockNotificationProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: ActivityScreen(),
            ),
          ),
        ),
      );

      // Assert
      expect(find.byType(NotificationTile), findsNWidgets(2));
    });

    testWidgets('Shows empty state when no notifications', (WidgetTester tester) async {
      // Arrange
      when(mockNotificationProvider.isLoading).thenReturn(false);
      when(mockNotificationProvider.notifications).thenReturn([]);
      when(mockNotificationProvider.unreadCount).thenReturn(0);

      // Act
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<NotificationProvider>.value(value: mockNotificationProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: ActivityScreen(),
            ),
          ),
        ),
      );

      // Assert
      expect(find.text("No new notifications."), findsOneWidget);
    });
  });
}
