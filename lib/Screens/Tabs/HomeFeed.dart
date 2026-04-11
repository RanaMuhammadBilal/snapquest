import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../uiHelper.dart';
import '../../HomeScreen.dart';

class HomeFeedTab extends StatelessWidget {
  // 🛠 4. Accept the controller via constructor
  final ScrollController scrollController;

  HomeFeedTab({required this.scrollController});

  Future<void> _handleRefresh() async {
    return await Future.delayed(const Duration(seconds: 2));
  }

  @override
  Widget build(BuildContext context) {
    final helper = UiHelper();

    return CupertinoPageScaffold(
      child: SafeArea(
        child: NestedScrollView(
          // 🛠️ 5. Attach the controller here so PopScope can move it!
            controller: scrollController,
            headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
              return [
                SliverPersistentHeader(
                  floating: true,
                  delegate: CustomHeaderDelegate(title: 'SnapQuest', isHome: true,),
                ),
              ];
            },
            body: RefreshIndicator(
                onRefresh: _handleRefresh,
                color: Colors.white,
                backgroundColor: Colors.black,
                // 🛠️ 2. The "Instagram Pull" Distance
                // Default is 40. Setting this to 80-100 forces a much longer,
                // more deliberate drag from the user before it locks in and spins.
                strokeWidth: 2.0,

                child: ScrollConfiguration(
                  behavior: const ScrollBehavior().copyWith(overscroll: false),
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: EdgeInsets.zero,
                    itemCount: 15,
                    itemBuilder: (context, i) => helper.buildPostCard(i),
                  ),
                )
            )
        ),
      ),
    );
  }
}