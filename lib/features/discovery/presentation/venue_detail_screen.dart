import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/providers/favorite_venues_provider.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';
import 'package:plan_karo_app/core/repositories/review_repository.dart';
import 'package:plan_karo_app/core/repositories/venue_repository.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';

class VenueDetailScreen extends ConsumerWidget {
  const VenueDetailScreen({super.key, required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venuesAsync = ref.watch(venuesProvider);
    final hallsAsync = ref.watch(venueHallsProvider(venueId));
    final reviewsAsync = ref.watch(venueReviewsProvider(venueId));
    final statsAsync = ref.watch(venueStatsProvider(venueId));
    final favorites = ref.watch(favoriteVenuesProvider);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return venuesAsync.when(
      data: (venues) {
        final venue = venues.where((item) => item.id == venueId).firstOrNull;
        if (venue == null) {
          return const Scaffold(body: Center(child: Text('Venue not found.')));
        }

        final isFavorite = favorites.contains(venueId);
        final primaryColor = isDark
            ? AppTheme.darkPrimaryColor
            : AppTheme.primaryColor;

        return PlatformScaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: PlatformAppBar(
            title: Text(
              venue.name,
              style: GoogleFonts.bodoniModa(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).appBarTheme.foregroundColor,
              ),
            ),
            trailingActions: [
              IconButton(
                onPressed: () =>
                    ref.read(favoriteVenuesProvider.notifier).toggle(venue.id),
                icon: Icon(
                  isFavorite ? Icons.favorite_rounded : Icons.favorite_border,
                  color: isFavorite ? Colors.red : primaryColor,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: CachedNetworkImage(
                  imageUrl:
                      venue.imageUrl ??
                      'https://images.unsplash.com/photo-1519167758481-83f550bb49b3?auto=format&fit=crop&q=80&w=1200',
                  height: 220,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 20),
              statsAsync.when(
                data: (stats) => Row(
                  children: [
                    Icon(Icons.star_rounded, color: AppTheme.goldColor),
                    const SizedBox(width: 6),
                    Text(
                      stats.count > 0
                          ? '${stats.average.toStringAsFixed(1)} (${stats.count} reviews)'
                          : 'New venue',
                      style: GoogleFonts.jost(
                        color: isDark ? Colors.white : Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                loading: () => const SizedBox.shrink(),
                error: (error, stack) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 12),
              Text(
                venue.city ?? 'Venue',
                style: GoogleFonts.jost(
                  color: primaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                venue.description ??
                    'Discover halls, pricing, and facilities before booking.',
                style: TextStyle(
                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                  height: 1.5,
                ),
              ),
              if ((venue.location ?? '').isNotEmpty) ...[
                const SizedBox(height: 16),
                _InfoCard(
                  title: 'Location',
                  body: venue.location!,
                  isDark: isDark,
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Available Halls',
                style: GoogleFonts.jost(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 12),
              hallsAsync.when(
                data: (halls) => Column(
                  children: halls.map((hall) {
                    final galleryImages = [
                      if (hall.imageUrl != null) hall.imageUrl!,
                      ...hall.gallery,
                    ];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _HallCard(
                        hall: hall,
                        galleryImages: galleryImages,
                        isDark: isDark,
                      ),
                    );
                  }).toList(),
                ),
                loading: () =>
                    const Center(child: PlatformCircularProgressIndicator()),
                error: (error, stack) => Text('Error: $error'),
              ),
              const SizedBox(height: 20),
              reviewsAsync.when(
                data: (reviews) => reviews.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Review Snippets',
                            style: GoogleFonts.jost(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...reviews
                              .take(3)
                              .map(
                                (review) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _InfoCard(
                                    title:
                                        '${review.rating}/5 • ${review.tags.join(', ')}',
                                    body: review.comment ?? 'Verified review.',
                                    isDark: isDark,
                                  ),
                                ),
                              ),
                        ],
                      ),
                loading: () => const SizedBox.shrink(),
                error: (error, stack) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: PlatformElevatedButton(
                  onPressed: () => context.push('/book/$venueId'),
                  material: (context, platform) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                  child: const Text('Continue to Booking'),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: PlatformCircularProgressIndicator()),
      ),
      error: (error, stack) =>
          Scaffold(body: Center(child: Text('Error: $error'))),
    );
  }
}

class _HallCard extends StatelessWidget {
  const _HallCard({
    required this.hall,
    required this.galleryImages,
    required this.isDark,
  });

  final Hall hall;
  final List<String> galleryImages;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey[100]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hall.name,
            style: GoogleFonts.bodoniModa(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              Text('Capacity: ${hall.capacity}'),
              Text('Hall rent: PKR ${hall.hallRent}'),
              if ((hall.location ?? '').isNotEmpty) Text(hall.location!),
            ],
          ),
          if (galleryImages.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: galleryImages.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: CachedNetworkImage(
                    imageUrl: galleryImages[index],
                    width: 120,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ],
          if (hall.facilities.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: hall.facilities
                  .map(
                    (facility) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.goldColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        facility,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.body,
    required this.isDark,
  });

  final String title;
  final String body;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.jost(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
}
