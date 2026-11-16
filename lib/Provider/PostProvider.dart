import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PostProvider extends ChangeNotifier {
  List<Map<String, dynamic>> posts = [];
  bool isLoading = true;
  bool isFetchingMore = false;
  bool hasMore = true;
  int _offset = 0;
  final int _limit = 10;

  PostProvider() {
    fetchFeed(refresh: true);
  }

  Future<void> fetchFeed({bool refresh = false}) async {
    String? currentUserId;
    try {
      currentUserId = Supabase.instance.client.auth.currentUser?.id;
    } catch (e) {
      // Supabase is not initialized (e.g. during unit testing)
      return;
    }
    if (currentUserId == null) return;

    if (refresh) {
      _offset = 0;
      hasMore = true;
      isLoading = true;
      notifyListeners();
    } else if (!hasMore || isFetchingMore) {
      return;
    } else {
      isFetchingMore = true;
      notifyListeners();
    }

    try {
      // 1. Fetch posts with pagination
      final postsResponse = await Supabase.instance.client
          .from('posts')
          .select('*, profiles(*)')
          .order('created_at', ascending: false)
          .range(_offset, _offset + _limit - 1);

      if (postsResponse.isEmpty) {
        if (refresh) {
          posts = [];
        }
        hasMore = false;
        return;
      }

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

      // 3. Fetch blocked users (both ways)
      final blocksResponse = await Supabase.instance.client
          .from('blocks')
          .select('blocker_id, blocked_id')
          .or('blocker_id.eq.$currentUserId,blocked_id.eq.$currentUserId');
          
      final Set<String> blockedUserIds = blocksResponse.map((row) {
        return row['blocker_id'] == currentUserId ? row['blocked_id'].toString() : row['blocker_id'].toString();
      }).toSet();

      // 4. Map data and inject the 'is_following' and 'is_me' status, filtering out blocks
      List<Map<String, dynamic>> rawPosts = [];
      for (var post in postsResponse) {
        final authorId = post['user_id'].toString();
        if (blockedUserIds.contains(authorId)) continue;
        rawPosts.add(Map<String, dynamic>.from(post));
      }

      for (var post in rawPosts) {
        final authorId = post['user_id'];
        post['is_following'] = followedUserIds.contains(authorId);
        post['is_me'] = authorId == currentUserId;
        post['has_liked'] = likedPostIds.contains(post['id']); //  NEW: Did I like this?
      }

      // 4. THE 3-TIER ALGORITHM
      _sortPostList(rawPosts);

      if (refresh) {
        posts = rawPosts;
      } else {
        posts.addAll(rawPosts);
      }
      
      _offset += postsResponse.length; // Ensure offset is incremented correctly

      if (postsResponse.length < _limit) {
        hasMore = false;
      }
      
    } catch (e) {
      debugPrint("Error fetching feed: $e");
    } finally {
      isLoading = false;
      isFetchingMore = false;
      notifyListeners();
    }
  }

  // Refresh method for pull-to-refresh
  Future<void> refreshFeed() async {
    await fetchFeed(refresh: true);
  }

  //  Return a String so we know exactly WHAT went wrong
  Future<String?> uploadSnap(File imageFile, String caption) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return "User not logged in.";

    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${user.id}.jpg';

      // 🛠️ Compress the image before uploading
      final tempDir = Directory.systemTemp;
      final targetPath = '${tempDir.path}/compressed_$fileName';
      
      var compressedFile = await FlutterImageCompress.compressAndGetFile(
        imageFile.absolute.path, 
        targetPath,
        quality: 70, // 70% quality usually reduces 5MB to ~300KB
        minWidth: 1080,
        minHeight: 1080,
      );

      // Fallback to original if compression fails
      File fileToUpload = compressedFile != null ? File(compressedFile.path) : imageFile;

      await Supabase.instance.client.storage.from('snaps').upload(fileName, fileToUpload);
      final String imageUrl = Supabase.instance.client.storage.from('snaps').getPublicUrl(fileName);

      // Clean up compressed temp file
      if (compressedFile != null && File(compressedFile.path).existsSync()) {
        File(compressedFile.path).deleteSync();
      }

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
      
      // Update the user's streak
      try {
        await Supabase.instance.client.rpc('update_streak', params: {'user_uuid': user.id});
      } catch (e) {
        debugPrint("Error updating streak: $e");
      }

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
  void sortPostsByAlgorithm() {
    _sortPostList(posts);
  }

  void _sortPostList(List<Map<String, dynamic>> listToSort) {
    listToSort.sort((a, b) {
      // Priority 1: is_me (My posts first)
      final aIsMe = a['is_me'] == true;
      final bIsMe = b['is_me'] == true;
      if (aIsMe && !bIsMe) return -1;
      if (!aIsMe && bIsMe) return 1;

      // Priority 2: is_following (Followed users next)
      final aIsFollowing = a['is_following'] == true;
      final bIsFollowing = b['is_following'] == true;
      if (aIsFollowing && !bIsFollowing) return -1;
      if (!aIsFollowing && bIsFollowing) return 1;

      // Priority 3: Time (Newest first) within the same tier
      DateTime dateA = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      DateTime dateB = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dateB.compareTo(dateA);
    });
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
      }

      // Update local posts list for BOTH like and unlike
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
    } catch (e) {
      debugPrint("Error toggling like: $e");
    }
  }
}