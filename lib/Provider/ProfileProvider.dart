import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../SupabaseService.dart';
import '../UiHelper.dart';

class ProfileProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService();

  Map<String, dynamic>? _userProfile;
  bool _isLoading = false;
  List<dynamic> userPosts = [];

  Map<String, dynamic>? get userProfile => _userProfile;
  bool get isLoading => _isLoading;

  Future<void> fetchUserPosts() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final currentUserId = user.id;

      // 1.  THE FIX: Fetch posts AND join the profile data!
      final response = await Supabase.instance.client
          .from('posts')
          .select('*, profiles(*)') // <-- This gets the avatar and username
          .eq('user_id', currentUserId)
          .order('created_at', ascending: false);

      // 2. Fetch the likes for the current user to know which posts have red hearts
      final likesResponse = await Supabase.instance.client
          .from('post_likes')
          .select('post_id')
          .eq('user_id', currentUserId);

      final Set<String> likedPostIds = likesResponse
          .map((row) => row['post_id'].toString())
          .toSet();

      // 3. Map the data and inject the necessary booleans for the PostCard
      List<Map<String, dynamic>> processedPosts = List<Map<String, dynamic>>.from(response);

      for (var post in processedPosts) {
        // Since we are fetching OUR OWN posts in this specific provider function:
        post['is_me'] = true;
        post['is_following'] = false; // We don't follow ourselves
        post['has_liked'] = likedPostIds.contains(post['id']);
      }

      userPosts = processedPosts;

    } catch (e) {
      debugPrint("Error fetching posts: $e");
    }
  }

  Future<void> getProfileOnce() async {
    // If we already have data, don't fetch it again
    if (_userProfile != null) return;

    // Set loading immediately - no microtask needed here
    _isLoading = true;
    notifyListeners();

    try {
      // Fetch both profile and posts concurrently
      _userProfile = await _service.fetchMyProfile();
      await fetchUserPosts();
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    } finally {
      // Turn off loading
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    try {
      final newData = await _service.fetchMyProfile();
      if (newData != null && newData.toString() != _userProfile.toString()) {
        _userProfile = newData;
      }
      await fetchUserPosts();
      notifyListeners();
    } catch (e) {
      debugPrint("Refresh error: $e");
    }
  }

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<bool> updateProfile({required String name, required String username, required String bio}) async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return false;

      await Supabase.instance.client.from('profiles').update({
        'name': name,
        'username': username,
        'bio': bio,
      }).eq('id', userId);

      await refreshProfile();
      return true;
    } catch (e) {
      debugPrint("Error updating profile: $e");
      return false;
    }
  }

  Future<bool> updateProfilePicture(File imageFile, BuildContext context) async {
    try {
      final fileSizeInBytes = await imageFile.length();
      if (fileSizeInBytes > 3 * 1024 * 1024) {
        UiHelper().showCustomSnackBar(context, "Picture must be equal to or less than 3 MB");
        return false;
      }

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return false;
      final userId = user.id;

      final oldAvatarUrl = userProfile?['avatar_url'];

      if (oldAvatarUrl != null && oldAvatarUrl.contains('avatars')) {
        try {
          final uri = Uri.parse(oldAvatarUrl);
          final pathSegments = uri.pathSegments;
          final filePath = pathSegments.sublist(pathSegments.indexOf('avatars') + 1).join('/');
          await Supabase.instance.client.storage.from('avatars').remove([filePath]);
        } catch (e) {
          debugPrint("Could not delete old avatar: $e");
        }
      }

      final fileExt = imageFile.path.split('.').last;
      final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final filePath = 'profiles/$fileName';

      // 🛠️ Compress Profile Picture
      final tempDir = Directory.systemTemp;
      final targetPath = '${tempDir.path}/compressed_avatar_$fileName';
      var compressedFile = await FlutterImageCompress.compressAndGetFile(
        imageFile.absolute.path, 
        targetPath,
        quality: 60,
        minWidth: 512,
        minHeight: 512,
      );
      
      File fileToUpload = compressedFile != null ? File(compressedFile.path) : imageFile;

      await Supabase.instance.client.storage.from('avatars').upload(filePath, fileToUpload);
      final newAvatarUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(filePath);
      
      if (compressedFile != null && File(compressedFile.path).existsSync()) {
        File(compressedFile.path).deleteSync();
      }

      await Supabase.instance.client.from('profiles').update({
        'avatar_url': newAvatarUrl
      }).eq('id', userId);

      await refreshProfile();
      return true;

    } catch (e) {
      debugPrint("Profile Pic Upload Error: $e");
      UiHelper().showCustomSnackBar(context, "Error updating profile picture.");
      return false;
    }
  }
  //  Add this to ProfileProvider.dart
  void clearProfileData() {
    _userProfile = null;
    userPosts = [];
    _isLoading = false;
    notifyListeners();
  }

}