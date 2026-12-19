import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:plan_karo_app/core/repositories/auth_repository.dart';
import 'package:plan_karo_app/core/providers/navigation_provider.dart';
import 'package:plan_karo_app/features/auth/providers/auth_controller.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authRepositoryProvider).currentUser;
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final goldColor = isDark ? AppTheme.darkGoldColor : AppTheme.goldColor;
    final surfaceColor =
        Theme.of(context).cardTheme.color ??
        (isDark ? AppTheme.surfaceDark : Colors.white);

    if (user == null) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).scaffoldBackgroundColor,
              isDark ? Colors.black : const Color(0xFFF9FAFB),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  size: 64,
                  color: goldColor,
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'The Hub Awaits',
                style: GoogleFonts.bodoniModa(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: primaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Join our community of event masters and unlock exclusive access to the world\'s finest venues.',
                style: GoogleFonts.jost(
                  fontSize: 16,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 56),
              SizedBox(
                width: double.infinity,
                child: PlatformElevatedButton(
                  onPressed: () => context.push('/login'),
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 8,
                      shadowColor: primaryColor.withValues(alpha: 0.4),
                    ),
                  ),
                  cupertino: (_, _) => CupertinoElevatedButtonData(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  child: Text(
                    'Unlock My Access',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final fullName =
        user.userMetadata?['full_name'] ??
        user.email?.split('@')[0] ??
        'Elite Guest';

    return PlatformScaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PlatformAppBar(
        title: Text(
          'My Hub',
          style: GoogleFonts.bodoniModa(
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              color: surfaceColor,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: goldColor.withValues(alpha: 0.2),
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: primaryColor,
                          child: Text(
                            fullName[0].toUpperCase(),
                            style: GoogleFonts.bodoniModa(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: goldColor,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: goldColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    fullName,
                    style: GoogleFonts.bodoniModa(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : primaryColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: goldColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'ELITE MEMBER',
                      style: GoogleFonts.jost(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: goldColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel('MANAGEMENT'),
                  _buildActionItem(
                    context,
                    icon: Icons.calendar_today_rounded,
                    title: 'My Bookings',
                    subtitle: 'Manage your current and past events',
                    onTap: () {
                      ref.read(mainTabIndexProvider.notifier).setIndex(2);
                      context.go('/');
                    },
                    isDark: isDark,
                  ),
                  _buildActionItem(
                    context,
                    icon: Icons.notifications_active_outlined,
                    title: 'Notifications',
                    subtitle: 'Updates on your event status',
                    onTap: () => context.push('/notifications'),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 24),
                  _buildSectionLabel('APPEARANCE'),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _ThemeOption(
                              label: 'Light',
                              icon: Icons.light_mode_outlined,
                              mode: ThemeMode.light,
                              isSelected: themeMode == ThemeMode.light,
                              onSelected: () => ref
                                  .read(themeProvider.notifier)
                                  .setTheme(ThemeMode.light),
                              primaryColor: primaryColor,
                              isDark: isDark,
                            ),
                            _ThemeOption(
                              label: 'Dark',
                              icon: Icons.dark_mode_outlined,
                              mode: ThemeMode.dark,
                              isSelected: themeMode == ThemeMode.dark,
                              onSelected: () => ref
                                  .read(themeProvider.notifier)
                                  .setTheme(ThemeMode.dark),
                              primaryColor: primaryColor,
                              isDark: isDark,
                            ),
                            _ThemeOption(
                              label: 'System',
                              icon: Icons.settings_brightness_outlined,
                              mode: ThemeMode.system,
                              isSelected: themeMode == ThemeMode.system,
                              onSelected: () => ref
                                  .read(themeProvider.notifier)
                                  .setTheme(ThemeMode.system),
                              primaryColor: primaryColor,
                              isDark: isDark,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionLabel('SETTINGS'),
                  _buildActionItem(
                    context,
                    icon: Icons.person_outline_rounded,
                    title: 'Personal Information',
                    subtitle: 'Update your display name and email',
                    onTap: () {},
                    isDark: isDark,
                  ),
                  _buildActionItem(
                    context,
                    icon: Icons.security_outlined,
                    title: 'Security',
                    subtitle: 'Password and authentication',
                    onTap: () {},
                    isDark: isDark,
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    child: PlatformElevatedButton(
                      onPressed: () async {
                        await ref
                            .read(authControllerProvider.notifier)
                            .logout();
                        if (context.mounted) context.go('/');
                      },
                      material: (_, _) => MaterialElevatedButtonData(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: surfaceColor,
                          foregroundColor: Colors.red,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: Colors.red.withValues(alpha: 0.1),
                            ),
                          ),
                        ),
                      ),
                      cupertino: (_, _) => CupertinoElevatedButtonData(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        'Sign Out',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        label,
        style: GoogleFonts.jost(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.grey[500],
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _buildActionItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final surfaceColor =
        Theme.of(context).cardTheme.color ??
        (isDark ? AppTheme.surfaceDark : Colors.white);
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: primaryColor, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.jost(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1F2937),
                        ),
                      ),
                      Text(
                        subtitle,
                        style: GoogleFonts.jost(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final ThemeMode mode;
  final bool isSelected;
  final VoidCallback onSelected;
  final Color primaryColor;
  final bool isDark;

  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.mode,
    required this.isSelected,
    required this.onSelected,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelected,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? primaryColor : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? primaryColor
                    : Colors.grey.withValues(alpha: 0.2),
              ),
            ),
            child: Icon(
              icon,
              color: isSelected
                  ? (isDark ? Colors.black : Colors.white)
                  : Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.jost(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? primaryColor : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
