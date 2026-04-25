import 'package:flutter/cupertino.dart';

import '../SupabaseService.dart';

class ProfileProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService();

  Map<String, dynamic>? _userProfile;
  bool _isLoading = false;

  Map<String, dynamic>? get userProfile => _userProfile;
  bool get isLoading => _isLoading;

  Future<void> getProfileOnce() async {
    // If we already have data, don't fetch it again (This is the magic part)
    if (_userProfile != null) return;

    _isLoading = true;
    notifyListeners();

    try {
      _userProfile = await _service.fetchMyProfile();
    } catch (e) {
      print("Error fetching profile: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Use this for "Pull to Refresh" if the user wants to force an update
  // In ProfileProvider.dart
  Future<void> refreshProfile() async {
    // We DO NOT set _isLoading = true here to avoid the big middle spinner
    try {
      final newData = await _service.fetchMyProfile();

      // Check if data actually changed (optional but efficient)
      if (newData != null && newData.toString() != _userProfile.toString()) {
        _userProfile = newData;
        notifyListeners();
      }
    } catch (e) {
      print("Refresh error: $e");
    }
  }
  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}