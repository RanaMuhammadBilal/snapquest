import 'package:flutter/material.dart';
import '../SupabaseService.dart';

class SignInProvider extends ChangeNotifier {
  final SupabaseService _service;
  
  SignInProvider({SupabaseService? service}) : _service = service ?? SupabaseService();
  
  bool isLoading = false;
  String? error;

  Future<void> signIn(String email, String password) async {
    try {
      isLoading = true;
      notifyListeners();

      final user = await _service.signInWithEmail(email, password);
      if (user == null) {
        error = "Invalid credentials";
      } else {
        error = null;
      }
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}