import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:permission_handler/permission_handler.dart';

import 'main.dart';

final supabase = Supabase.instance.client;

class SupabaseService {
  static bool _isDialogShowing = false;

  Future<void> setupFCM(BuildContext context, {bool isAppResume = false}) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final status = await Permission.notification.status;

    if (status.isGranted) {
      // Permission already granted, save/refresh FCM token
      await _saveFCMToken(user.id);
      return;
    }

    if (status.isPermanentlyDenied) {
      // User denied permission 2+ times on Android (or disabled it in device settings).
      // On Android, the OS native dialog will NEVER be shown again.
      // Show the custom dialog when user opens the app fresh (not repeatedly on app resume).
      if (!isAppResume) {
        if (!context.mounted) return;
        _showEnableNotificationDialog(context);
      }
      return;
    }

    // If it's just an app resume, don't trigger the native permission prompt unexpectedly
    if (isAppResume) return;

    // 1st or 2nd time: trigger native OS permission dialog (iOS & Android 13+)
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _saveFCMToken(user.id);
    }
  }

  Future<void> _saveFCMToken(String userId) async {
    try {
      FirebaseMessaging messaging = FirebaseMessaging.instance;
      String? token = await messaging.getToken();
      if (token != null) {
        await supabase.from('profiles').update({'fcm_token': token}).eq('id', userId);
      }

      // Listen to token refreshes
      messaging.onTokenRefresh.listen((newToken) async {
        try {
          await supabase.from('profiles').update({'fcm_token': newToken}).eq('id', userId);
        } catch (e) {
          debugPrint('Error saving refreshed FCM token: $e');
        }
      });
    } catch (e) {
      debugPrint('Error saving FCM token: $e');
    }
  }

  void _showEnableNotificationDialog(BuildContext context) {
    if (_isDialogShowing) return;
    _isDialogShowing = true;

    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Enable Notifications'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'To know when your friends like your posts, comment on your snaps, or follow you, please enable notifications in your phone settings.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Later', style: TextStyle(color: CupertinoColors.systemGrey)),
            onPressed: () {
              Navigator.of(dialogContext, rootNavigator: true).pop();
            },
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Go to Settings'),
            onPressed: () async {
              Navigator.of(dialogContext, rootNavigator: true).pop();
              await openAppSettings();
            },
          ),
        ],
      ),
    ).then((_) {
      _isDialogShowing = false;
    });
  }

  // Sign Up with Email
  Future<User?> signUpWithEmail({required String name ,required String email, required String password}) async {
    try {
      final response = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'display_name': name,
          // You can also store the avatar_url here if you want it in Auth metadata
        },
      );
      return response.user;
    } on AuthException catch (e) {
      // This allows the Provider to catch the specific Supabase error message
      throw e.message;
    } catch (e) {
      throw "An unexpected error occurred";
    }
  }

  // Upload profile picture and return public URL
  Future<String?> uploadProfilePic(File file, String userId) async {
    try {
      // 1. Get the actual extension from the file (e.g., .jpg, .png)
      // This looks at 'image.jpg' and grabs '.jpg'
      final String extension = file.path.split('.').last.toLowerCase();

      // 2. Use that extension for the path
      final String filePath = 'profiles/$userId.$extension';

      // 3. Upload with upsert
      await supabase.storage.from('avatars').upload(
        filePath,
        file,
        fileOptions: const FileOptions(upsert: true),
      );

      final String publicUrl = supabase.storage.from('avatars').getPublicUrl(filePath);
      return publicUrl;
    } catch (e) {
      print("Upload Error: $e");
      return null;
    }
  }

  // Insert user metadata into 'profiles' table
  Future<void> insertUserProfile({
    required String userId,
    required String name,
    required String email,
    required String username, // New required parameter
    String? avatarUrl,
  }) async {
    await supabase.from('profiles').insert({
      'id': userId,
      'name': name,
      'email': email,
      'username': username.toLowerCase(), // Always store in lowercase
      'avatar_url': avatarUrl,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Sign In with Email
  Future<User?> signInWithEmail(String email, String password) async {
    final res = await supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return res.user;
  }

  // Forgot Password
  Future<void> sendPasswordResetEmail(String email) async {
    await supabase.auth.resetPasswordForEmail(email);
  }

  // Sign In with Google
  /*Future<void> signInWithGoogle() async {
    await supabase.auth.signInWithOAuth(
      Provider.google,
    );
  }*/

  // Sign Out

  Future<void> signOut(BuildContext context) async {
    try {

      // This tells the CupertinoTabScaffold to stop looking at the current tab.
      FocusScope.of(context).unfocus();

      //  Sign out from Supabase
      await Supabase.instance.client.auth.signOut();

      //  Clear Shared Preferences (History)
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('recent_searches');

      // Small delay to let the UI finish its current frame
      // then trigger the full app restart.
      Future.delayed(const Duration(milliseconds: 100), () {
        if (context.mounted) {
          RestartWidget.restartApp(context);
        }
      });
    } catch (e) {
      debugPrint("Sign out error: $e");
    }
  }


  // Get Current User
  User? getCurrentUser() {
    return supabase.auth.currentUser;
  }
  Future<Map<String, dynamic>?> fetchMyProfile() async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;

    final response = await supabase
        .from('profiles')
        .select()
        .eq('id', user.id)
        .single();

    return response;
  }
  Future<bool> isUsernameAvailable(String username) async {
    try {
      final response = await supabase
          .from('profiles')
          .select('username')
          .eq('username', username.toLowerCase())
          .maybeSingle();

      // If response is null, the username is available!
      return response == null;
    } catch (e) {
      return false; // Assume unavailable on error
    }
  }

  // Block a user
  Future<void> blockUser(String blockedId) async {
    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null) return;
    try {
      await supabase.from('blocks').insert({
        'blocker_id': currentUserId,
        'blocked_id': blockedId,
      });
      // Optionally remove follows in both directions
      await supabase.from('follows').delete().eq('follower_id', currentUserId).eq('following_id', blockedId);
      await supabase.from('follows').delete().eq('follower_id', blockedId).eq('following_id', currentUserId);
    } catch (e) {
      debugPrint("Error blocking user: $e");
    }
  }

  // Report a user or post
  Future<void> reportContent({required String reportedUserId, String? postId, required String reason}) async {
    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null) return;
    try {
      await supabase.from('reports').insert({
        'reporter_id': currentUserId,
        'reported_user_id': reportedUserId,
        'post_id': postId,
        'reason': reason,
      });
    } catch (e) {
      debugPrint("Error reporting content: $e");
    }
  }

  // Delete User Account
  Future<bool> deleteAccount(BuildContext context) async {
    try {
      // Call the secure RPC function
      await supabase.rpc('delete_user_account');
      
      // Clear local state and log out
      await signOut(context);
      return true;
    } catch (e) {
      debugPrint("Error deleting account: $e");
      return false;
    }
  }

}