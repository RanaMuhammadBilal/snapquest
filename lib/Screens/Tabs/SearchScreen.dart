import 'package:flutter/cupertino.dart';

import '../../HomeScreen.dart';

class SearchScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPersistentHeader(
              floating: true,
              delegate: CustomHeaderDelegate(title: 'Explore'),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CupertinoSearchTextField(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}