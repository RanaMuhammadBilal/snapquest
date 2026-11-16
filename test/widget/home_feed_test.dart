import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/PostProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/Screens/Tabs/HomeFeed.dart';
import 'package:snap_quest/uiHelper.dart';

import 'mocks.mocks.dart';

void main() {
  group('HomeFeed Widget Tests', () {
    late MockPostProvider mockPostProvider;
    late MockThemeProvider mockThemeProvider;

    setUp(() {
      mockPostProvider = MockPostProvider();
      mockThemeProvider = MockThemeProvider();

      // Mock Theme
      when(mockThemeProvider.currentThemeType).thenReturn(ThemeModeType.system);
      when(mockThemeProvider.getCupertinoTheme(any)).thenReturn(const CupertinoThemeData());
    });

    testWidgets('Shows skeletons when loading', (WidgetTester tester) async {
      // Arrange
      when(mockPostProvider.isLoading).thenReturn(true);
      when(mockPostProvider.posts).thenReturn([]);

      // Act
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<PostProvider>.value(value: mockPostProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: HomeFeedTab(scrollController: ScrollController()),
            ),
          ),
        ),
      );

      // Assert
      expect(find.byType(PostSkeleton), findsWidgets);
    });

    testWidgets('Shows empty state when no posts', (WidgetTester tester) async {
      // Arrange
      when(mockPostProvider.isLoading).thenReturn(false);
      when(mockPostProvider.posts).thenReturn([]);

      // Act
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<PostProvider>.value(value: mockPostProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: HomeFeedTab(scrollController: ScrollController()),
            ),
          ),
        ),
      );

      // Assert
      expect(find.text("No posts yet. Follow some people!"), findsOneWidget);
    });
  });
}
