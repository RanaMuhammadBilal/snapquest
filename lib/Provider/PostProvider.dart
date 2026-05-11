import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PostProvider extends ChangeNotifier {
  List<Map<String, dynamic>> posts = [];
  bool isLoading = true;

  PostProvider() {
    fetchFeed();
  }

  Future<void> fetchFeed() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    try {
      // 1. Fetch all posts and join their profile data
      final postsResponse = await Supabase.instance.client
          .from('posts')
          .select('*, profiles(*)');

      // 2. Fetch the list of user IDs you currently follow
      final followingResponse = await Supabase.instance.client
          .from('follows')
          .select('following_id')
          .eq('follower_id', currentUserId);

      final likesResponse = await Supabase.instance.client
          .from('post_likes')
          .select('post_id')
          .eq('user_id', currentUserId);

      final Set<String> likedPostIds = likesResponse
          .map((row) => row['post_id'].toString())
          .toSet();

      // Convert to a fast-lookup Set
      final Set<String> followedUserIds = followingResponse
          .map((row) => row['following_id'].toString())
          .toSet();

      // 3. Map data and inject the 'is_following' and 'is_me' status
      List<Map<String, dynamic>> rawPosts = List<Map<String, dynamic>>.from(postsResponse);

      for (var post in rawPosts) {
        final authorId = post['user_id'];
        post['is_following'] = followedUserIds.contains(authorId);
        post['is_me'] = authorId == currentUserId;
        post['has_liked'] = likedPostIds.contains(post['id']); //  NEW: Did I like this?
      }

      //  4. THE CORRECTED ALGORITHM: 3-Tier Priority + Date Sorting
      // 4. THE TIME-FIRST ALGORITHM: Date Sorting + 3-Tier Tie-Breaker
      rawPosts.sort((a, b) {
        DateTime dateA = DateTime.parse(a['created_at']);
        DateTime dateB = DateTime.parse(b['created_at']);

        // Priority 1: Strictly by Newest Date (Descending)
        int dateComparison = dateB.compareTo(dateA);

        if (dateComparison != 0) {
          return dateComparison; // If dates are different, the newer post goes to the top
        }

        // Priority 2: If timestamps are EXACTLY the same, YOUR post goes on top
        if (a['is_me'] && !b['is_me']) return -1;
        if (!a['is_me'] && b['is_me']) return 1;

        // Priority 3: If timestamps are the same and neither is yours, a FOLLOWED user goes on top
        if (a['is_following'] && !b['is_following']) return -1;
        if (!a['is_following'] && b['is_following']) return 1;

        // If everything is exactly identical, keep their original order
        return 0;
      });

      posts = rawPosts;
    } catch (e) {
      debugPrint("Error fetching feed: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Refresh method for pull-to-refresh
  Future<void> refreshFeed() async {
    isLoading = true;
    notifyListeners();
    await fetchFeed();
  }
  //  Return a String so we know exactly WHAT went wrong
  Future<String?> uploadSnap(File imageFile, String caption) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return "User not logged in.";

    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${user.id}.jpg';

      await Supabase.instance.client.storage.from('snaps').upload(fileName, imageFile);
      final String imageUrl = Supabase.instance.client.storage.from('snaps').getPublicUrl(fileName);

      final newSnap = await Supabase.instance.client.from('posts').insert({
        'user_id': user.id,
        'image_url': imageUrl,
        'caption': caption,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'like_count': 0,
        'comment_count': 0,
      }).select('*, profiles(*)').single();

      newSnap['is_me'] = true;
      newSnap['is_following'] = false;
      newSnap['has_liked'] = false;

      posts.insert(0, newSnap);
      notifyListeners();

      return null; // Null means Success!

    } catch (e) {
      debugPrint("Error uploading snap: $e");

      //  Check if Supabase threw our custom daily limit error
      if (e.toString().contains('DAILY_LIMIT_REACHED')) {
        return "You've already posted your Snap for today! Come back tomorrow to keep your streak going. 🔥";
      }
      return "Something went wrong. Please try again.";
    }
  }
  //  NEW: Fetch comments for a specific post
  Future<List<dynamic>> fetchComments(String postId) async {
    try {
      final response = await Supabase.instance.client
          .from('comments')
          .select('*, profiles(*)')
          .eq('post_id', postId)
          .order('created_at', ascending: true); // Oldest first
      return response;
    } catch (e) {
      debugPrint("Error fetching comments: $e");
      return [];
    }
  }

  //  NEW: Post a comment, notify the owner, and update local count
  Future<dynamic> postComment(String postId, String postOwnerId, String content) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return null;

    try {
      // 1. Insert the comment
      final newComment = await Supabase.instance.client.from('comments').insert({
        'post_id': postId,
        'user_id': currentUserId,
        'content': content,
      }).select('*, profiles(*)').single();

      // 2. Send Notification to Post Owner (If it's not our own post)
      if (currentUserId != postOwnerId) {
        await Supabase.instance.client.from('notifications').insert({
          'receiver_id': postOwnerId,
          'actor_id': currentUserId,
          'type': 'comment',
          'post_id': postId,
          'is_read': false,
        });
      }

      // 3.  UPDATE LOCAL POST COUNT so the UI updates instantly!
      final postIndex = posts.indexWhere((p) => p['id'] == postId);
      if (postIndex != -1) {
        final currentCount = int.tryParse(posts[postIndex]['comment_count']?.toString() ?? '0') ?? 0;
        posts[postIndex]['comment_count'] = currentCount + 1;
        notifyListeners(); // Tells the HomeFeed to rebuild this specific post
      }

      return newComment;
    } catch (e) {
      debugPrint("Error posting comment: $e");
      return null;
    }
  }
  Future<void> toggleLike(String postId, String postOwnerId, bool currentlyLiked) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    try {
      if (currentlyLiked) {
        // Unlike: Delete the row from post_likes
        await Supabase.instance.client.from('post_likes').delete()
            .eq('post_id', postId)
            .eq('user_id', currentUserId);
      } else {
        // Like: Insert a row into post_likes
        await Supabase.instance.client.from('post_likes').insert({
          'post_id': postId,
          'user_id': currentUserId,
        });

        // Optional: Send a notification to the post owner
        if (currentUserId != postOwnerId) {
          await Supabase.instance.client.from('notifications').insert({
            'receiver_id': postOwnerId,
            'actor_id': currentUserId,
            'type': 'like',
            'post_id': postId,
            'is_read': false,
          });
        }
        final postIndex = posts.indexWhere((p) => p['id'] == postId);
        if (postIndex != -1) {
          final currentCount = int.tryParse(posts[postIndex]['like_count']?.toString() ?? '0') ?? 0;

          // We create a "new" map instance so Flutter instantly recognizes the change
          posts[postIndex] = {
            ...posts[postIndex],
            'has_liked': !currentlyLiked,
            'like_count': currentlyLiked ? (currentCount > 0 ? currentCount - 1 : 0) : currentCount + 1,
          };

          notifyListeners(); // Tells the Home Feed to refresh this specific post!
        }
      }
    } catch (e) {
      debugPrint("Error toggling like: $e");
    }
  }
}