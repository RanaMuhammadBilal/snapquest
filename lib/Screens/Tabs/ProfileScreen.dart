import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Provider/NotificationProvider.dart';
import '../../Provider/ProfileProvider.dart';
import '../../Provider/SearchProvider.dart';
import '../../SupabaseService.dart';
import '../../HomeScreen.dart';
import '../../UiHelper.dart';
import '../SubTabs/EditProfileScreen.dart';
import 'SnapScreen.dart';

class ProfileScreen extends StatefulWidget {
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = SupabaseService();
  final UiHelper _uiHelper = UiHelper();

  @override
  void initState() {
    super.initState();

    // 🛠️ ULTIMATE FIX: Delay prevents background crashes during rendering
    Future.delayed(Duration.zero, () {
      if (mounted) {
        final provider = Provider.of<ProfileProvider>(context, listen: false);
        provider.getProfileOnce();
      }
    });
  }

  void _showSignOutDialog(BuildContext context) {
    showCupertinoDialog(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: const Text("Sign Out"),
        content: const Text("Are you sure you want to sign out from this account?"),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: const Text("No"),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              // Wipe old data before signing out!

              await _service.signOut(context);
            },
            child: const Text("Yes"),
          ),
        ],
      ),
    );
  }

  // --- 1. THE CAMERA / GALLERY ACTION SHEET ---
  Future<File?> _cropImage(File imageFile) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Move and Scale',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          hideBottomControls: true,
          cropStyle: CropStyle.circle,
          aspectRatioPresets: [CropAspectRatioPreset.square],
        ),
        IOSUiSettings(
          title: 'Move and Scale',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          cropStyle: CropStyle.circle,
          aspectRatioPresets: [CropAspectRatioPreset.square],
        ),
      ],
    );

    if (croppedFile != null) {
      return File(croppedFile.path);
    }
    return null;
  }

  // 🛠️ Central processing function
  Future<void> _processProfilePicture(File rawFile) async {
    final File? croppedFile = await _cropImage(rawFile);

    if (croppedFile != null && mounted) {
      showCupertinoDialog(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (context) => const Center(child: CupertinoActivityIndicator(radius: 20)),
      );

      final success = await Provider.of<ProfileProvider>(context, listen: false)
          .updateProfilePicture(croppedFile, context);

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (success && mounted) {
        _uiHelper.showCustomSnackBar(context, "Profile picture updated! 🎉");
      }
    }
  }

  void _showEditActionSheet() {
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) => CupertinoActionSheet(
        title: const Text(
          'Change Profile Photo',
          style: TextStyle(fontSize: 13, color: CupertinoColors.systemGrey),
        ),
        actions: <CupertinoActionSheetAction>[
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(context);
              final File? capturedFile = await Navigator.push(
                context,
                CupertinoPageRoute(builder: (context) => const AvatarCameraScreen()),
              );

              if (capturedFile != null) {
                await _processProfilePicture(capturedFile);
              }
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.camera, color: Colors.black, size: 22),
                SizedBox(width: 8),
                Text('Take Picture', style: TextStyle(color: Colors.black, fontSize: 18)),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(context);

              final ImagePicker picker = ImagePicker();
              final XFile? image = await picker.pickImage(source: ImageSource.gallery);

              if (image != null) {
                await _processProfilePicture(File(image.path));
              }
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo, color: Colors.black, size: 22),
                SizedBox(width: 8),
                Text('Choose from Gallery', style: TextStyle(color: Colors.black, fontSize: 18)),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  void _showProfilePicOverlay(String? imageUrl) {
    showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.85),
      barrierDismissible: true,
      barrierLabel: "ProfilePic",
      pageBuilder: (context, animation, secondaryAnimation) {
        bool isSquare = false;
        return StatefulBuilder(
          builder: (context, setState) {
            final double imageSize = MediaQuery.of(context).size.width * 0.8;

            return Material(
              type: MaterialType.transparency,
              child: Center(
                child: SizedBox(
                  width: imageSize,
                  height: imageSize,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          decoration: BoxDecoration(
                            shape: BoxShape.rectangle,
                            borderRadius: isSquare
                                ? BorderRadius.circular(24)
                                : BorderRadius.circular(imageSize / 2),
                            color: CupertinoColors.systemGrey5,
                            image: imageUrl != null
                                ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                                : null,
                          ),
                          child: imageUrl == null
                              ? const Icon(CupertinoIcons.person, size: 80, color: Colors.grey)
                              : null,
                        ),
                      ),
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        alignment: isSquare ? const Alignment(-1.05, 1.15) : const Alignment(-0.75, 0.95),
                        child: GestureDetector(
                          onTap: () => setState(() => isSquare = !isSquare),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white24, width: 1),
                            ),
                            child: Icon(isSquare ? CupertinoIcons.circle : CupertinoIcons.square, color: Colors.white, size: 24),
                          ),
                        ),
                      ),
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        alignment: isSquare ? const Alignment(1.05, 1.15) : const Alignment(0.75, 0.95),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            _showEditActionSheet();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: CupertinoColors.activeBlue,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(CupertinoIcons.pencil, color: Colors.white, size: 24),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // 🛠️ NEW: Added onTap parameter to make stats clickable
  Widget _buildStatColumn(String label, String value, {Color? valueColor, IconData? icon, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap, // Instantly makes the column clickable
      behavior: HitTestBehavior.opaque, // Ensures the entire column area is tap-able
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, color: valueColor ?? Colors.black, size: 20),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: valueColor ?? Colors.black,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ProfileProvider>(context);
    final profileNew = provider.userProfile;

    final streakCount = profileNew?['streak_count']?.toString() ?? "0";
    final followersCount = profileNew?['followers_count']?.toString() ?? "0";
    final followingCount = profileNew?['following_count']?.toString() ?? "0";
    final username = profileNew?['username']?.toString() ?? "";
    final int postsCountInt = int.tryParse(profileNew?['posts_count']?.toString() ?? '0') ?? 0;

    final String? fetchedBio = profileNew?['bio'];
    final bool hasBio = fetchedBio != null && fetchedBio.trim().isNotEmpty;
    final String displayBio = hasBio
        ? (fetchedBio.length > 150 ? '${fetchedBio.substring(0, 150)}...' : fetchedBio)
        : '';

    return CupertinoPageScaffold(
      child: SafeArea(
        child: RefreshIndicator(
          color: Colors.white,
          backgroundColor: Colors.black,
          strokeWidth: 2.0,
          onRefresh: () async {
            await provider.refreshProfile();
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                floating: true,
                delegate: CustomHeaderDelegate(title: username),
              ),

              if (provider.isLoading && profileNew == null)
                const SliverFillRemaining(child: Center(child: CupertinoActivityIndicator()))
              else if (profileNew == null)
                const SliverFillRemaining(child: Center(child: Text("No profile found")))
              else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12, top: 1),
                        child: Container(
                          decoration: BoxDecoration(
                            color: CupertinoColors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: CupertinoColors.black.withOpacity(0.08),
                                blurRadius: 8,
                                spreadRadius: 2,
                                offset: Offset.zero,
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    GestureDetector(
                                      onLongPress: () => _showProfilePicOverlay(profileNew['avatar_url']),
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(3),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.grey.shade300, width: 2),
                                            ),
                                            child: CircleAvatar(
                                              radius: 42,
                                              backgroundColor: Colors.grey.shade300,
                                              backgroundImage: profileNew['avatar_url'] != null
                                                  ? NetworkImage(profileNew['avatar_url'])
                                                  : null,
                                              child: profileNew['avatar_url'] == null
                                                  ? const Icon(Icons.person, size: 45, color: Colors.grey)
                                                  : null,
                                            ),
                                          ),
                                          Positioned(
                                            right: -6,
                                            bottom: -2,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: Colors.deepOrange,
                                                borderRadius: BorderRadius.circular(20),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.deepOrange.withOpacity(0.4),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2),
                                                  )
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.local_fire_department, color: Colors.white, size: 16),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    streakCount,
                                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          _buildStatColumn('Streak', '$streakCount', valueColor: Colors.deepOrange, icon: Icons.local_fire_department),

                                          // 🛠️ NEW: Added navigation logic to the columns
                                          _buildStatColumn('Followers', followersCount, onTap: () {
                                            if (profileNew['id'] != null) {
                                              Navigator.push(context, CupertinoPageRoute(
                                                  builder: (context) => FollowListScreen(userId: profileNew['id'], isFollowers: true)
                                              ));
                                            }
                                          }),
                                          _buildStatColumn('Following', followingCount, onTap: () {
                                            if (profileNew['id'] != null) {
                                              Navigator.push(context, CupertinoPageRoute(
                                                  builder: (context) => FollowListScreen(userId: profileNew['id'], isFollowers: false)
                                              ));
                                            }
                                          }),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  profileNew['name'] ?? 'Username',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                if (hasBio)
                                  Text(
                                    displayBio,
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                                  )
                                else
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(context, CupertinoPageRoute(
                                        builder: (context) => EditProfileScreen(currentProfile: profileNew),
                                      ));
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                          color: Colors.blue.withAlpha(43),
                                          border: BoxBorder.all(color: Colors.blue.withAlpha(93)),
                                          borderRadius: BorderRadius.circular(12)
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
                                      child: const Text("+ Add bio", style: TextStyle(fontSize: 14, color: CupertinoColors.activeBlue, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CupertinoButton.filled(
                                        onPressed: () {
                                          Navigator.push(context, CupertinoPageRoute(
                                            builder: (context) => EditProfileScreen(currentProfile: profileNew),
                                          ));
                                        },
                                        child: const Text('Edit Profile', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: CupertinoButton.tinted(
                                        onPressed: () => _showSignOutDialog(context),
                                        child: const Text('Sign Out', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        )
                    ),
                  ),

                  SliverPersistentHeader(
                    pinned: true,
                    delegate: GridTabDelegate(postCount: postsCountInt, savedCount: 0),
                  ),

                  if (provider.userPosts.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(CupertinoIcons.camera, size: 50, color: CupertinoColors.systemGrey3),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Text("Create your first post", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        Text("    and start your streak", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                                        SizedBox(width: 6),
                                        Icon(Icons.local_fire_department, size: 26),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            CupertinoButton.filled(
                              borderRadius: BorderRadius.circular(30),
                              child: const Text("Create Post", style: TextStyle(fontWeight: FontWeight.bold)),
                              onPressed: () {
                                Navigator.push(context, CupertinoPageRoute(builder: (context) => const SnapScreen()));
                              },
                            )
                          ],
                        ),
                      ),
                    )
                  else
                    SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                      ),
                      delegate: SliverChildBuilderDelegate(
                            (context, index) {
                          final post = provider.userPosts[index];
                          final imageUrl = post['image_url'];

                          return GestureDetector(
                            onTap: () {
                              print("Tapped post ID: ${post['id']}");
                            },
                            child: Container(
                              color: CupertinoColors.systemGrey5,
                              child: imageUrl != null
                                  ? Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const Center(child: CupertinoActivityIndicator());
                                },
                                errorBuilder: (context, error, stackTrace) => const Center(
                                  child: Icon(CupertinoIcons.exclamationmark_triangle, color: Colors.grey),
                                ),
                              )
                                  : const Center(child: Icon(CupertinoIcons.photo, color: CupertinoColors.systemGrey4, size: 30)),
                            ),
                          );
                        },
                        childCount: provider.userPosts.length,
                      ),
                    ),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class GridTabDelegate extends SliverPersistentHeaderDelegate {
  final int postCount;
  final int savedCount;

  GridTabDelegate({this.postCount = 0, this.savedCount = 0});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: CupertinoColors.systemBackground,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Divider(height: 1, thickness: 0.5, color: CupertinoColors.systemGrey4),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(CupertinoIcons.circle_grid_3x3, color: Colors.black, size: 24),
                      if (postCount > 0) ...[
                        const SizedBox(width: 6),
                        Text('$postCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ]
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override double get maxExtent => 48;
  @override double get minExtent => 48;
  @override bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
}

// ============================================================================
// 🛠️ NEW: FOLLOWERS / FOLLOWING LIST SCREEN (WITH ACTIONS)
// ============================================================================
class FollowListScreen extends StatefulWidget {
  final String userId;
  final bool isFollowers;

  const FollowListScreen({Key? key, required this.userId, required this.isFollowers}) : super(key: key);

  @override
  State<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends State<FollowListScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _users = [];
  bool _isOwnProfile = false;

  // Track loading state for individual buttons
  final Set<String> _loadingIds = {};

  @override
  void initState() {
    super.initState();
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    _isOwnProfile = currentUserId == widget.userId;

    _fetchUsers();
  }

  // 🛠️ Fetches the list of profiles based on relations
  Future<void> _fetchUsers() async {
    try {
      final client = Supabase.instance.client;
      List<String> targetIds = [];

      // 1. Get the list of IDs from the 'follows' table
      if (widget.isFollowers) {
        final res = await client.from('follows').select('follower_id').eq('following_id', widget.userId);
        targetIds = res.map((e) => e['follower_id'].toString()).toList();
      } else {
        final res = await client.from('follows').select('following_id').eq('follower_id', widget.userId);
        targetIds = res.map((e) => e['following_id'].toString()).toList();
      }

      if (targetIds.isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // 2. Fetch the actual profile data
      final profilesRes = await client.from('profiles').select('*').inFilter('id', targetIds);

      if (mounted) {
        setState(() {
          // Convert to mutable maps so we can add local state
          _users = profilesRes.map((e) => Map<String, dynamic>.from(e)).toList();

          // If we are looking at OUR "Following" list, we know we follow everyone here initially
          if (!widget.isFollowers && _isOwnProfile) {
            for (var u in _users) {
              u['is_following_local'] = true;
            }
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching follow list: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🛠️ Toggle Follow/Unfollow directly from the list
  Future<void> _toggleFollow(int index, String targetUserId, bool currentlyFollowing) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    setState(() => _loadingIds.add(targetUserId));

    try {
      if (currentlyFollowing) {
        // Unfollow
        await Supabase.instance.client.from('follows').delete()
            .eq('follower_id', currentUserId)
            .eq('following_id', targetUserId);
        setState(() => _users[index]['is_following_local'] = false);
      } else {
        // Follow
        await Supabase.instance.client.from('follows').insert({
          'follower_id': currentUserId,
          'following_id': targetUserId,
        });
        setState(() => _users[index]['is_following_local'] = true);
      }

      // Update our profile provider so the master numbers stay accurate
      if (mounted) Provider.of<ProfileProvider>(context, listen: false).refreshProfile();

    } catch (e) {
      debugPrint("Error toggling follow from list: $e");
    } finally {
      if (mounted) setState(() => _loadingIds.remove(targetUserId));
    }
  }

  // 🛠️ Remove someone from YOUR followers list
  Future<void> _removeFollower(int index, String followerId) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    setState(() => _loadingIds.add(followerId));

    try {
      await Supabase.instance.client.from('follows').delete()
          .eq('follower_id', followerId)
          .eq('following_id', currentUserId);

      // Remove them from the UI list instantly
      setState(() => _users.removeAt(index));

      // Refresh numbers
      if (mounted) Provider.of<ProfileProvider>(context, listen: false).refreshProfile();

    } catch (e) {
      debugPrint("Error removing follower: $e");
    } finally {
      if (mounted) setState(() => _loadingIds.remove(followerId));
    }
  }

  // 🛠️ iOS Confirmation Popup
  void _showRemoveConfirmation(int index, String followerId, String username) {
    showCupertinoDialog(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: const Text("Remove Follower?"),
        content: Text("SnapQuest won't tell $username they were removed from your followers."),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context); // Close popup
              _removeFollower(index, followerId); // Execute removal
            },
            child: const Text("Remove"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: 'Profile',
        middle: Text(widget.isFollowers ? 'Followers' : 'Following'),
      ),
      child: SafeArea(
        child: _isLoading
            ? const Center(child: CupertinoActivityIndicator())
            : _users.isEmpty
            ? Center(
          child: Text(
            widget.isFollowers ? "No followers yet." : "Not following anyone.",
            style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 16),
          ),
        )
            : ListView.builder(
          physics: const BouncingScrollPhysics(),
          itemCount: _users.length,
          itemBuilder: (context, index) {
            final user = _users[index];
            final avatarUrl = user['avatar_url'];
            final username = user['username'] ?? 'user';
            final name = user['name'] ?? '';
            final userId = user['id'];

            final isFollowingLocal = user['is_following_local'] ?? false;
            final isItemLoading = _loadingIds.contains(userId);

            // --- Determine what button to show ---
            Widget? trailingButton;

            if (_isOwnProfile) {
              if (widget.isFollowers) {
                // REOMVE FOLLOWER BUTTON
                trailingButton = CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  color: CupertinoColors.systemGrey5,
                  borderRadius: BorderRadius.circular(8),
                  minSize: 32,
                  onPressed: isItemLoading ? null : () => _showRemoveConfirmation(index, userId, username),
                  child: isItemLoading
                      ? const CupertinoActivityIndicator(radius: 8)
                      : const Text("Remove", style: TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w600)),
                );
              } else {
                // TOGGLE FOLLOWING BUTTON
                trailingButton = CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  color: isFollowingLocal ? CupertinoColors.systemGrey5 : CupertinoColors.activeBlue,
                  borderRadius: BorderRadius.circular(8),
                  minSize: 32,
                  onPressed: isItemLoading ? null : () => _toggleFollow(index, userId, isFollowingLocal),
                  child: isItemLoading
                      ? const CupertinoActivityIndicator(radius: 8)
                      : Text(
                      isFollowingLocal ? "Following" : "Follow",
                      style: TextStyle(
                          color: isFollowingLocal ? Colors.black : Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600
                      )
                  ),
                );
              }
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: CupertinoColors.systemGrey5,
                    backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                    child: avatarUrl == null ? const Icon(CupertinoIcons.person, color: Colors.grey) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(username, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black)),
                        const SizedBox(height: 2),
                        Text(name, style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 14)),
                      ],
                    ),
                  ),
                  if (trailingButton != null) trailingButton,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}