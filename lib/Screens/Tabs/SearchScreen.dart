import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

  // 🛠️ Wait 500ms before hitting Supabase to save database reads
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

            // --- 1. SEARCH BAR ---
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

            // --- 2. LOADING SPINNER ---
            if (provider.isLoading)
              const SliverFillRemaining(
                child: Center(child: CupertinoActivityIndicator()),
              )

            // --- 3. LIVE SEARCH RESULTS ---
            else if (isSearching)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final user = provider.searchResults[index];
                    return UserSearchTile(
                      user: user,
                      isRecent: false,
                      onTap: () {
                        // 🛠️ Save to history when clicked!
                        provider.addRecentSearch(user);
                        // TODO: Navigate to User Profile
                        print("Navigate to profile of ${user['username']}");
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

            // --- 4. RECENT SEARCHES (WHEN INPUT IS EMPTY) ---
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
                          print("Navigate to profile of ${user['username']}");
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

              // --- 5. EMPTY STATE ---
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
// 🛠️ INSTAGRAM-STYLE USER TILE WIDGET
// ============================================================================
class UserSearchTile extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final avatarUrl = user['avatar_url'];
    final username = user['username'] ?? 'user';
    final name = user['name'] ?? '';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          children: [
            // --- AVATAR ---
            CircleAvatar(
              radius: 24,
              backgroundColor: CupertinoColors.systemGrey5,
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
              child: avatarUrl == null ? const Icon(CupertinoIcons.person, color: Colors.grey) : null,
            ),
            const SizedBox(width: 12),

            // --- TEXT ---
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

            // --- TRAILING BUTTON (Follow or Remove) ---
            if (isRecent)
              GestureDetector(
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(CupertinoIcons.clear, color: CupertinoColors.systemGrey, size: 20),
                ),
              )
            else
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                minSize: 32,
                color: CupertinoColors.activeBlue,
                onPressed: () {
                  // TODO: Implement Follow Logic here
                },
                child: const Text("Follow", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
          ],
        ),
      ),
    );
  }
}