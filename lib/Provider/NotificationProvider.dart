import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationProvider extends ChangeNotifier {
  List<dynamic> notifications = [];
  int unreadCount = 0;
  bool isLoading = true;

  RealtimeChannel? _realtimeChannel;

  NotificationProvider() {
    fetchNotifications();
    _setupRealtime();
  }

  void _setupRealtime() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    //  THE FIX: Only listen for NEW notifications or DELETED ones.
    // Do NOT listen for updates, or markAllAsRead will cause an infinite loop!
    _realtimeChannel = Supabase.instance.client
        .channel('public:notifications')
        .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'notifications',
      filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'receiver_id', value: userId),
      callback: (payload) => fetchNotifications(),
    )
        .onPostgresChanges(
      event: PostgresChangeEvent.delete,
      schema: 'public',
      table: 'notifications',
      filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'receiver_id', value: userId),
      callback: (payload) => fetchNotifications(),
    )
        .subscribe();
  }

  Future<void> fetchNotifications() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final response = await Supabase.instance.client
          .from('notifications')
          .select('*, actor:profiles!notifications_actor_id_fkey(*)')
          .eq('receiver_id', userId)
          .order('created_at', ascending: false);

      notifications = List<Map<String, dynamic>>.from(response);
      unreadCount = notifications.where((n) => n['is_read'] == false).length;

      isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint("Error fetching notifications: $e");
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    if (unreadCount == 0) return;

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // Clear UI instantly
      for (var i = 0; i < notifications.length; i++) {
        notifications[i]['is_read'] = true;
      }
      unreadCount = 0;
      notifyListeners();

      // Update DB quietly
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true})
          .eq('receiver_id', userId)
          .eq('is_read', false);

    } catch (e) {
      debugPrint("Error marking as read: $e");
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      // Instantly remove from UI
      notifications.removeWhere((n) => n['id'] == notificationId);
      unreadCount = notifications.where((n) => n['is_read'] == false).length;
      notifyListeners();

      // Delete from DB
      await Supabase.instance.client
          .from('notifications')
          .delete()
          .eq('id', notificationId);

    } catch (e) {
      debugPrint("Error deleting notification: $e");
    }
  }

  Future<bool> checkIfFollowingBack(String actorId) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return false;

    try {
      final response = await Supabase.instance.client
          .from('follows')
          .select('id')
          .eq('follower_id', currentUserId)
          .eq('following_id', actorId)
          .maybeSingle();
      return response != null;
    } catch (e) {
      return false;
    }
  }

  Future<bool> toggleFollow(String actorId, bool isCurrentlyFollowing) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return isCurrentlyFollowing;

    try {
      if (isCurrentlyFollowing) {
        await Supabase.instance.client.from('follows').delete()
            .eq('follower_id', currentUserId)
            .eq('following_id', actorId);
        return false;
      } else {
        await Supabase.instance.client.from('follows').insert({
          'follower_id': currentUserId,
          'following_id': actorId,
        });
        return true;
      }
    } catch (e) {
      debugPrint("Error toggling follow: $e");
      return isCurrentlyFollowing;
    }
  }

  Future<Map<String, dynamic>?> fetchSinglePost(String postId) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return null;

    try {
      final Map<String, dynamic> post = await Supabase.instance.client
          .from('posts')
          .select('*, profiles(*)')
          .eq('id', postId)
          .single();

      final likeRes = await Supabase.instance.client
          .from('post_likes')
          .select('id')
          .eq('post_id', postId)
          .eq('user_id', currentUserId)
          .maybeSingle();

      final followRes = await Supabase.instance.client
          .from('follows')
          .select('id')
          .eq('follower_id', currentUserId)
          .eq('following_id', post['user_id'])
          .maybeSingle();

      post['is_me'] = currentUserId == post['user_id'];
      post['has_liked'] = likeRes != null;
      post['is_following'] = followRes != null;
      return post;
    } catch (e) {
      debugPrint("Error fetching single post: $e");
      return null;
    }
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }
  void reset() {
    notifications = [];
    unreadCount = 0;
    isLoading = true;
    _realtimeChannel?.unsubscribe(); // Stop listening for the old user
    notifyListeners();
  }
}