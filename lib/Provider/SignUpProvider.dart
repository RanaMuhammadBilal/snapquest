import 'dart:io';
import 'package:flutter/material.dart';
import '../SupabaseService.dart';

class SignUpProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService();

  bool isLoading = false;
  String? error;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String username,
    File? profilePic,
  }) async {
    try {
      isLoading = true;
      notifyListeners();

      // 1. Create user
      final user = await _service.signUpWithEmail(email: email, password: password, name: name);

      if (user == null) {
        error = "Failed to create account";
        isLoading = false;
        notifyListeners();
        return;
      }

      // 2. Upload profile pic
      String? avatarUrl;
      if (profilePic != null) {
        avatarUrl = await _service.uploadProfilePic(profilePic, user.id);
      }

      // 3. Insert user metadata
      await _service.insertUserProfile(
        userId: user.id,
        name: name,
        email: email,
        avatarUrl: avatarUrl, username: username,
      );

      error = null;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}