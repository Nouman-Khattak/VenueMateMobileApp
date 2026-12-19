import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:plan_karo_app/core/branding/app_branding.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/providers/favorite_venues_provider.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';
import 'package:plan_karo_app/core/repositories/auth_repository.dart';
import 'package:plan_karo_app/core/repositories/review_repository.dart';
import 'package:plan_karo_app/core/repositories/venue_repository.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';

class DiscoveryScreen extends ConsumerWidget {
  const DiscoveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venuesAsync = ref.watch(venuesProvider);
    final hallsAsync = ref.watch(allHallsProvider);
    final statsAsync = ref.watch(allVenueStatsProvider);
    final favorites = ref.watch(favoriteVenuesProvider);
    final user = ref.watch(authRepositoryProvider).currentUser;
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;

    return PlatformScaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PlatformAppBar(
        title: Text(
          AppBranding.discoveryTitle,
          style: GoogleFonts.bodoniModa(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: venuesAsync.when(
        data: (venues) => hallsAsync.when(
          data: (halls) => statsAsync.when(
            data: (statsByVenue) {
              final shortlist = venues
                  .where((venue) => favorites.contains(venue.id))
                  .toList();

              return ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user != null
                              ? 'Welcome Back,'
                              : 'Explore the finest,',
                          style: GoogleFonts.jost(
                            fontSize: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                        Text(
                          user?.userMetadata?['full_name'] ??
                              user?.email?.split('@')[0] ??
                              AppBranding.guestDiscoveryHeading,
                          style: GoogleFonts.bodoniModa(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: isDark ? Colors.white : primaryColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _DiscoveryStatStrip(
                          venuesCount: venues.length,
                          shortlistCount: shortlist.length,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: PlatformElevatedButton(
                            onPressed: () => context.push('/matchmaker'),
                            material: (context, platform) =>
                                MaterialElevatedButtonData(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: isDark
                                        ? Colors.black
                                        : Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                ),
                            child: const Text('Launch Smart Matchmaker'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (shortlist.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Your Shortlist',
                              style: GoogleFonts.jost(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                          Text(
                            'Saved across sessions',
                            style: GoogleFonts.jost(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        scrollDirection: Axis.horizontal,
                        itemCount: shortlist.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 16),
                        itemBuilder: (context, index) {
                          final venue = shortlist[index];
                          final stats = statsByVenue[venue.id];
                          final hallSummary = _venueHallSummary(
                            halls,
                            venue.id,
                          );

                          return _ShortlistCard(
                            venue: venue,
                            stats: stats,
                            hallSummary: hallSummary,
                            isDark: isDark,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Popular Venues',
                            style: GoogleFonts.jost(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                        Text(
                          'Tap for details before booking',
                          style: GoogleFonts.jost(
                            fontSize: 12,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: venues.length,
                    itemBuilder: (context, index) {
                      final venue = venues[index];
                      return VenueCard(
                        venue: venue,
                        stats: statsByVenue[venue.id],
                        hallSummary: _venueHallSummary(halls, venue.id),
                      );
                    },
                  ),
                ],
              );
            },
            loading: () =>
                const Center(child: PlatformCircularProgressIndicator()),
            error: (err, stack) => _ErrorState(err: err, isDark: isDark),
          ),
          loading: () =>
              const Center(child: PlatformCircularProgressIndicator()),
          error: (err, stack) => _ErrorState(err: err, isDark: isDark),
        ),
        loading: () => const Center(child: PlatformCircularProgressIndicator()),
        error: (err, stack) => _ErrorState(err: err, isDark: isDark),
      ),
    );
  }
}

class VenueCard extends ConsumerWidget {
  const VenueCard({
    super.key,
    required this.venue,
    required this.stats,
    required this.hallSummary,
  });

  final Venue venue;
  final ({double average, int count})? stats;
  final ({int minRent, int maxCapacity, int hallCount})? hallSummary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoriteVenuesProvider);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);
    final isFavorite = favorites.contains(venue.id);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final goldColor = isDark ? AppTheme.darkGoldColor : AppTheme.goldColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return GestureDetector(
      onTap: () => context.push('/venues/${venue.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.transparent
                  : Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: isDark
              ? Border.all(color: Colors.white.withValues(alpha: 0.05))
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                CachedNetworkImage(
                  imageUrl:
                      venue.imageUrl ??
                      'https://images.unsplash.com/photo-1519167758481-83f550bb49b3?auto=format&fit=crop&q=80&w=1200',
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: isDark ? Colors.grey[900] : Colors.grey[200],
                  ),
                  errorWidget: (context, url, error) => Icon(
                    Icons.error,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                Positioned(
                  top: 16,
                  left: 16,
                  child: GestureDetector(
                    onTap: () => ref
                        .read(favoriteVenuesProvider.notifier)
                        .toggle(venue.id),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border,
                        size: 18,
                        color: isFavorite ? Colors.red : primaryColor,
                      ),
                    ),
                  ),
                ),
                if (stats != null && stats!.count > 0)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_rounded, size: 16, color: goldColor),
                          const SizedBox(width: 4),
                          Text(
                            stats!.average.toStringAsFixed(1),
                            style: GoogleFonts.jost(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isDark ? Colors.white : primaryColor,
                            ),
                          ),
                          Text(
                            ' (${stats!.count})',
                            style: GoogleFonts.jost(
                              fontSize: 10,
                              color: Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    venue.name,
                    style: GoogleFonts.bodoniModa(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        context.platformIcons.location,
                        size: 16,
                        color: primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${venue.city ?? "General"}, ${venue.location ?? ""}',
                          style: GoogleFonts.jost(
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hallSummary != null) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PillLabel(
                          text: '${hallSummary!.hallCount} halls',
                          isDark: isDark,
                        ),
                        _PillLabel(
                          text: 'From PKR ${hallSummary!.minRent}',
                          isDark: isDark,
                        ),
                        _PillLabel(
                          text: 'Up to ${hallSummary!.maxCapacity} guests',
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortlistCard extends StatelessWidget {
  const _ShortlistCard({
    required this.venue,
    required this.stats,
    required this.hallSummary,
    required this.isDark,
  });

  final Venue venue;
  final ({double average, int count})? stats;
  final ({int minRent, int maxCapacity, int hallCount})? hallSummary;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;

    return GestureDetector(
      onTap: () => context.push('/venues/${venue.id}'),
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: primaryColor.withValues(alpha: isDark ? 0.25 : 0.12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: CachedNetworkImage(
                imageUrl:
                    venue.imageUrl ??
                    'https://images.unsplash.com/photo-1519167758481-83f550bb49b3?auto=format&fit=crop&q=80&w=1200',
                height: 96,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              venue.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.bodoniModa(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              venue.city ?? 'City not listed',
              style: GoogleFonts.jost(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
            const SizedBox(height: 12),
            _ShortlistMetric(
              label: 'Rating',
              value: stats != null && stats!.count > 0
                  ? '${stats!.average.toStringAsFixed(1)} / 5'
                  : 'New venue',
              isDark: isDark,
            ),
            _ShortlistMetric(
              label: 'Starting rent',
              value: hallSummary != null
                  ? 'PKR ${hallSummary!.minRent}'
                  : 'Ask venue',
              isDark: isDark,
            ),
            _ShortlistMetric(
              label: 'Largest hall',
              value: hallSummary != null
                  ? '${hallSummary!.maxCapacity} guests'
                  : 'Not listed',
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortlistMetric extends StatelessWidget {
  const _ShortlistMetric({
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: GoogleFonts.jost(
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.jost(
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryStatStrip extends StatelessWidget {
  const _DiscoveryStatStrip({
    required this.venuesCount,
    required this.shortlistCount,
    required this.isDark,
  });

  final int venuesCount;
  final int shortlistCount;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _InfoMetricCard(
            label: 'Venues',
            value: '$venuesCount',
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _InfoMetricCard(
            label: 'Shortlisted',
            value: '$shortlistCount',
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _InfoMetricCard extends StatelessWidget {
  const _InfoMetricCard({
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.jost(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.bodoniModa(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _PillLabel extends StatelessWidget {
  const _PillLabel({required this.text, required this.isDark});

  final String text;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: GoogleFonts.jost(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white : AppTheme.primaryColor,
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.err, required this.isDark});

  final Object err;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Error: $err',
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
      ),
    );
  }
}

({int minRent, int maxCapacity, int hallCount})? _venueHallSummary(
  List<Hall> halls,
  String venueId,
) {
  final venueHalls = halls.where((hall) => hall.venueId == venueId).toList();
  if (venueHalls.isEmpty) {
    return null;
  }

  final minRent = venueHalls
      .map((hall) => hall.hallRent)
      .reduce((value, element) => value < element ? value : element);
  final maxCapacity = venueHalls
      .map((hall) => hall.capacity)
      .reduce((value, element) => value > element ? value : element);

  return (
    minRent: minRent,
    maxCapacity: maxCapacity,
    hallCount: venueHalls.length,
  );
}
