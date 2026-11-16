import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/PostProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/Screens/SubTabs/CommentsSheet.dart';

import 'mocks.mocks.dart';

void main() {
  group('CommentsSheet Widget Tests', () {
    late MockPostProvider mockPostProvider;
    late MockThemeProvider mockThemeProvider;

    setUp(() {
      mockPostProvider = MockPostProvider();
      mockThemeProvider = MockThemeProvider();
      when(mockThemeProvider.currentThemeType).thenReturn(ThemeModeType.system);
    });

    Widget createCommentsSheet() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<PostProvider>.value(value: mockPostProvider),
          ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: CommentsSheet(
              postId: 'post1',
              postOwnerId: 'user1',
            ),
          ),
        ),
      );
    }

    testWidgets('Shows loading indicator then empty state when no comments exist', (WidgetTester tester) async {
      when(mockPostProvider.fetchComments('post1')).thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 100)); // Simulate network
        return [];
      });

      await tester.pumpWidget(createCommentsSheet());

      // Should show loading indicator initially
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      // Should show empty state text
      expect(find.text('No comments yet. Be the first!'), findsOneWidget);
    });

    testWidgets('Loads and displays comments successfully', (WidgetTester tester) async {
      when(mockPostProvider.fetchComments('post1')).thenAnswer((_) async => [
        {
          'id': 'comment1',
          'content': 'Great post!',
          'created_at': DateTime.now().toIso8601String(),
          'profiles': {
            'username': 'alice',
            'avatar_url': null,
          }
        },
        {
          'id': 'comment2',
          'content': 'I totally agree.',
          'created_at': DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
          'profiles': {
            'username': 'bob',
            'avatar_url': null,
          }
        }
      ]);

      await tester.pumpWidget(createCommentsSheet());
      await tester.pumpAndSettle();

      expect(find.text('Great post!'), findsOneWidget);
      expect(find.text('alice'), findsOneWidget);
      
      expect(find.text('I totally agree.'), findsOneWidget);
      expect(find.text('bob'), findsOneWidget);
    });

    testWidgets('Can submit a new comment', (WidgetTester tester) async {
      when(mockPostProvider.fetchComments('post1')).thenAnswer((_) async => []);
      
      when(mockPostProvider.postComment('post1', 'user1', 'My new comment')).thenAnswer((_) async => {
        'id': 'comment3',
        'content': 'My new comment',
        'created_at': DateTime.now().toIso8601String(),
        'profiles': {
          'username': 'current_user',
          'avatar_url': null,
        }
      });

      await tester.pumpWidget(createCommentsSheet());
      await tester.pumpAndSettle();

      // Type the comment
      final textField = find.byType(CupertinoTextField);
      expect(textField, findsOneWidget);
      await tester.enterText(textField, 'My new comment');
      await tester.pump();

      // Tap post button
      final postButton = find.text('Post');
      expect(postButton, findsOneWidget);
      await tester.tap(postButton);
      await tester.pumpAndSettle();

      verify(mockPostProvider.postComment('post1', 'user1', 'My new comment')).called(1);
      
      // The comment should now be in the list
      expect(find.text('My new comment'), findsOneWidget);
      expect(find.text('current_user'), findsOneWidget);
    });
  });
}
