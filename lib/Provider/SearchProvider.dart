import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SearchProvider extends ChangeNotifier {
  List<dynamic> _searchResults = [];
  List<dynamic> _recentSearches = [];
  bool _isLoading = false;

  List<dynamic> get searchResults => _searchResults;
  List<dynamic> get recentSearches => _recentSearches;
  bool get isLoading => _isLoading;

  SearchProvider() {
    loadRecentSearches();
  }

  //  Search Supabase for usernames
  Future<void> searchUsers(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final currentUserId = Supabase.instance.client.auth.currentUser?.id;
      if (currentUserId == null) {
        _searchResults = [];
        return;
      }

      final response = await Supabase.instance.client
          .from('profiles')
          .select('*')
          .ilike('username', '%$query%') // Case-insensitive search
          .neq('id', currentUserId) // Don't show yourself
          .limit(20);

      _searchResults = response;
    } catch (e) {
      debugPrint("Search error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchResults = [];
    notifyListeners();
  }

  // ==========================================
  //  SHARED PREFERENCES (RECENT HISTORY)
  // ==========================================

  Future<void> loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final String? history = prefs.getString('recent_searches');
    if (history != null) {
      _recentSearches = jsonDecode(history);
      notifyListeners();
    }
  }

  Future<void> addRecentSearch(Map<String, dynamic> user) async {
    // Remove if already exists so we can bump it to the top
    _recentSearches.removeWhere((item) => item['id'] == user['id']);
    _recentSearches.insert(0, user);

    // Keep only the last 15 searches to save memory
    if (_recentSearches.length > 15) {
      _recentSearches = _recentSearches.sublist(0, 15);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recent_searches', jsonEncode(_recentSearches));
    notifyListeners();
  }

  Future<void> removeRecentSearch(String userId) async {
    _recentSearches.removeWhere((item) => item['id'] == userId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recent_searches', jsonEncode(_recentSearches));
    notifyListeners();
  }

  Future<void> clearAllRecents() async {
    _recentSearches.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('recent_searches');
    notifyListeners();
  }
}