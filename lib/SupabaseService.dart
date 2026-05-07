import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snap_quest/Screens/Credentials/SignInScreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'Screens/Credentials/SignUpScreen.dart';
import 'main.dart';

final supabase = Supabase.instance.client;

class SupabaseService {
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
      // 🛠️ FIX 1: Clear Focus to prevent the "FocusScopeNode" crash
      // This tells the CupertinoTabScaffold to stop looking at the current tab.
      FocusScope.of(context).unfocus();

      // 🛠️ FIX 2: Sign out from Supabase
      await Supabase.instance.client.auth.signOut();

      // 🛠️ FIX 3: Clear Shared Preferences (History)
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('recent_searches');

      // 🛠️ FIX 4: Small delay to let the UI finish its current frame
      // then trigger the full app restart.
      if (context.mounted) {
        Future.delayed(const Duration(milliseconds: 100), () {
          RestartWidget.restartApp(context);
        });
      }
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

}