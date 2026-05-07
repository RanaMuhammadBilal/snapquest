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

    // 🛠️ THE FIX: Only listen for NEW notifications or DELETED ones.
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