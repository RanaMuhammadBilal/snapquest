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
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProfileProvider>(context, listen: false).getProfileOnce();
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
        // Slightly smaller, greyer title is standard for iOS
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
                // 🛠️ FIX: Explicitly size the icon to 22
                Icon(CupertinoIcons.camera, color: Colors.black, size: 22),
                SizedBox(width: 8),
                // 🛠️ FIX: Explicitly size the text to 18 (Standard iOS Action Sheet size)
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
          // 🛠️ FIX: Match the font size and add semi-bold weight for the cancel button
          child: const Text('Cancel', style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  // --- 2. THE LONG-PRESS PICTURE MODAL ---
  // --- 2. THE LONG-PRESS PICTURE MODAL ---
  void _showProfilePicOverlay(String? imageUrl) {
    showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.85), // Premium dark blur effect
      barrierDismissible: true,
      barrierLabel: "ProfilePic",
      pageBuilder: (context, animation, secondaryAnimation) {
        bool isSquare = false; // Local state for the shape toggle
        return StatefulBuilder(
          builder: (context, setState) {
            // Calculate size based on screen width
            final double imageSize = MediaQuery.of(context).size.width * 0.8;

            return Material(
              type: MaterialType.transparency,
              child: Center(
                // 🛠️ Wrap in a SizedBox to perfectly contain the image and buttons
                child: SizedBox(
                  width: imageSize,
                  height: imageSize,
                  child: Stack(
                    clipBehavior: Clip.none, // Allows buttons to sit slightly outside the border
                    children: [

                      // 1. The Image Itself
                      Positioned.fill(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          decoration: BoxDecoration(
                            shape: BoxShape.rectangle,
                            borderRadius: isSquare
                                ? BorderRadius.circular(24) // Rounded square
                                : BorderRadius.circular(imageSize / 2), // Perfect circle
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

                      // 2. Shape Toggle Button (Left Side)
                      // 🛠️ AnimatedAlign smoothly glides the button as the border expands/shrinks
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        // -0.75 puts it on the 45-degree curve of the circle. -1.05 puts it on the square corner.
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

                      // 3. Edit Button (Right Side)
                      // 🛠️ Mirrors the exact mathematical alignment of the left button
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        alignment: isSquare ? const Alignment(1.05, 1.15) : const Alignment(0.75, 0.95),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pop(context); // Close the picture overlay first
                            _showEditActionSheet(); // Then pop up the action sheet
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
  Widget _buildStatColumn(String label, String count) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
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
                delegate: CustomHeaderDelegate(title: 'Profile'), // Assuming this is from HomeScreen.dart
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

                  final profile = provider.userProfile!;

                  // --- 3. INSTAGRAM STYLE PROFILE HEADER ---
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Row: Avatar + Stats
                          Row(
                            children: [
                              // Avatar with Long Press
                              GestureDetector(
                                onLongPress: () => _showProfilePicOverlay(profile['avatar_url']),
                                child: Container(
                                  padding: const EdgeInsets.all(3), // Border spacing
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: CupertinoColors.systemGrey4, width: 1.5),
                                  ),
                                  child: profile['avatar_url'] == null
                                      ? const CircleAvatar(
                                    radius: 40,
                                    backgroundColor: CupertinoColors.systemGrey6,
                                    child: Icon(CupertinoIcons.person, color: Colors.grey),
                                  )
                                      : CircleAvatar(
                                    radius: 40,
                                    backgroundImage: NetworkImage(profile['avatar_url']),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),

                              // Stats Row
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildStatColumn("Posts", "15"),
                                    _buildStatColumn("Followers", "1.2M"),
                                    _buildStatColumn("Following", "1"),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Bio Section
                          Text(
                            profile['name'] ?? '',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile['email'] ?? '',
                            style: const TextStyle(fontSize: 14, color: Colors.black87),
                          ),
                          const SizedBox(height: 16),

                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  color: CupertinoColors.systemGrey5,
                                  borderRadius: BorderRadius.circular(8),
                                  child: const Text('Edit Profile', style: TextStyle(color: Colors.black, fontSize: 14, fontWeight: FontWeight.w600)),
                                  onPressed: () {},
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  color: CupertinoColors.systemGrey5,
                                  borderRadius: BorderRadius.circular(8),
                                  child: const Text('Sign Out', style: TextStyle(color: Colors.red, fontSize: 14, fontWeight: FontWeight.w600)),
                                  onPressed: () => _showSignOutDialog(context),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // --- 4. INSTAGRAM STICKY GRID TABS ---
              SliverPersistentHeader(
                pinned: true,
                delegate: GridTabDelegate(),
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
                    // Placeholder for actual posts
                    return Container(
                      color: CupertinoColors.systemGrey5,
                      child: const Center(
                        child: Icon(CupertinoIcons.photo, color: CupertinoColors.systemGrey4, size: 30),
                      ),
                    );
                  },
                  childCount: 15, // Change this to provider.posts.length later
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
                const Expanded(child: Icon(CupertinoIcons.square_grid_2x2, color: Colors.black, size: 26)),
                Expanded(child: Icon(CupertinoIcons.person_crop_square, color: Colors.grey.shade400, size: 28)),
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
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => false;
}