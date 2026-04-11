import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../HomeScreen.dart';

class ActivityScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      child: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // --- THE HEADER ---
            SliverPersistentHeader(
              floating: true,
              delegate: CustomHeaderDelegate(title: 'Notifications'),
            ),

            // --- "TODAY" SECTION HEADER ---
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(left: 16, top: 16, bottom: 8),
                child: Text(
                  "Today",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
              ),
            ),

            // --- "TODAY" NOTIFICATIONS LIST ---
            SliverList(
              delegate: SliverChildListDelegate([
                _buildNotificationItem(
                  context: context,
                  username: "zayn_malik",
                  action: "started following you.",
                  time: "2h",
                  avatarUrl: "https://picsum.photos/100?random=1",
                  isFollowType: true,
                  isFollowing: false, // Shows blue "Follow" button
                ),
                _buildNotificationItem(
                  context: context,
                  username: "emma_watson",
                  action: "liked your snap.",
                  time: "4h",
                  avatarUrl: "https://picsum.photos/100?random=2",
                  postUrl: "https://picsum.photos/200?random=10",
                ),
                _buildNotificationItem(
                  context: context,
                  username: "tech_guru",
                  action: "commented: \"This is absolutely stunning! 🔥\"",
                  time: "5h",
                  avatarUrl: "https://picsum.photos/100?random=3",
                  postUrl: "https://picsum.photos/200?random=10",
                ),
              ]),
            ),

            // --- "THIS WEEK" SECTION HEADER ---
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(left: 16, top: 24, bottom: 8),
                child: Text(
                  "This Week",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
              ),
            ),

            // --- "THIS WEEK" NOTIFICATIONS LIST ---
            SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  return _buildNotificationItem(
                    context: context,
                    username: "user_$index",
                    action: "liked your snap.",
                    time: "${index + 1}d",
                    avatarUrl: "https://picsum.photos/100?random=${index + 10}",
                    postUrl: "https://picsum.photos/200?random=${index + 20}",
                  );
                },
                childCount: 15, // Creates a long list of dummy data to test scrolling
              ),
            ),

            // Bottom padding so the last item isn't hidden by the navigation bar
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }

  // 🛠️ THE MASTER NOTIFICATION WIDGET
  // This builds the individual rows. It automatically switches between showing
  // a "Follow" button or a small "Post Thumbnail" based on the data you pass it.
  Widget _buildNotificationItem({
    required BuildContext context,
    required String username,
    required String action,
    required String time,
    required String avatarUrl,
    String? postUrl,
    bool isFollowType = false,
    bool isFollowing = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. User Avatar
          CircleAvatar(
            radius: 22,
            backgroundColor: CupertinoColors.systemGrey5,
            backgroundImage: NetworkImage(avatarUrl),
          ),
          const SizedBox(width: 12),

          // 2. Notification Text (RichText for bold usernames)
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  height: 1.3, // Improves readability for multi-line comments
                ),
                children: [
                  TextSpan(
                    text: username,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: " $action "),
                  TextSpan(
                    text: time,
                    style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),

          // 3. Trailing Action (Follow Button OR Post Image)
          if (isFollowType)
            SizedBox(
              height: 32,
              width: 90, // Fixed width prevents UI jumping
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                color: isFollowing ? CupertinoColors.systemGrey5 : CupertinoColors.activeBlue,
                borderRadius: BorderRadius.circular(8),
                onPressed: () {
                  // TODO: Handle Follow/Unfollow toggle
                },
                child: Text(
                  isFollowing ? "Following" : "Follow",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isFollowing ? Colors.black : Colors.white,
                  ),
                ),
              ),
            )
          else if (postUrl != null)
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: CupertinoColors.systemGrey5,
                borderRadius: BorderRadius.circular(4), // Slight rounding, not fully square
                image: DecorationImage(
                  image: NetworkImage(postUrl),
                  fit: BoxFit.cover,
                ),
              ),
            ),
        ],
      ),
    );
  }
}