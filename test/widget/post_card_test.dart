import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/PostProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/uiHelper.dart';
import 'package:snap_quest/Screens/SubTabs/CommentsSheet.dart';

import 'mocks.mocks.dart';

void main() {
  group('PostCard Widget Tests', () {
    late MockPostProvider mockPostProvider;
    late MockThemeProvider mockThemeProvider;

    setUp(() {
      mockPostProvider = MockPostProvider();
      mockThemeProvider = MockThemeProvider();
      when(mockThemeProvider.currentThemeType).thenReturn(ThemeModeType.system);
    });

    Widget createPostCard({required Map<String, dynamic> postData}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<PostProvider>.value(value: mockPostProvider),
          ChangeNotifierProvider<ThemeProvider>.value(value: mockThemeProvider),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PostCard(
                post: postData,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('Tapping like button triggers toggleLike', (WidgetTester tester) async {
      when(mockPostProvider.toggleLike(any, any, any)).thenAnswer((_) async {});

      final post = {
        'id': 'post1',
        'user_id': 'user1',
        'content': 'Hello World',
        'like_count': 10,
        'comment_count': 5,
        'has_liked': false,
        'is_following': false,
        'is_me': false,
        'created_at': DateTime.now().toIso8601String(),
        'profiles': {
          'username': 'bilal',
          'avatar_url': null,
        },
      };

      await tester.pumpWidget(createPostCard(postData: post));

      // Find the like button (CupertinoIcons.heart)
      final heartIcon = find.byIcon(CupertinoIcons.heart);
      expect(heartIcon, findsOneWidget);

      await tester.tap(heartIcon);
      await tester.pumpAndSettle();

      verify(mockPostProvider.toggleLike('post1', 'user1', false)).called(1);
    });

    testWidgets('Tapping comment button opens CommentsSheet', (WidgetTester tester) async {
      when(mockPostProvider.fetchComments(any)).thenAnswer((_) async => []);

      final post = {
        'id': 'post3',
        'user_id': 'user1',
        'content': 'A post with comments',
        'like_count': 0,
        'comment_count': 0,
        'has_liked': false,
        'created_at': DateTime.now().toIso8601String(),
        'profiles': {'username': 'bilal'},
      };

      await tester.pumpWidget(createPostCard(postData: post));

      final commentIcon = find.byIcon(CupertinoIcons.chat_bubble);
      expect(commentIcon, findsOneWidget);

      await tester.tap(commentIcon);
      await tester.pumpAndSettle();

      // Check if CommentsSheet is displayed
      expect(find.byType(CommentsSheet), findsOneWidget);
    });
  });
}
