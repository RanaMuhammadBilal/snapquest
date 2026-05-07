import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Provider/SearchProvider.dart';
import '../../HomeScreen.dart';
import '../SubTabs/UserProfileScreen.dart';

class SearchScreen extends StatefulWidget {
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    final provider = Provider.of<SearchProvider>(context, listen: false);

    if (query.trim().isEmpty) {
      provider.clearSearch();
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 500), () {
      provider.searchUsers(query.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SearchProvider>(context);
    final isSearching = _searchController.text.trim().isNotEmpty;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      child: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPersistentHeader(
              floating: true,
              delegate: CustomHeaderDelegate(title: 'Explore'),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: CupertinoSearchTextField(
                  controller: _searchController,
                  placeholder: "Search",
                  onChanged: _onSearchChanged,
                  onSuffixTap: () {
                    _searchController.clear();
                    provider.clearSearch();
                  },
                ),
              ),
            ),

            if (provider.isLoading)
              const SliverFillRemaining(
                child: Center(child: CupertinoActivityIndicator()),
              )
            else if (isSearching)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final user = provider.searchResults[index];
                    return UserSearchTile(
                      user: user,
                      isRecent: false,
                      onTap: () {
                        provider.addRecentSearch(user);
                        FocusManager.instance.primaryFocus?.unfocus();
                        Navigator.push(
                          context,
                          CupertinoPageRoute(
                            builder: (context) => UserProfileScreen(user: user),
                          ),
                        );
                      },
                    );
                  },
                  childCount: provider.searchResults.length,
                ),
              )
            else if (provider.recentSearches.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Recent", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black)),
                        GestureDetector(
                          onTap: () => provider.clearAllRecents(),
                          child: const Text("Clear all", style: TextStyle(color: CupertinoColors.activeBlue, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final user = provider.recentSearches[index];
                      return UserSearchTile(
                        user: user,
                        isRecent: true,
                        onTap: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          Navigator.push(
                            context,
                            CupertinoPageRoute(
                              builder: (context) => UserProfileScreen(user: user),
                            ),
                          );
                        },
                        onRemove: () {
                          provider.removeRecentSearch(user['id']);
                        },
                      );
                    },
                    childCount: provider.recentSearches.length,
                  ),
                ),
              ]
              else
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text("No recent searches.", style: TextStyle(color: CupertinoColors.systemGrey)),
                  ),
                )
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 🛠️ SMART USER TILE (Stateful to handle Toggle logic)
// ============================================================================
class UserSearchTile extends StatefulWidget {
  final Map<String, dynamic> user;
  final bool isRecent;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  const UserSearchTile({
    super.key,
    required this.user,
    required this.isRecent,
    required this.onTap,
    this.onRemove,
  });

  @override
  State<UserSearchTile> createState() => _UserSearchTileState();
}

class _UserSearchTileState extends State<UserSearchTile> {
  bool _isFollowing = false;
  bool _isLoadingStatus = true;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    // Don't check follow status for the "Recent" list to save API calls,
    // or keep it if you want real-time status in history too.
    _checkFollowStatus();
  }

  // 🛠️ Check if we already follow this user
  Future<void> _checkFollowStatus() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final targetUserId = widget.user['id'];

    if (currentUserId == null || targetUserId == null || currentUserId == targetUserId) {
      if (mounted) setState(() => _isLoadingStatus = false);
      return;
    }

    try {
      final response = await Supabase.instance.client
          .from('follows')
          .select('id')
          .eq('follower_id', currentUserId)
          .eq('following_id', targetUserId)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _isFollowing = response != null;
          _isLoadingStatus = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStatus = false);
    }
  }

  // 🛠️ Toggle Follow/Unfollow
  Future<void> _toggleFollow() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final targetUserId = widget.user['id'];

    if (currentUserId == null || targetUserId == null) return;

    setState(() => _isActionLoading = true);

    try {
      if (_isFollowing) {
        await Supabase.instance.client.from('follows').delete()
            .eq('follower_id', currentUserId)
            .eq('following_id', targetUserId);
        if (mounted) setState(() => _isFollowing = false);
      } else {
        await Supabase.instance.client.from('follows').insert({
          'follower_id': currentUserId,
          'following_id': targetUserId,
        });
        if (mounted) setState(() => _isFollowing = true);
      }
    } catch (e) {
      debugPrint("Follow error: $e");
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = widget.user['avatar_url'];
    final username = widget.user['username'] ?? 'user';
    final name = widget.user['name'] ?? '';
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final bool isMe = currentUserId == widget.user['id'];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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

            if (widget.isRecent)
              GestureDetector(
                onTap: widget.onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(CupertinoIcons.clear, color: CupertinoColors.systemGrey, size: 20),
                ),
              )
            else if (!isMe) // 🛠️ Don't show follow button on your own profile in search
              SizedBox(
                height: 32,
                width: 100,
                child: _isLoadingStatus
                    ? const Center(child: CupertinoActivityIndicator(radius: 8))
                    : CupertinoButton(
                  padding: EdgeInsets.zero,
                  color: _isFollowing ? CupertinoColors.systemGrey5 : CupertinoColors.activeBlue,
                  borderRadius: BorderRadius.circular(8),
                  onPressed: _isActionLoading ? null : _toggleFollow,
                  child: _isActionLoading
                      ? const CupertinoActivityIndicator(radius: 7)
                      : Text(
                    _isFollowing ? "Following" : "Follow",
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _isFollowing ? Colors.black : Colors.white
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}