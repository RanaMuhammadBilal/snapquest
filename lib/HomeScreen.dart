import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';

import 'package:snap_quest/Screens/Tabs/ProfileScreen.dart';
import 'package:snap_quest/Screens/Tabs/SnapScreen.dart';
import 'package:snap_quest/uiHelper.dart';
import '../../Provider/NotificationProvider.dart';
import 'Screens/Tabs/ActivityScreen.dart';
import 'Screens/Tabs/HomeFeed.dart';
import 'Screens/Tabs/SearchScreen.dart';

final GlobalKey<HomeScreenState> homeScreenKey = GlobalKey<HomeScreenState>();

class HomeScreen extends StatefulWidget {
  HomeScreen() : super(key: homeScreenKey);
  @override
  State<StatefulWidget> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final CupertinoTabController _controller = CupertinoTabController();
  final ScrollController _homeScrollController = ScrollController();
  DateTime? currentBackPressTime;

  void setIndex(int index) {
    setState(() {
      _controller.index = index;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _homeScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.dark,
        statusBarColor: Colors.transparent,
      ),
    );
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      child: Scaffold(
        body: Builder(
            builder: (innerContext) {
              return PopScope(
                canPop: false,
                onPopInvokedWithResult: (bool didPop, dynamic) {
                  if (didPop) return;

                  if (_controller.index != 0) {
                    setIndex(0);
                    return;
                  }

                  if (_homeScrollController.hasClients && _homeScrollController.offset > 0) {
                    _homeScrollController.animateTo(
                      0.0,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                    );
                    return;
                  }

                  DateTime now = DateTime.now();
                  if (currentBackPressTime == null || now.difference(currentBackPressTime!) > const Duration(seconds: 2)) {
                    currentBackPressTime = now;
                    UiHelper().showCustomSnackBar(innerContext, "Tap back again to leave SnapQuest");
                  } else {
                    SystemNavigator.pop();
                  }
                },

                child: CupertinoTabScaffold(
                  controller: _controller,
                  tabBar: CupertinoTabBar(
                    height: 60,
                    activeColor: CupertinoColors.black,
                    inactiveColor: CupertinoColors.systemGrey,
                    iconSize: 28,

                    // 🛠️ THE FIX: This triggers EVERY TIME they click a tab
                    onTap: (index) {
                      // If they click the Activity Tab (Index 2), mark everything as read instantly!
                      if (index == 2) {
                        Future.delayed(const Duration(seconds: 3), () {
                          // We check if the widget is still mounted to prevent errors
                          // if the user closes the app or logs out within those 3 seconds.
                          if (mounted) {
                            Provider.of<NotificationProvider>(innerContext, listen: false).markAllAsRead();
                          }
                        });
                      }
                    },

                    items: [
                      const BottomNavigationBarItem(icon: Icon(Iconsax.home_1_copy), activeIcon: Icon(Iconsax.home), label: 'Home'),
                      const BottomNavigationBarItem(icon: Icon(Iconsax.search_normal_1_copy), activeIcon: Icon(Iconsax.search_normal_1), label: 'Search'),

                      // THE BADGED ACTIVITY ICON
                      BottomNavigationBarItem(
                        icon: Consumer<NotificationProvider>(
                          builder: (context, notifProvider, child) {
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                const Icon(Iconsax.notification_copy),
                                if (notifProvider.unreadCount > 0)
                                  Positioned(
                                    right: -4,
                                    top: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: CupertinoColors.destructiveRed,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        notifProvider.unreadCount > 9 ? '9+' : '${notifProvider.unreadCount}',
                                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        activeIcon: const Icon(Iconsax.notification),
                        label: 'Activity',
                      ),

                      const BottomNavigationBarItem(icon: Icon(Iconsax.personalcard_copy), activeIcon: Icon(Iconsax.personalcard), label: 'Profile'),
                    ],
                  ),
                  tabBuilder: (context, index) {
                    switch (index) {
                      case 0:
                        return CupertinoTabView(builder: (context) => HomeFeedTab(scrollController: _homeScrollController));
                      case 1:
                        return CupertinoTabView(builder: (context) =>  SearchScreen());
                      case 2:
                        return CupertinoTabView(builder: (context) => ActivityScreen());
                      case 3:
                        return CupertinoTabView(builder: (context) => ProfileScreen());
                      default:
                        return CupertinoTabView(builder: (context) => HomeFeedTab(scrollController: _homeScrollController));
                    }
                  },
                ),
              );
            }
        ),
      ),
    );
  }
}

class CustomHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final bool isHome;

  CustomHeaderDelegate({required this.title, this.isHome = false});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: const BoxDecoration(
        color: CupertinoColors.systemBackground,
      ),
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        children: [
          if (isHome)
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(onTap: (){
                Navigator.of(context, rootNavigator: true).push( PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) => const SnapScreen(),
                  transitionsBuilder: (context, animation, secondaryAnimation, child) {
                    const begin = Offset(-1.0, 0.0);
                    const end = Offset.zero;
                    const curve = Curves.easeInOut;
                    var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                    return SlideTransition(position: animation.drive(tween), child: child);
                  },
                ));
              } ,child: const Icon(Icons.camera_alt, color: Colors.black, size: 30)),
            ),
          Align(
            alignment: Alignment.center,
            child: Text(
              title,
              style: isHome
                  ? GoogleFonts.abrilFatface(fontSize: 22, )
                  : GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          if (isHome)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(onTap: (){
                homeScreenKey.currentState!.setIndex(3);
              } ,child: const Icon(Icons.account_circle, color: Colors.black, size: 30)),
            ),
        ],
      ),
    );
  }

  @override double get maxExtent => 60;
  @override double get minExtent => 60;
  @override bool shouldRebuild(covariant CustomHeaderDelegate oldDelegate) => title != oldDelegate.title;
}