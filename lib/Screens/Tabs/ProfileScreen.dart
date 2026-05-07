import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Provider/ProfileProvider.dart';
import '../../SupabaseService.dart';
import '../../HomeScreen.dart';
import '../SubTabs/EditProfileScreen.dart';
import 'SnapScreen.dart';

class ProfileScreen extends StatefulWidget {
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = SupabaseService();

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<ProfileProvider>(context, listen: false);
    provider.setLoading(true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      provider.getProfileOnce();
      // Ensure you also call provider.fetchUserPosts() here or inside getProfileOnce!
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
              await _service.signOut(context);
            },
            child: const Text("Yes"),
          ),
        ],
      ),
    );
  }

  // --- 1. THE CAMERA / GALLERY ACTION SHEET ---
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
            onPressed: () {
              Navigator.pop(context);
              print("Take Picture Triggered");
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
            onPressed: () {
              Navigator.pop(context);
              print("Gallery Triggered");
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

  // --- 2. THE LONG-PRESS PICTURE MODAL ---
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
                      // 1. The Image Itself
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
                                ? DecorationImage(
                              image: NetworkImage(imageUrl),
                              fit: BoxFit.cover,
                            )
                                : null,
                          ),
                          child: imageUrl == null
                              ? const Icon(CupertinoIcons.person, size: 80, color: Colors.grey)
                              : null,
                        ),
                      ),

                      // 2. Shape Toggle Button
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
                            child: Icon(
                              isSquare ? CupertinoIcons.circle : CupertinoIcons.square,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),

                      // 3. Edit Button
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
                            child: const Icon(
                              CupertinoIcons.pencil,
                              color: Colors.white,
                              size: 24,
                            ),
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

  // 🛠️ THE NEW EDIT PROFILE POPUP LAUNCHER
  void _openEditProfileSheet(Map<String, dynamic> currentProfile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allows the sheet to take up more screen space
      backgroundColor: Colors.transparent,
      builder: (context) => EditProfileSheet(currentProfile: currentProfile),
    );
  }

  Widget _buildStatColumn(String label, String value, {Color? valueColor, IconData? icon}) {
    return Column(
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

    final rawBio = profileNew?['bio'] ?? 'Loading bio...';
    final displayBio = rawBio.length > 150 ? '${rawBio.substring(0, 150)}...' : rawBio;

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
                const SliverFillRemaining(
                  child: Center(child: CupertinoActivityIndicator()),
                )
              else if (profileNew == null)
                const SliverFillRemaining(
                  child: Center(child: Text("No profile found")),
                )
              else ...[
                  // --- 3. INSTAGRAM STYLE PROFILE HEADER ---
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
                                                  const Icon(Icons.local_fire_department,
                                                      color: Colors.white, size: 16),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    streakCount,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 14,
                                                    ),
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
                                          _buildStatColumn(
                                            'Streak',
                                            '$streakCount',
                                            valueColor: Colors.deepOrange,
                                            icon: Icons.local_fire_department,
                                          ),
                                          _buildStatColumn('Followers', followersCount),
                                          _buildStatColumn('Following', followingCount),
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
                                Text(
                                  displayBio,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CupertinoButton.filled(
                                        onPressed: () {
                                          // 🛠️ THIS PUSHES THE NEW FULL SCREEN WITH THE SMOOTH SLIDE ANIMATION
                                          Navigator.push(
                                            context,
                                            CupertinoPageRoute(
                                              builder: (context) => EditProfileScreen(currentProfile: profileNew),
                                            ),
                                          );
                                        },
                                        child: const Text('Edit Profile',
                                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: CupertinoButton.tinted(
                                        onPressed: () => _showSignOutDialog(context),
                                        child: const Text('Sign Out',
                                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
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

                  // --- 4. INSTAGRAM STICKY GRID TABS ---
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: GridTabDelegate(postCount: postsCountInt, savedCount: 0),
                  ),

                  // --- 5. THE POSTS GALLERY GRID OR EMPTY STATE ---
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
                                    const Text(
                                      "Create your first post",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        Text(
                                          "    and start your streak",
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87,
                                          ),
                                        ),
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
                                Navigator.push(
                                    context,
                                    CupertinoPageRoute(builder: (context) => const SnapScreen())
                                );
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
                                  return const Center(
                                    child: CupertinoActivityIndicator(),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) => const Center(
                                  child: Icon(CupertinoIcons.exclamationmark_triangle, color: Colors.grey),
                                ),
                              )
                                  : const Center(
                                child: Icon(CupertinoIcons.photo, color: CupertinoColors.systemGrey4, size: 30),
                              ),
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

// --- HELPER DELEGATE FOR STICKY GRID TABS ---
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

  @override
  double get maxExtent => 48;
  @override
  double get minExtent => 48;
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
}


// ============================================================================
// 🛠️ NEW: PREMIUM EDIT PROFILE BOTTOM SHEET
// ============================================================================
class EditProfileSheet extends StatefulWidget {
  final Map<String, dynamic> currentProfile;

  const EditProfileSheet({Key? key, required this.currentProfile}) : super(key: key);

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  late TextEditingController _nameController;
  late TextEditingController _usernameController;
  late TextEditingController _bioController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill the controllers with existing data
    _nameController = TextEditingController(text: widget.currentProfile['name'] ?? '');
    _usernameController = TextEditingController(text: widget.currentProfile['username'] ?? '');
    _bioController = TextEditingController(text: widget.currentProfile['bio'] ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);

    // TODO: Wire this up to your Supabase update logic!
    // Example: await Supabase.instance.client.from('profiles').update({...}).eq('id', userId);

    // Simulating network delay for now
    await Future.delayed(const Duration(seconds: 1));

    if (mounted) {
      // Trigger a provider refresh here so the UI updates
      Provider.of<ProfileProvider>(context, listen: false).refreshProfile();
      Navigator.pop(context); // Close the sheet
    }
  }

  // Helper widget to build clean, grouped text fields
  Widget _buildFieldGroup(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 6),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(fontSize: 13, color: CupertinoColors.systemGrey, fontWeight: FontWeight.w600),
          ),
        ),
        Container(
          color: CupertinoColors.white,
          child: child,
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // We wrap it in a Gesture detector to un-focus the keyboard when tapping outside
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        // Takes exactly 75% of the screen height
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: CupertinoColors.systemGroupedBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // --- HEADER WITH DRAG HANDLE ---
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: const BoxDecoration(
                color: CupertinoColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  // Little grey drag handle pill
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemGrey4,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Text("Cancel", style: TextStyle(color: CupertinoColors.activeBlue, fontSize: 17)),
                      ),
                      const Text(
                        "Edit Profile",
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      GestureDetector(
                        onTap: _isSaving ? null : _saveProfile,
                        child: _isSaving
                            ? const CupertinoActivityIndicator()
                            : const Text("Save", style: TextStyle(color: CupertinoColors.activeBlue, fontSize: 17, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 0.5, color: CupertinoColors.systemGrey4),

            // --- SCROLLABLE FORM FIELDS ---
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 24, bottom: 40),
                children: [
                  _buildFieldGroup(
                    "Name",
                    CupertinoTextField(
                      controller: _nameController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: null, // Removes default border
                      placeholder: "Your Name",
                      style: const TextStyle(fontSize: 16, color: Colors.black),
                    ),
                  ),

                  _buildFieldGroup(
                    "Username",
                    CupertinoTextField(
                      controller: _usernameController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: null,
                      placeholder: "username",
                      style: const TextStyle(fontSize: 16, color: Colors.black),
                    ),
                  ),

                  _buildFieldGroup(
                    "Bio",
                    CupertinoTextField(
                      controller: _bioController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: null,
                      placeholder: "Write something about yourself...",
                      style: const TextStyle(fontSize: 16, color: Colors.black),
                      maxLines: 4, // 🛠️ Multiline input for Bio
                      maxLength: 150, // 🛠️ Strict Instagram-style limit
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}