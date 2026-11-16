import 'package:flutter_test/flutter_test.dart';
import 'package:snap_quest/Provider/PostProvider.dart';

void main() {
  group('PostProvider Sorting Algorithm Tests', () {
    test('sortPostsByAlgorithm orders posts correctly based on the 3-tier algorithm', () {
      final provider = PostProvider();

      final postMeOld = {
        'id': '1',
        'is_me': true,
        'is_following': false,
        'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      };

      final postMeNew = {
        'id': '2',
        'is_me': true,
        'is_following': false,
        'created_at': DateTime.now().toIso8601String(),
      };

      final postFollowingNew = {
        'id': '3',
        'is_me': false,
        'is_following': true,
        'created_at': DateTime.now().toIso8601String(),
      };

      final postOtherOld = {
        'id': '4',
        'is_me': false,
        'is_following': false,
        'created_at': DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
      };

      final postOtherNew = {
        'id': '5',
        'is_me': false,
        'is_following': false,
        'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      };

      // Unsorted list
      provider.posts = [postOtherOld, postMeOld, postFollowingNew, postOtherNew, postMeNew];

      // Execute sort
      provider.sortPostsByAlgorithm();

      // Expected Order: 
      // Tier 1 (is_me): postMeNew, postMeOld
      // Tier 2 (is_following): postFollowingNew
      // Tier 3 (others): postOtherNew, postOtherOld

      expect(provider.posts[0]['id'], '2'); // postMeNew
      expect(provider.posts[1]['id'], '1'); // postMeOld
      expect(provider.posts[2]['id'], '3'); // postFollowingNew
      expect(provider.posts[3]['id'], '5'); // postOtherNew
      expect(provider.posts[4]['id'], '4'); // postOtherOld
    });
  });
}
