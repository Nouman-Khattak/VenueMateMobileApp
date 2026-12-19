import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:plan_karo_app/features/discovery/presentation/discovery_screen.dart';
import 'package:plan_karo_app/features/discovery/presentation/explore_screen.dart';
import 'package:plan_karo_app/features/profile/presentation/profile_screen.dart';
import 'package:plan_karo_app/features/bookings/presentation/my_bookings_screen.dart';
import 'package:plan_karo_app/core/providers/navigation_provider.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';

class MainLayoutScreen extends ConsumerWidget {
  const MainLayoutScreen({super.key});

  final List<Widget> _pages = const [
    DiscoveryScreen(),
    ExploreScreen(),
    MyBookingsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(mainTabIndexProvider);
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark || 
                 (themeMode == ThemeMode.system && MediaQuery.of(context).platformBrightness == Brightness.dark);
    
    final primaryColor = isDark ? AppTheme.darkPrimaryColor : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    
    return PlatformScaffold(
      body: _pages[currentIndex],
      bottomNavBar: PlatformNavBar(
        currentIndex: currentIndex,
        itemChanged: (index) => ref.read(mainTabIndexProvider.notifier).setIndex(index),
        items: [
          BottomNavigationBarItem(
            icon: Icon(PlatformIcons(context).home),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.search_rounded),
            label: 'Explore',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_rounded),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(PlatformIcons(context).person),
            label: 'Profile',
          ),
        ],
        material: (context, platform) => MaterialNavBarData(
          type: BottomNavigationBarType.fixed,
          selectedItemColor: primaryColor,
          unselectedItemColor: Colors.grey,
          backgroundColor: surfaceColor,
          elevation: 8,
        ),
        cupertino: (context, platform) => CupertinoTabBarData(
          activeColor: primaryColor,
          inactiveColor: Colors.grey,
          backgroundColor: surfaceColor.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}
