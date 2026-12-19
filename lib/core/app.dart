import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:plan_karo_app/features/booking/presentation/booking_wizard_screen.dart';
import 'package:plan_karo_app/features/auth/presentation/login_screen.dart';
import 'package:plan_karo_app/features/bookings/presentation/booking_chat_screen.dart';
import 'package:plan_karo_app/features/bookings/presentation/booking_detail_screen.dart';
import 'package:plan_karo_app/features/discovery/presentation/smart_matchmaker_screen.dart';
import 'package:plan_karo_app/features/discovery/presentation/venue_detail_screen.dart';
import 'package:plan_karo_app/features/notifications/presentation/notifications_screen.dart';
import 'package:plan_karo_app/features/profile/presentation/profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:plan_karo_app/core/branding/app_branding.dart';
import 'package:plan_karo_app/core/presentation/main_layout_screen.dart';
import 'package:plan_karo_app/core/providers/auth_state_provider.dart';

import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';

final _routerProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(currentSessionProvider);

  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const MainLayoutScreen()),
      GoRoute(
        path: '/book/:venueId',
        builder: (context, state) {
          final venueId = state.pathParameters['venueId']!;
          return BookingWizardScreen(venueId: venueId);
        },
        redirect: (context, state) {
          if (session == null) return '/login';
          return null;
        },
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/venues/:venueId',
        builder: (context, state) {
          final venueId = state.pathParameters['venueId']!;
          return VenueDetailScreen(venueId: venueId);
        },
      ),
      GoRoute(
        path: '/matchmaker',
        builder: (context, state) => const SmartMatchmakerScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
        redirect: (context, state) {
          if (session == null) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/bookings/:bookingId',
        builder: (context, state) {
          final bookingId = state.pathParameters['bookingId']!;
          return BookingDetailScreen(bookingId: bookingId);
        },
        redirect: (context, state) {
          if (session == null) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/bookings/:bookingId/chat',
        builder: (context, state) {
          final bookingId = state.pathParameters['bookingId']!;
          return BookingChatScreen(bookingId: bookingId);
        },
        redirect: (context, state) {
          if (session == null) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
        redirect: (context, state) {
          if (session == null) return '/login';
          return null;
        },
      ),
    ],
  );
});

class PlanKaroApp extends ConsumerWidget {
  const PlanKaroApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    final themeMode = ref.watch(themeProvider);

    return PlatformApp.router(
      title: AppBranding.name,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      material: (context, platform) => MaterialAppRouterData(
        theme: AppTheme.materialLight(),
        darkTheme: AppTheme.materialDark(),
        themeMode: themeMode,
      ),
      cupertino: (context, platform) => CupertinoAppRouterData(
        theme: themeMode == ThemeMode.dark
            ? AppTheme.cupertinoDark()
            : AppTheme.cupertinoLight(),
      ),
    );
  }
}
