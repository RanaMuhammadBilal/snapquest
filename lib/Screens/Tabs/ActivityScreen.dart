import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Provider/NotificationProvider.dart';
import '../../Provider/ThemeProvider.dart'; // 🛠️ Import ThemeProvider
import '../../HomeScreen.dart';
import '../SubTabs/UserProfileScreen.dart';
import 'ProfileScreen.dart';

class ActivityScreen extends StatefulWidget {
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<NotificationProvider>(context);
    final theme = CupertinoTheme.of(context); // 🎨 Get Theme
    final textColor = CupertinoColors.label.resolveFrom(context);

    final now = DateTime.now();
    final List<dynamic> today = [];
    final List<dynamic> thisWeek = [];
    final List<dynamic> earlier = [];

    for (var n in provider.notifications) {
      final date = DateTime.parse(n['created_at']).toLocal();
      final difference = now.difference(date);

      if (difference.inDays == 0 && now.day == date.day) {
        today.add(n);
      } else if (difference.inDays <= 7) {
        thisWeek.add(n);
      } else {
        earlier.add(n);
      }
    }

    return CupertinoPageScaffold(
      backgroundColor: theme.scaffoldBackgroundColor, // 🎨 Themed BG
      child: SafeArea(
        child: RefreshIndicator(
          color: Colors.white,
          backgroundColor: theme.primaryColor, // 🎨 Matches Primary Color
          onRefresh: () async {
            await provider.fetchNotifications();
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverPersistentHeader(
                floating: true,
                delegate: CustomHeaderDelegate(title: 'Notifications'),
              ),

              if (provider.isLoading)
                const SliverFillRemaining(
                  child: Center(child: CupertinoActivityIndicator()),
                )
              else if (provider.notifications.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Text(
                        "No new notifications.",
                        style: TextStyle(color: CupertinoColors.systemGrey.resolveFrom(context))
                    ),
                  ),
                )
              else ...[
                  if (today.isNotEmpty) ...[
                    _buildSectionHeader("Today", textColor),
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                            (context, index) => NotificationTile(notification: today[index]),
                        childCount: today.length,
                      ),
                    ),
                  ],

                  if (thisWeek.isNotEmpty) ...[
                    _buildSectionHeader("This Week", textColor),
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                            (context, index) => NotificationTile(notification: thisWeek[index]),
                        childCount: thisWeek.length,
                      ),
                    ),
                  ],

                  if (earlier.isNotEmpty) ...[
                    _buildSectionHeader("Earlier", textColor),
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                            (context, index) => NotificationTile(notification: earlier[index]),
                        childCount: earlier.length,
                      ),
                    ),
                  ],
                ],

              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color textColor) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(left: 16, top: 24, bottom: 8),
        child: Text(
          title,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
        ),
      ),
    );
  }
}

class NotificationTile extends StatefulWidget {
  final Map<String, dynamic> notification;

  const NotificationTile({Key? key, required this.notification}) : super(key: key);

  @override
  State<NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<NotificationTile> {
  bool _isFollowing = false;
  bool _isLoadingFollow = true;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.notification['type'] == 'follow') {
      _checkIfFollowingBack();
    } else {
      _isLoadingFollow = false;
    }
  }

  Future<void> _checkIfFollowingBack() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final actorId = widget.notification['actor_id'];

    if (currentUserId == null || actorId == null) return;

    try {
      final response = await Supabase.instance.client
          .from('follows')
          .select('id')
          .eq('follower_id', currentUserId)
          .eq('following_id', actorId)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _isFollowing = response != null;
          _isLoadingFollow = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingFollow = false);
    }
  }

  Future<void> _toggleFollow() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final actorId = widget.notification['actor_id'];

    if (currentUserId == null || actorId == null) return;

    setState(() => _isActionLoading = true);

    try {
      if (_isFollowing) {
        await Supabase.instance.client.from('follows').delete()
            .eq('follower_id', currentUserId)
            .eq('following_id', actorId);
        setState(() => _isFollowing = false);
      } else {
        await Supabase.instance.client.from('follows').insert({
          'follower_id': currentUserId,
          'following_id': actorId,
        });
        setState(() => _isFollowing = true);
      }
    } catch (e) {
      debugPrint("Error toggling follow: $e");
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _navigateToPost(String postId) async {
    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (context) => const Center(child: CupertinoActivityIndicator(radius: 15)),
    );

    try {
      final currentUserId = Supabase.instance.client.auth.currentUser?.id;

      final Map<String, dynamic> post = await Supabase.instance.client
          .from('posts')
          .select('*, profiles(*)')
          .eq('id', postId)
          .single();

      final likeRes = await Supabase.instance.client
          .from('post_likes')
          .select('id')
          .eq('post_id', postId)
          .eq('user_id', currentUserId!)
          .maybeSingle();

      final followRes = await Supabase.instance.client
          .from('follows')
          .select('id')
          .eq('follower_id', currentUserId)
          .eq('following_id', post['user_id'])
          .maybeSingle();

      post['is_me'] = currentUserId == post['user_id'];
      post['has_liked'] = likeRes != null;
      post['is_following'] = followRes != null;

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (mounted) {
        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => SinglePostScreen(post: post),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error fetching single post: $e");
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  void _showDeleteOptions() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Notification Options'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context);
              Provider.of<NotificationProvider>(context, listen: false)
                  .deleteNotification(widget.notification['id']);
            },
            child: const Text('Delete Notification'),
          )
        ],
        cancelButton: CupertinoActionSheetAction(
          child: const Text('Cancel'),
          onPressed: () => Navigator.pop(context),
        ),
      ),
    );
  }

  String _formatTimeAgo(String? timestamp) {
    if (timestamp == null) return '';
    final date = DateTime.parse(timestamp).toLocal();
    final difference = DateTime.now().difference(date);

    if (difference.inSeconds < 60) return '${difference.inSeconds}s';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    if (difference.inDays < 7) return '${difference.inDays}d';
    return '${(difference.inDays / 7).floor()}w';
  }

  @override
  Widget build(BuildContext context) {
    final actor = widget.notification['actor'] ?? {};
    final username = actor['username'] ?? 'User';
    final avatarUrl = actor['avatar_url'];
    final type = widget.notification['type'];
    final timeAgo = _formatTimeAgo(widget.notification['created_at']);

    // 🎨 Dynamic Theme Colors
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor = CupertinoColors.label.resolveFrom(context);
    final subTextColor = CupertinoColors.secondaryLabel.resolveFrom(context);

    final bool isUnread = widget.notification['is_read'] == false;
    // 🎨 Use Primary color with low opacity for unread highlight
    final backgroundColor = isUnread
        ? theme.primaryColor.withOpacity(0.1)
        : Colors.transparent;

    String actionText = "";
    bool isFollowType = false;

    if (type == 'follow') {
      actionText = "started following you.";
      isFollowType = true;
    } else if (type == 'like') {
      actionText = "liked your snap.";
    } else if (type == 'comment') {
      actionText = "commented on your snap.";
    } else if (type == 'streak_warning_6h') {
      actionText = "⚠️ Only 6 hours left to save your Snap streak!";
    } else if (type == 'streak_warning_3h') {
      actionText = "⏳ 3 hours left! Snap a pic to keep your streak alive.";
    } else if (type == 'streak_warning_1h') {
      actionText = "🚨 1 hour left! Don't lose your streak!";
    } else if (type == 'streak_warning_10m') {
      actionText = "🔥 10 MINUTES LEFT! Hurry up and snap!";
    } else if (type == 'streak_broken') {
      actionText = "🧊 Oh no! Your streak has been broken.";
    }

    return GestureDetector(
      onLongPress: _showDeleteOptions,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
            color: backgroundColor,
            // 🎨 Subtle Divider
            border: Border(
                bottom: BorderSide(
                  color: themeProvider.currentThemeType == ThemeModeType.custom
                      ? themeProvider.customDividerColor
                      : CupertinoColors.separator.resolveFrom(context),
                  width: 0.5,
                )
            )
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final postId = widget.notification['post_id'];
                  if ((type == 'comment' || type == 'like') && postId != null) {
                    _navigateToPost(postId);
                  } else if (actor['id'] != null) {
                    Navigator.push(context, CupertinoPageRoute(builder: (context) => UserProfileScreen(user: actor)));
                  }
                },
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (actor['id'] != null) {
                          Navigator.push(
                            context,
                            CupertinoPageRoute(
                              builder: (context) => UserProfileScreen(user: actor),
                            ),
                          );
                        }
                      },
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
                        backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                        child: avatarUrl == null ? Icon(CupertinoIcons.person, color: subTextColor) : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(fontSize: 14, color: textColor, height: 1.3),
                          children: [
                            TextSpan(text: username, style: const TextStyle(fontWeight: FontWeight.w700)),
                            TextSpan(text: " $actionText "),
                            TextSpan(text: timeAgo, style: TextStyle(color: subTextColor, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 12),

            if (isFollowType)
              SizedBox(
                height: 32,
                width: 105,
                child: _isLoadingFollow
                    ? const Center(child: CupertinoActivityIndicator())
                    : CupertinoButton(
                  padding: EdgeInsets.zero,
                  color: _isFollowing
                      ? CupertinoColors.systemGrey5.resolveFrom(context)
                      : theme.primaryColor, // 🎨 Uses theme primary
                  borderRadius: BorderRadius.circular(8),
                  onPressed: _isActionLoading ? null : _toggleFollow,
                  child: _isActionLoading
                      ? const CupertinoActivityIndicator(radius: 8)
                      : Text(
                    _isFollowing ? "Following" : "Follow",
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _isFollowing ? textColor : Colors.white
                    ),
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }
}