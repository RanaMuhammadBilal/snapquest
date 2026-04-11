import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../HomeScreen.dart';

class ActivityScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPersistentHeader(
              floating: true,
              delegate: CustomHeaderDelegate(title: 'Notifications'),
            ),
             SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for(int i =1; i <100; i++)
                        Container(child: Text('Notifications $i'),)
                    ],
                  ),
                )
              ),
            ),
          ],
        ),
      ),
    );
  }
}