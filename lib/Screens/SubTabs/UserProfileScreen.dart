import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Provider/ProfileProvider.dart';
import '../../Provider/ThemeProvider.dart'; //  Added ThemeProvider
import '../../SupabaseService.dart';
import '../../UiHelper.dart';
import '../Tabs/ProfileScreen.dart';


class UserProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const UserProfileScreen({Key? key, required this.user}) : super(key: key);

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  bool _isScreenLoading = true;
  Map<String, dynamic> _latestProfile = {};
  List<dynamic> _userPosts = [];
  bool _isLoadingPosts = false;

  bool _isFollowing = false;
  bool _isFollowLoading = false;
  int _localFollowersCount = 0;
  bool _isOwnProfile = false;

  @override
  void initState() {
    super.initState();
    _latestProfile = widget.user;
    _localFollowersCount = int.tryParse(_latestProfile['followers_count']?.toString() ?? '0') ?? 0;
    _initializeData();
  }

  Future<void> _initializeData() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    _isOwnProfile = currentUserId == widget.user['id'];

    try {
      final profileRes = await Supabase.instance.client
          .from('profiles')
          .select('*')
          .eq('id', widget.user['id'])
          .maybeSingle();

      if (profileRes != null) {
        _latestProfile = profileRes;
        _localFollowersCount = int.tryParse(_latestProfile['followers_count']?.toString() ?? '0') ?? 0;
      }

      final postsRes = await Supabase.instance.client
          .from('posts')
          .select('*')
          .eq('user_id', widget.user['id'])
          .order('created_at', ascending: false);
      _userPosts = postsRes;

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
      if (mounted) setState(() => _isScreenLoading = false);
    }
  }

  Future<void> _toggleFollow() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;
    setState(() => _isFollowLoading = true);
    try {
      if (_isFollowing) {
        await Supabase.instance.client.from('follows').delete().eq('follower_id', currentUserId).eq('following_id', widget.user['id']);
        if (mounted) setState(() { _isFollowing = false; _localFollowersCount = (_localFollowersCount > 0) ? _localFollowersCount - 1 : 0; });
      } else {
        await Supabase.instance.client.from('follows').insert({'follower_id': currentUserId, 'following_id': widget.user['id']});
        if (mounted) setState(() { _isFollowing = true; _localFollowersCount += 1; });
      }
      if (mounted) Provider.of<ProfileProvider>(context, listen: false).refreshProfile();
    } catch (e) {
      debugPrint("Error toggling follow: $e");
    } finally {
      if (mounted) setState(() => _isFollowLoading = false);
    }
  }

  void _showUserActionSheet() {
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) => CupertinoActionSheet(
        actions: <CupertinoActionSheetAction>[
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              SupabaseService().reportContent(
                reportedUserId: widget.user['id'],
                reason: 'Inappropriate user profile',
              );
              UiHelper().showCustomSnackBar(context, "User reported. We will review their profile shortly.");
            },
            child: const Text('Report User', style: TextStyle(color: CupertinoColors.destructiveRed)),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              SupabaseService().blockUser(widget.user['id']);
              UiHelper().showCustomSnackBar(context, "User blocked. You will no longer see their content.");
              // Optionally navigate back since they are blocked
              Future.delayed(const Duration(seconds: 1), () {
                if (mounted) Navigator.pop(this.context);
              });
            },
            child: const Text('Block User', style: TextStyle(color: CupertinoColors.destructiveRed)),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color textColor, Color subColor, {Color? valueColor, IconData? icon}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) Icon(icon, color: valueColor ?? textColor, size: 20),
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: valueColor ?? textColor)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: subColor, fontWeight: FontWeight.w500)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    //  Theme Resolution
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = CupertinoColors.label.resolveFrom(context);
    final subTextColor = CupertinoColors.secondaryLabel.resolveFrom(context);

    final cardColor = themeProvider.currentThemeType == ThemeModeType.custom
        ? themeProvider.customCardColor
        : (isDark ? const Color(0xFF1C1C1E) : CupertinoColors.white);

    if (_isScreenLoading) {
      return CupertinoPageScaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          border: null,
          previousPageTitle: 'Back',
        ),
        child: const Center(child: CupertinoActivityIndicator(radius: 15)),
      );
    }

    final profile = _latestProfile;
    final streakCount = profile['streak_count']?.toString() ?? "0";
    final followersCount = _localFollowersCount.toString();
    final followingCount = profile['following_count']?.toString() ?? "0";
    final username = profile['username']?.toString() ?? "username";
    final int postsCountInt = int.tryParse(profile['posts_count']?.toString() ?? '0') ?? _userPosts.length;
    final String? fetchedBio = profile['bio'];
    final bool hasBio = fetchedBio != null && fetchedBio.trim().isNotEmpty;
    final String displayBio = hasBio ? (fetchedBio.length > 150 ? '${fetchedBio.substring(0, 150)}...' : fetchedBio) : '';

    return CupertinoPageScaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        border: null,
        previousPageTitle: 'Back',
        middle: Text(username, style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
        trailing: !_isOwnProfile 
          ? GestureDetector(
              onTap: _showUserActionSheet,
              child: Icon(CupertinoIcons.ellipsis, color: textColor, size: 22),
            )
          : null,
      ),
      child: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12, top: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black.withOpacity(0.2) : Colors.black.withOpacity(0.05),
                          blurRadius: 10, offset: const Offset(0, 4),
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
                                      border: Border.all(color: CupertinoColors.systemGrey4.resolveFrom(context), width: 2),
                                    ),
                                    child: CircleAvatar(
                                      radius: 42,
                                      backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
                                      backgroundImage: profile['avatar_url'] != null ? NetworkImage(profile['avatar_url']) : null,
                                      child: profile['avatar_url'] == null ? Icon(CupertinoIcons.person, size: 45, color: subTextColor) : null,
                                    ),
                                  ),
                                  Positioned(
                                    right: -6, bottom: -2,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                      decoration: BoxDecoration(color: Colors.deepOrange, borderRadius: BorderRadius.circular(20)),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.local_fire_department, color: Colors.white, size: 16),
                                          const SizedBox(width: 2),
                                          Text(streakCount, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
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
                                    _buildStatColumn('Streak', streakCount, textColor, subTextColor, valueColor: Colors.deepOrange, icon: Icons.local_fire_department),
                                    _buildStatColumn('Followers', followersCount, textColor, subTextColor),
                                    _buildStatColumn('Following', followingCount, textColor, subTextColor),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(profile['name'] ?? 'Username', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textColor)),
                          if (hasBio) ...[
                            const SizedBox(height: 4),
                            Text(displayBio, maxLines: 4, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: subTextColor)),
                          ],
                          const SizedBox(height: 16),
                          if (_isOwnProfile)
                            SizedBox(
                              width: double.infinity,
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                color: CupertinoColors.systemFill.resolveFrom(context),
                                borderRadius: BorderRadius.circular(8),
                                onPressed: () {
                                  // Logic handled in Tab Controller usually
                                },
                                child: Text('Edit Profile', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    color: _isFollowing ? CupertinoColors.systemFill.resolveFrom(context) : theme.primaryColor,
                                    borderRadius: BorderRadius.circular(8),
                                    onPressed: _isFollowLoading ? null : _toggleFollow,
                                    child: _isFollowLoading
                                        ? const CupertinoActivityIndicator()
                                        : Text(_isFollowing ? 'Following' : 'Follow', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _isFollowing ? textColor : Colors.white)),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    color: CupertinoColors.systemFill.resolveFrom(context),
                                    borderRadius: BorderRadius.circular(8),
                                    onPressed: () {},
                                    child: Text('Message', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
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
              delegate: UserGridTabDelegate(postCount: postsCountInt, bgColor: theme.scaffoldBackgroundColor, textColor: textColor),
            ),
            if (_userPosts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text("No posts yet.", style: TextStyle(color: subTextColor, fontSize: 16))),
              )
            else
              SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 2, mainAxisSpacing: 2),
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final post = _userPosts[index];
                    final imageUrl = post['image_url'];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(context, CupertinoPageRoute(builder: (context) => SinglePostScreen(post: post)));
                      },
                      child: Container(
                        color: CupertinoColors.systemFill.resolveFrom(context),
                        child: imageUrl != null
                            ? Image.network(imageUrl, fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) => loadingProgress == null ? child : const Center(child: CupertinoActivityIndicator()),
                          errorBuilder: (context, error, stackTrace) => Center(child: Icon(CupertinoIcons.exclamationmark_triangle, color: subTextColor)),
                        )
                            : Center(child: Icon(CupertinoIcons.photo, color: subTextColor, size: 30)),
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

class UserGridTabDelegate extends SliverPersistentHeaderDelegate {
  final int postCount;
  final Color bgColor;
  final Color textColor;

  UserGridTabDelegate({this.postCount = 0, required this.bgColor, required this.textColor});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: bgColor,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Divider(height: 1, thickness: 0.5, color: CupertinoColors.separator.resolveFrom(context)),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.circle_grid_3x3, color: textColor, size: 24),
                if (postCount > 0) ...[
                  const SizedBox(width: 6),
                  Text('$postCount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                ]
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