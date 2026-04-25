import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Provider/ProfileProvider.dart';
import '../../SupabaseService.dart';
import '../../HomeScreen.dart';

class ProfileScreen extends StatefulWidget {
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = SupabaseService();

  @override
  void initState() {

    final provider = Provider.of<ProfileProvider>(context, listen: false);

    provider.setLoading(true); // 👈 ADD THIS LINE

    WidgetsBinding.instance.addPostFrameCallback((_) {
      provider.getProfileOnce();
    });

    super.initState();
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
              // TODO: Wire up Camera (pro_image_editor / camera logic)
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
              // TODO: Wire up Gallery (photo_manager logic)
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

  // --- HELPER: INSTAGRAM STATS COLUMN ---
  /*Widget _buildStatColumn(String label, String count, {Color countColor = Colors.black}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: countColor),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }*/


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
  Widget build(BuildContext context){
    final profileNew = Provider.of<ProfileProvider>(context).userProfile;
    final streakCount = profileNew?['streak_count']?.toString() ?? "12";
    return CupertinoPageScaffold(
      child: SafeArea(
        child: RefreshIndicator(
          color: Colors.white,
          backgroundColor: Colors.black,
          strokeWidth: 2.0,
          onRefresh: () async {
            await Provider.of<ProfileProvider>(context, listen: false).refreshProfile();
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                floating: true,
                delegate: CustomHeaderDelegate(title: 'Profile'),
              ),

              Consumer<ProfileProvider>(
                builder: (context, provider, Widget? child) {
                  if (provider.isLoading && provider.userProfile == null) {
                    return const SliverFillRemaining(
                      child: Center(child: CupertinoActivityIndicator()),
                    );
                  }

                  if (provider.userProfile == null) {
                    return const SliverFillRemaining(
                      child: Center(child: Text("No profile found")),
                    );
                  }



                  // --- 3. INSTAGRAM STYLE PROFILE HEADER ---
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Card(
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Row: Avatar with Streak Badge + Stats
                              Row(
                                children: [
                                  // Avatar with long-press and streak badge
                                  GestureDetector(
                                    onLongPress: () =>
                                        _showProfilePicOverlay(profileNew?['avatar_url']),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: Colors.grey.shade300, width: 2),
                                          ),
                                          child: CircleAvatar(
                                            radius: 42,
                                            backgroundColor: Colors.grey.shade300,
                                            backgroundImage: profileNew?['avatar_url'] != null
                                                ? NetworkImage(profileNew?['avatar_url'])
                                                : null,
                                            child: profileNew?['avatar_url'] == null
                                                ? const Icon(Icons.person,
                                                size: 45, color: Colors.grey)
                                                : null,
                                          ),
                                        ),
                                        // 🔥 Streak Badge on avatar
                                        Positioned(
                                          right: -6,
                                          bottom: -2,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 3),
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
                                  // Stats Row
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
                                        _buildStatColumn('Followers', '15'),
                                        _buildStatColumn('Following', '1'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              // Bio / Name & Email
                              Text(
                                profileNew?['name'] ?? 'Username',
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profileNew?['email'] ?? 'email@example.com',
                                style: TextStyle(
                                    fontSize: 14, color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 16),
                              // Action Buttons (Modern pill + outlined)
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () {
                                        // Edit profile action
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.black,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                        elevation: 1,
                                      ),
                                      child: const Text('Edit Profile',
                                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _showSignOutDialog(context),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: const BorderSide(color: Colors.red),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                      ),
                                      child: const Text('Sign Out',
                                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // --- 4. INSTAGRAM STICKY GRID TABS ---
              SliverPersistentHeader(
                pinned: true,
                // 🛠️ Pass the counts down into the slider delegate
                delegate: GridTabDelegate(postCount: 15, savedCount: 0),
              ),

              // --- 5. THE POSTS GALLERY GRID ---
              SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                ),
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    return Container(
                      color: CupertinoColors.systemGrey5,
                      child: const Center(
                        child: Icon(CupertinoIcons.photo, color: CupertinoColors.systemGrey4, size: 30),
                      ),
                    );
                  },
                  childCount: 15,
                ),
              ),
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

  GridTabDelegate({this.postCount = 15, this.savedCount = 0});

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
                // 🛠️ Left Tab: Posts Icon + Count
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(CupertinoIcons.circle_grid_3x3, color: Colors.black, size: 24),
                      const SizedBox(width: 6),
                      Text('$postCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
                // 🛠️ Right Tab: Saved/Bookmark Icon + Count
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.bookmark, color: Colors.grey.shade400, size: 24),
                      const SizedBox(width: 6),
                      Text('$savedCount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey.shade400)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Active Indicator Line
          Row(
            children: [
              Expanded(child: Container(height: 1.5, color: Colors.black)),
              Expanded(child: Container(height: 1.5, color: Colors.transparent)),
            ],
          )
        ],
      ),
    );
  }

  @override
  double get maxExtent => 48;
  @override
  double get minExtent => 48;
  @override
  // 🛠️ Changed to true so the numbers can dynamically update when you load them from Supabase later
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
}