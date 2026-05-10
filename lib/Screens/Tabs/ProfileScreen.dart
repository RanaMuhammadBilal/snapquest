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
    final textColor = CupertinoColors.label.resolveFrom(context);
    showCupertinoDialog(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: Text("Sign Out", style: TextStyle(color: textColor)),
        content: Text("Are you sure you want to sign out from this account?", style: TextStyle(color: textColor)),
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
    final primaryColor = CupertinoTheme.of(context).primaryColor;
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
    final textColor = CupertinoColors.label.resolveFrom(context);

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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.camera, color: textColor, size: 22),
                const SizedBox(width: 8),
                Text('Take Picture', style: TextStyle(color: textColor, fontSize: 18)),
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo, color: textColor, size: 22),
                const SizedBox(width: 8),
                Text('Choose from Gallery', style: TextStyle(color: textColor, fontSize: 18)),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: CupertinoColors.destructiveRed.resolveFrom(context), fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  void _showProfilePicOverlay(String? imageUrl) {
    final primaryColor = CupertinoTheme.of(context).primaryColor;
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
                              color: primaryColor,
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
  Widget _buildStatColumn(String label, String value, Color textColor, {Color? valueColor, IconData? icon, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, color: valueColor ?? textColor, size: 20),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: valueColor ?? textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: CupertinoColors.systemGrey, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ProfileProvider>(context);
    final profileNew = provider.userProfile;

    // 🎨 Dynamic Theme Colors
    final primaryColor = CupertinoTheme.of(context).primaryColor;
    final scaffoldBgColor = CupertinoTheme.of(context).scaffoldBackgroundColor;
    final cardColor = CupertinoTheme.of(context).barBackgroundColor; // Great for surfaces
    final textColor = CupertinoColors.label.resolveFrom(context);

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
      backgroundColor: scaffoldBgColor,
      child: SafeArea(
        child: RefreshIndicator(
          color: Colors.white,
          backgroundColor: primaryColor,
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
                delegate: CustomHeaderDelegate(title: username, isSetting: true),
              ),

              if (provider.isLoading && profileNew == null)
                const SliverFillRemaining(child: Center(child: CupertinoActivityIndicator()))
              else if (profileNew == null)
                SliverFillRemaining(child: Center(child: Text("No profile found", style: TextStyle(color: textColor))))
              else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12, top: 1),
                        child: Container(
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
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
                                              border: Border.all(color: CupertinoColors.systemGrey4.resolveFrom(context), width: 2),
                                            ),
                                            child: CircleAvatar(
                                              radius: 42,
                                              backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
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
                                          _buildStatColumn('Streak', '$streakCount', textColor, valueColor: Colors.deepOrange, icon: Icons.local_fire_department),
                                          _buildStatColumn('Followers', followersCount, textColor, onTap: () {
                                            if (profileNew['id'] != null) {
                                              Navigator.push(context, CupertinoPageRoute(
                                                  builder: (context) => FollowListScreen(userId: profileNew['id'], isFollowers: true)
                                              ));
                                            }
                                          }),
                                          _buildStatColumn('Following', followingCount, textColor, onTap: () {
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
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textColor),
                                ),
                                const SizedBox(height: 4),
                                if (hasBio)
                                  Text(
                                    displayBio,
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14, color: CupertinoColors.systemGrey),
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
                                          color: primaryColor.withAlpha(43),
                                          border: BoxBorder.all(color: primaryColor.withAlpha(93)),
                                          borderRadius: BorderRadius.circular(12)
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
                                      child: Text("+ Add bio", style: TextStyle(fontSize: 14, color: primaryColor, fontWeight: FontWeight.w600)),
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
                                      child: CupertinoButton(
                                        color: CupertinoColors.systemGrey5.resolveFrom(context),
                                        onPressed: () => _showSignOutDialog(context),
                                        child: Text('Sign Out', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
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
                    delegate: GridTabDelegate(postCount: postsCountInt, savedCount: 0, bgColor: scaffoldBgColor, textColor: textColor),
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
                                    Text("Create your first snap", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text("    and start your streak", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.local_fire_department, size: 26, color: Colors.deepOrange),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            CupertinoButton.filled(
                              borderRadius: BorderRadius.circular(30),
                              child: const Text("Create Snap", style: TextStyle(fontWeight: FontWeight.bold)),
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
                              Navigator.push(
                                context,
                                CupertinoPageRoute(
                                  builder: (context) => SinglePostScreen(post: post),
                                ),
                              );
                            },
                            child: Container(
                              color: CupertinoColors.systemGrey5.resolveFrom(context),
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
  final Color bgColor;
  final Color textColor;

  GridTabDelegate({this.postCount = 0, this.savedCount = 0, required this.bgColor, required this.textColor});

  late String postSnaps = postCount <=1 ? '$postCount Snap' : '$postCount Snaps';

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: bgColor,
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
                      Icon(CupertinoIcons.circle_grid_3x3, color: textColor, size: 24),
                      if (postCount > 0) ...[
                        const SizedBox(width: 6),
                        Text(postSnaps, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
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
// 🛠️ FOLLOWERS / FOLLOWING LIST SCREEN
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

  final Set<String> _loadingIds = {};

  @override
  void initState() {
    super.initState();
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    _isOwnProfile = currentUserId == widget.userId;

    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    try {
      final client = Supabase.instance.client;
      List<String> targetIds = [];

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

      final profilesRes = await client.from('profiles').select('*').inFilter('id', targetIds);

      if (mounted) {
        setState(() {
          _users = profilesRes.map((e) => Map<String, dynamic>.from(e)).toList();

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

  Future<void> _toggleFollow(int index, String targetUserId, bool currentlyFollowing) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    setState(() => _loadingIds.add(targetUserId));

    try {
      if (currentlyFollowing) {
        await Supabase.instance.client.from('follows').delete()
            .eq('follower_id', currentUserId)
            .eq('following_id', targetUserId);
        setState(() => _users[index]['is_following_local'] = false);
      } else {
        await Supabase.instance.client.from('follows').insert({
          'follower_id': currentUserId,
          'following_id': targetUserId,
        });
        setState(() => _users[index]['is_following_local'] = true);
      }

      if (mounted) Provider.of<ProfileProvider>(context, listen: false).refreshProfile();

    } catch (e) {
      debugPrint("Error toggling follow from list: $e");
    } finally {
      if (mounted) setState(() => _loadingIds.remove(targetUserId));
    }
  }

  Future<void> _removeFollower(int index, String followerId) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    setState(() => _loadingIds.add(followerId));

    try {
      await Supabase.instance.client.from('follows').delete()
          .eq('follower_id', followerId)
          .eq('following_id', currentUserId);

      setState(() => _users.removeAt(index));

      if (mounted) Provider.of<ProfileProvider>(context, listen: false).refreshProfile();

    } catch (e) {
      debugPrint("Error removing follower: $e");
    } finally {
      if (mounted) setState(() => _loadingIds.remove(followerId));
    }
  }

  void _showRemoveConfirmation(int index, String followerId, String username) {
    final textColor = CupertinoColors.label.resolveFrom(context);
    showCupertinoDialog(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: Text("Remove Follower?", style: TextStyle(color: textColor)),
        content: Text("SnapQuest won't tell $username they were removed from your followers.", style: TextStyle(color: textColor)),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context);
              _removeFollower(index, followerId);
            },
            child: const Text("Remove"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffoldBgColor = CupertinoTheme.of(context).scaffoldBackgroundColor;
    final primaryColor = CupertinoTheme.of(context).primaryColor;
    final textColor = CupertinoColors.label.resolveFrom(context);

    return CupertinoPageScaffold(
      backgroundColor: scaffoldBgColor,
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

            Widget? trailingButton;

            if (_isOwnProfile) {
              if (widget.isFollowers) {
                trailingButton = CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  color: CupertinoColors.systemGrey5.resolveFrom(context),
                  borderRadius: BorderRadius.circular(8),
                  minSize: 32,
                  onPressed: isItemLoading ? null : () => _showRemoveConfirmation(index, userId, username),
                  child: isItemLoading
                      ? const CupertinoActivityIndicator(radius: 8)
                      : Text("Remove", style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600)),
                );
              } else {
                trailingButton = CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  color: isFollowingLocal ? CupertinoColors.systemGrey5.resolveFrom(context) : primaryColor,
                  borderRadius: BorderRadius.circular(8),
                  minSize: 32,
                  onPressed: isItemLoading ? null : () => _toggleFollow(index, userId, isFollowingLocal),
                  child: isItemLoading
                      ? const CupertinoActivityIndicator(radius: 8)
                      : Text(
                      isFollowingLocal ? "Following" : "Follow",
                      style: TextStyle(
                          color: isFollowingLocal ? textColor : Colors.white,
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
                    backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
                    backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                    child: avatarUrl == null ? const Icon(CupertinoIcons.person, color: Colors.grey) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(username, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: textColor)),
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

class SinglePostScreen extends StatelessWidget {
  final Map<String, dynamic> post;

  const SinglePostScreen({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoTheme.of(context).scaffoldBackgroundColor,
      navigationBar: const CupertinoNavigationBar(
        previousPageTitle: 'Back',
        middle: Text('Snap', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: PostCard(post: post),
        ),
      ),
    );
  }
}