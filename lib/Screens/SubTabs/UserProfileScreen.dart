import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Provider/ProfileProvider.dart'; // Make sure this path is correct

class UserProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const UserProfileScreen({Key? key, required this.user}) : super(key: key);

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  // 🛠️ NEW: Master loading state for the whole screen
  bool _isScreenLoading = true;
  Map<String, dynamic> _latestProfile = {};

  List<dynamic> _userPosts = [];
  bool _isLoadingPosts = false;

  // Follow State Variables
  bool _isFollowing = false;
  bool _isFollowLoading = false;
  int _localFollowersCount = 0;
  bool _isOwnProfile = false;

  @override
  void initState() {
    super.initState();
    // Start by assuming the passed user data, but we will immediately fetch fresh data
    _latestProfile = widget.user;
    _localFollowersCount = int.tryParse(_latestProfile['followers_count']?.toString() ?? '0') ?? 0;

    _initializeData();
  }

  // 🛠️ NEW: Master initialization function. Wait for EVERYTHING before showing UI.
  Future<void> _initializeData() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    _isOwnProfile = currentUserId == widget.user['id'];

    try {
      // 1. Fetch the absolute freshest profile data (so followers_count isn't stuck at 0)
      final profileRes = await Supabase.instance.client
          .from('profiles')
          .select('*')
          .eq('id', widget.user['id'])
          .maybeSingle();

      if (profileRes != null) {
        _latestProfile = profileRes;
        _localFollowersCount = int.tryParse(_latestProfile['followers_count']?.toString() ?? '0') ?? 0;
      }

      // 2. Fetch the posts
      final postsRes = await Supabase.instance.client
          .from('posts')
          .select('*')
          .eq('user_id', widget.user['id'])
          .order('created_at', ascending: false);
      _userPosts = postsRes;

      // 3. Check follow status
      if (!_isOwnProfile && currentUserId != null) {
        final followRes = await Supabase.instance.client
            .from('follows')
            .select('id')
            .eq('follower_id', currentUserId)
            .eq('following_id', widget.user['id'])
            .maybeSingle();

        _isFollowing = followRes != null;
      }
    } catch (e) {
      debugPrint("Init Error: $e");
    } finally {
      // Once EVERYTHING is downloaded, turn off the master loading spinner
      if (mounted) {
        setState(() {
          _isScreenLoading = false;
        });
      }
    }
  }

  // 🛠️ Toggle Follow/Unfollow
  Future<void> _toggleFollow() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    setState(() => _isFollowLoading = true);

    try {
      if (_isFollowing) {
        // UNFOLLOW logic
        await Supabase.instance.client
            .from('follows')
            .delete()
            .eq('follower_id', currentUserId)
            .eq('following_id', widget.user['id']);

        if (mounted) {
          setState(() {
            _isFollowing = false;
            _localFollowersCount = (_localFollowersCount > 0) ? _localFollowersCount - 1 : 0;
          });
        }
      } else {
        // FOLLOW logic
        await Supabase.instance.client.from('follows').insert({
          'follower_id': currentUserId,
          'following_id': widget.user['id'],
        });

        if (mounted) {
          setState(() {
            _isFollowing = true;
            _localFollowersCount += 1;
          });
        }
      }

      // Refresh your own provider so your "Following" number goes up globally
      if (mounted) {
        Provider.of<ProfileProvider>(context, listen: false).refreshProfile();
      }

    } catch (e) {
      debugPrint("Error toggling follow: $e");
    } finally {
      if (mounted) setState(() => _isFollowLoading = false);
    }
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
    // 🛠️ If the screen is still fetching the initial data, show a full screen loader
    if (_isScreenLoading) {
      return const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemBackground,
        navigationBar: CupertinoNavigationBar(
          previousPageTitle: 'Back',
        ),
        child: Center(child: CupertinoActivityIndicator(radius: 15)),
      );
    }

    // 🛠️ Use the freshest profile data from Supabase
    final profile = _latestProfile;

    final streakCount = profile['streak_count']?.toString() ?? "0";
    final followersCount = _localFollowersCount.toString();
    final followingCount = profile['following_count']?.toString() ?? "0";
    final username = profile['username']?.toString() ?? "username";
    final int postsCountInt = int.tryParse(profile['posts_count']?.toString() ?? '0') ?? _userPosts.length;

    final String? fetchedBio = profile['bio'];
    final bool hasBio = fetchedBio != null && fetchedBio.trim().isNotEmpty;
    final String displayBio = hasBio
        ? (fetchedBio.length > 150 ? '${fetchedBio.substring(0, 150)}...' : fetchedBio)
        : '';

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: 'Back',
        middle: Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      child: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            // --- PROFILE HEADER ---
            SliverToBoxAdapter(
              child: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12, top: 16),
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
                              Stack(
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
                                      backgroundImage: profile['avatar_url'] != null
                                          ? NetworkImage(profile['avatar_url'])
                                          : null,
                                      child: profile['avatar_url'] == null
                                          ? const Icon(CupertinoIcons.person, size: 45, color: Colors.grey)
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
                              const SizedBox(width: 20),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _buildStatColumn('Streak', streakCount, valueColor: Colors.deepOrange, icon: Icons.local_fire_department),
                                    _buildStatColumn('Followers', followersCount),
                                    _buildStatColumn('Following', followingCount),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            profile['name'] ?? 'Username',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                          ),

                          if (hasBio) ...[
                            const SizedBox(height: 4),
                            Text(
                              displayBio,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                            ),
                          ],

                          const SizedBox(height: 16),

                          // 🛠️ DYNAMIC BUTTONS (Follow / Message / Edit Profile)
                          if (_isOwnProfile)
                            SizedBox(
                              width: double.infinity,
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                color: CupertinoColors.systemGrey5,
                                borderRadius: BorderRadius.circular(8),
                                onPressed: () {
                                  // TODO: Navigate to Edit Profile
                                },
                                child: const Text('Edit Profile', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black)),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    color: _isFollowing ? CupertinoColors.systemGrey5 : CupertinoColors.activeBlue,
                                    borderRadius: BorderRadius.circular(8),
                                    onPressed: _isFollowLoading ? null : _toggleFollow,
                                    child: _isFollowLoading
                                        ? const CupertinoActivityIndicator()
                                        : Text(
                                      _isFollowing ? 'Following' : 'Follow',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: _isFollowing ? Colors.black : Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    color: CupertinoColors.systemGrey5,
                                    borderRadius: BorderRadius.circular(8),
                                    onPressed: () {
                                      // TODO: Implement Chat/Message Logic
                                    },
                                    child: const Text('Message', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black)),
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

            // --- STICKY GRID TAB ---
            SliverPersistentHeader(
              pinned: true,
              delegate: UserGridTabDelegate(postCount: postsCountInt),
            ),

            // --- POSTS GRID ---
            if (_isLoadingPosts)
              const SliverFillRemaining(
                child: Center(child: CupertinoActivityIndicator()),
              )
            else if (_userPosts.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text("No posts yet.", style: TextStyle(color: CupertinoColors.systemGrey, fontSize: 16)),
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
                    final post = _userPosts[index];
                    final imageUrl = post['image_url'];

                    return GestureDetector(
                      onTap: () {
                        print("Viewing post: ${post['id']}");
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
                            : const Center(
                          child: Icon(CupertinoIcons.photo, color: CupertinoColors.systemGrey4, size: 30),
                        ),
                      ),
                    );
                  },
                  childCount: _userPosts.length,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// --- HELPER DELEGATE FOR STICKY GRID TABS ---
class UserGridTabDelegate extends SliverPersistentHeaderDelegate {
  final int postCount;

  UserGridTabDelegate({this.postCount = 0});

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
    );
  }

  @override
  double get maxExtent => 48;
  @override
  double get minExtent => 48;
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
}