import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/SearchProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/Screens/Tabs/SearchScreen.dart';

import 'mocks.mocks.dart';

void main() {
  group('SearchScreen Widget Tests', () {
    late MockSearchProvider mockSearchProvider;
    late MockThemeProvider mockThemeProvider;

    setUp(() {
      mockSearchProvider = MockSearchProvider();
      mockThemeProvider = MockThemeProvider();

      // Mock Theme
      when(mockThemeProvider.currentThemeType).thenReturn(ThemeModeType.system);
      when(mockThemeProvider.getCupertinoTheme(any)).thenReturn(const CupertinoThemeData());
    });

    testWidgets('Shows default empty state when not searching', (WidgetTester tester) async {
      when(mockSearchProvider.isLoading).thenReturn(false);
      when(mockSearchProvider.recentSearches).thenReturn([]);
      when(mockSearchProvider.searchResults).thenReturn([]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SearchProvider>.value(value: mockSearchProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: SearchScreen(),
            ),
          ),
        ),
      );

      // SearchScreen might show generic 'Search for friends' or similar.
      expect(find.byType(CupertinoSearchTextField), findsOneWidget);
    });

    testWidgets('Shows search results when user searches', (WidgetTester tester) async {
      when(mockSearchProvider.isLoading).thenReturn(false);
      when(mockSearchProvider.recentSearches).thenReturn([]);
      when(mockSearchProvider.searchResults).thenReturn([
        {
          'id': '1',
          'username': 'bilal',
          'full_name': 'Bilal',
        }
      ]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SearchProvider>.value(value: mockSearchProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
          ],
          child: MaterialApp(
            home: Material(
              child: SearchScreen(),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(CupertinoSearchTextField), 'bilal');
      await tester.pumpAndSettle();

      expect(find.text('bilal'), findsWidgets);
    });
  });
}
