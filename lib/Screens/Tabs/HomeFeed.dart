import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../Provider/PostProvider.dart';
import '../../Provider/ThemeProvider.dart'; //  Added ThemeProvider
import '../../uiHelper.dart';
import '../../HomeScreen.dart';

class HomeFeedTab extends StatelessWidget {
  final ScrollController scrollController;

  const HomeFeedTab({super.key, required this.scrollController});

  @override
  Widget build(BuildContext context) {
    //  Theme Injection
    final theme = CupertinoTheme.of(context);
    final provider = Provider.of<PostProvider>(context);

    return CupertinoPageScaffold(
      //  Use theme-specific scaffold background
      backgroundColor: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: NestedScrollView(
          controller: scrollController,
          headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
            return [
              SliverPersistentHeader(
                floating: true,
                delegate: CustomHeaderDelegate(title: 'SnapQuest', isHome: true),
              ),
            ];
          },
          body: RefreshIndicator(
            onRefresh: () async {
              HapticFeedback.lightImpact();
              await provider.refreshFeed();
            },
            //  Adaptive colors for the refresh spinner
            color: Colors.white,
            backgroundColor: theme.primaryColor,
            strokeWidth: 2.5,

            child: ScrollConfiguration(
              behavior: const ScrollBehavior().copyWith(overscroll: false),

              child: provider.isLoading && provider.posts.isEmpty
                  ? ListView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 3,
                      itemBuilder: (context, index) => const PostSkeleton(),
                    )
                  : provider.posts.isEmpty
                  ? ListView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                children: [
                  const SizedBox(height: 150),
                  Center(
                    child: Column(
                      children: [
                        Icon(
                            CupertinoIcons.photo_on_rectangle,
                            size: 50,
                            color: CupertinoColors.systemGrey.resolveFrom(context)
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "No posts yet. Follow some people!",
                          style: TextStyle(
                              color: CupertinoColors.secondaryLabel.resolveFrom(context),
                              fontSize: 16,
                              fontWeight: FontWeight.w500
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
                  : NotificationListener<ScrollNotification>(
                      onNotification: (ScrollNotification scrollInfo) {
                        if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
                          if (!provider.isFetchingMore && provider.hasMore) {
                            provider.fetchFeed();
                          }
                        }
                        return false;
                      },
                      child: ListView.builder(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: EdgeInsets.zero,
                        itemCount: provider.posts.length + (provider.isFetchingMore ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (i == provider.posts.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(child: CupertinoActivityIndicator()),
                            );
                          }
                          return PostCard(post: provider.posts[i]);
                        },
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}