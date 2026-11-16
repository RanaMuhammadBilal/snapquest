import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Screens/SubTabs/SettingsScreen.dart';
import 'package:snap_quest/Screens/Tabs/ProfileScreen.dart';
import 'package:snap_quest/Screens/Tabs/SnapScreen.dart';
import 'package:snap_quest/uiHelper.dart';
import '../../Provider/NotificationProvider.dart';
import '../../Provider/PostProvider.dart';
import '../../Provider/ThemeProvider.dart';
import 'Screens/Tabs/ActivityScreen.dart';
import 'Screens/Tabs/HomeFeed.dart';
import 'Screens/Tabs/SearchScreen.dart';
import 'SupabaseService.dart';

final GlobalKey<HomeScreenState> homeScreenKey = GlobalKey<HomeScreenState>();

class HomeScreen extends StatefulWidget {
  HomeScreen() : super(key: homeScreenKey);
  @override
  State<StatefulWidget> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final CupertinoTabController _controller = CupertinoTabController();
  final ScrollController _homeScrollController = ScrollController();
  DateTime? currentBackPressTime;

  void setIndex(int index) {
    setState(() {
      _controller.index = index;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SupabaseService().setupFCM(context);
      Provider.of<PostProvider>(context, listen: false).fetchFeed(refresh: true);
      Provider.of<NotificationProvider>(context, listen: false).fetchNotifications();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _homeScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SupabaseService().setupFCM(context, isAppResume: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    //  THEME INJECTION
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = CupertinoTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final navBgColor = theme.barBackgroundColor;
    final activeColor = themeProvider.currentThemeType == ThemeModeType.custom
        ? themeProvider.customBottomNavSelectedColor
        : theme.primaryColor;
    final inactiveColor = themeProvider.currentThemeType == ThemeModeType.custom
        ? themeProvider.customBottomNavUnselectedColor
        : CupertinoColors.systemGrey;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      //  DYNAMIC STATUS BAR: Automatically flips battery/wifi icon colors based on theme
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: ScaffoldMessenger(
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
                    backgroundColor: theme.scaffoldBackgroundColor,
                    tabBar: CupertinoTabBar(
                      height: 60,
                      //  APPLIED THEME COLORS
                      backgroundColor: navBgColor,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      iconSize: 28,

                      onTap: (index) {
                        if (index == 2) {
                          Future.delayed(const Duration(seconds: 3), () {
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
      ),
    );
  }
}

class CustomHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final bool isHome;
  final bool isSetting;

  CustomHeaderDelegate({required this.title, this.isHome = false, this.isSetting = false});

  @override
  //  THE FIX: Added 'shrinkOffset' and 'overlapsContent' to the signature
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);

    final bgColor = theme.scaffoldBackgroundColor;
    final textColor = CupertinoColors.label.resolveFrom(context);

    final iconColor = themeProvider.currentThemeType == ThemeModeType.custom
        ? themeProvider.customIconColor
        : theme.primaryColor;

    return Container(
      decoration: BoxDecoration(color: bgColor),
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        children: [
          if (isHome)
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context, rootNavigator: true).push(
                    CupertinoPageRoute(builder: (context) => const SnapScreen()),
                  );
                },
                child: Icon(Icons.camera_alt, color: iconColor, size: 30),
              ),
            ),
          if (isSetting)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context, rootNavigator: true).push(
                    CupertinoPageRoute(builder: (context) => const SettingsScreen()),
                  );
                },
                child: Icon(Icons.settings, color: iconColor, size: 30),
              ),
            ),
          Align(
            alignment: Alignment.center,
            child: Text(
              title,
              style: isHome
                  ? GoogleFonts.abrilFatface(fontSize: 22, color: textColor)
                  : GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: textColor),
            ),
          ),
          if (isHome)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () {
                  homeScreenKey.currentState!.setIndex(3);
                },
                child: Icon(Icons.account_circle, color: iconColor, size: 30),
              ),
            ),
        ],
      ),
    );
  }

  @override double get maxExtent => 60;
  @override double get minExtent => 60;

  @override
  bool shouldRebuild(covariant CustomHeaderDelegate oldDelegate) => true;
}