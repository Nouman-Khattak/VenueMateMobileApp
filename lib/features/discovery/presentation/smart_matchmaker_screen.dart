import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';
import 'package:plan_karo_app/core/repositories/review_repository.dart';
import 'package:plan_karo_app/core/repositories/venue_repository.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';

class SmartMatchmakerScreen extends ConsumerStatefulWidget {
  const SmartMatchmakerScreen({super.key});

  @override
  ConsumerState<SmartMatchmakerScreen> createState() =>
      _SmartMatchmakerScreenState();
}

class _SmartMatchmakerScreenState extends ConsumerState<SmartMatchmakerScreen> {
  static const Map<String, int> _eventTypeCapacityGuide = {
    'Wedding': 250,
    'Nikah': 150,
    'Mehndi': 180,
    'Barat': 250,
    'Valima': 250,
    'Birthday': 60,
    'Corporate': 100,
  };

  String? _selectedCity;
  String _selectedEventType = 'Wedding';
  int _guestCount = 250;
  double _budget = 200000;
  DateTime? _preferredDate;

  Future<void> _pickPreferredDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _preferredDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (selected != null) {
      setState(() => _preferredDate = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final venuesAsync = ref.watch(venuesProvider);
    final hallsAsync = ref.watch(allHallsProvider);
    final statsAsync = ref.watch(allVenueStatsProvider);
    final citiesAsync = ref.watch(venueCitiesProvider);
    final fullyBookedAsync = _preferredDate == null
        ? const AsyncValue.data(<String>{})
        : ref.watch(fullyBookedHallsByDateProvider(_preferredDate!));

    return PlatformScaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PlatformAppBar(
        title: Text(
          'Smart Matchmaker',
          style: GoogleFonts.bodoniModa(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
      ),
      body: venuesAsync.when(
        data: (venues) => hallsAsync.when(
          data: (allHalls) => statsAsync.when(
            data: (statsByVenue) => fullyBookedAsync.when(
              data: (fullyBookedHallIds) {
                final recommendations = _buildRecommendations(
                  venues: venues,
                  allHalls: allHalls,
                  statsByVenue: statsByVenue,
                  selectedCity: _selectedCity,
                  selectedEventType: _selectedEventType,
                  guestCount: _guestCount,
                  budget: _budget.round(),
                  preferredDate: _preferredDate,
                  fullyBookedHallIds: fullyBookedHallIds,
                );

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _HeroCard(isDark: isDark, primaryColor: primaryColor),
                    const SizedBox(height: 20),
                    _MatchmakerFormCard(
                      isDark: isDark,
                      primaryColor: primaryColor,
                      citiesAsync: citiesAsync,
                      selectedCity: _selectedCity,
                      selectedEventType: _selectedEventType,
                      guestCount: _guestCount,
                      budget: _budget,
                      preferredDate: _preferredDate,
                      onCityChanged: (city) =>
                          setState(() => _selectedCity = city),
                      onEventTypeChanged: (eventType) =>
                          setState(() => _selectedEventType = eventType),
                      onGuestCountChanged: (delta) {
                        setState(() {
                          _guestCount = math.max(25, _guestCount + delta);
                        });
                      },
                      onBudgetChanged: (value) =>
                          setState(() => _budget = value),
                      onPickDate: _pickPreferredDate,
                      onClearDate: () => setState(() => _preferredDate = null),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Recommended Matches',
                            style: GoogleFonts.jost(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                        Text(
                          '${recommendations.length} ranked options',
                          style: GoogleFonts.jost(
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ranked by capacity fit, budget fit, rating strength, and likely availability.',
                      style: GoogleFonts.jost(
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (recommendations.isEmpty)
                      _EmptyState(isDark: isDark)
                    else
                      ...recommendations.map(
                        (recommendation) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _RecommendationCard(
                            recommendation: recommendation,
                            isDark: isDark,
                          ),
                        ),
                      ),
                  ],
                );
              },
              loading: () =>
                  const Center(child: PlatformCircularProgressIndicator()),
              error: (err, _) => _ErrorState(err: err, isDark: isDark),
            ),
            loading: () =>
                const Center(child: PlatformCircularProgressIndicator()),
            error: (err, _) => _ErrorState(err: err, isDark: isDark),
          ),
          loading: () =>
              const Center(child: PlatformCircularProgressIndicator()),
          error: (err, _) => _ErrorState(err: err, isDark: isDark),
        ),
        loading: () => const Center(child: PlatformCircularProgressIndicator()),
        error: (err, _) => _ErrorState(err: err, isDark: isDark),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.isDark, required this.primaryColor});

  final bool isDark;
  final Color primaryColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: isDark
              ? [AppTheme.surfaceDark, primaryColor.withValues(alpha: 0.28)]
              : [Colors.white, primaryColor.withValues(alpha: 0.12)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Find the best-fit venue faster',
            style: GoogleFonts.bodoniModa(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'This flow scores every venue using real app data, then explains why each recommendation ranks where it does.',
            style: GoogleFonts.jost(
              height: 1.5,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchmakerFormCard extends StatelessWidget {
  const _MatchmakerFormCard({
    required this.isDark,
    required this.primaryColor,
    required this.citiesAsync,
    required this.selectedCity,
    required this.selectedEventType,
    required this.guestCount,
    required this.budget,
    required this.preferredDate,
    required this.onCityChanged,
    required this.onEventTypeChanged,
    required this.onGuestCountChanged,
    required this.onBudgetChanged,
    required this.onPickDate,
    required this.onClearDate,
  });

  final bool isDark;
  final Color primaryColor;
  final AsyncValue<List<String>> citiesAsync;
  final String? selectedCity;
  final String selectedEventType;
  final int guestCount;
  final double budget;
  final DateTime? preferredDate;
  final ValueChanged<String?> onCityChanged;
  final ValueChanged<String> onEventTypeChanged;
  final ValueChanged<int> onGuestCountChanged;
  final ValueChanged<double> onBudgetChanged;
  final VoidCallback onPickDate;
  final VoidCallback onClearDate;

  @override
  Widget build(BuildContext context) {
    final compactCurrency = NumberFormat.compact();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Event Brief',
            style: GoogleFonts.jost(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'City',
            style: GoogleFonts.jost(
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          citiesAsync.when(
            data: (cities) => SizedBox(
              height: 42,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: cities.length + 1,
                itemBuilder: (context, index) {
                  final isAll = index == 0;
                  final city = isAll ? null : cities[index - 1];
                  final isSelected = selectedCity == city;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(isAll ? 'Any city' : city!),
                      selected: isSelected,
                      onSelected: (_) => onCityChanged(city),
                      selectedColor: primaryColor,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? (isDark ? Colors.black : Colors.white)
                            : (isDark ? Colors.white : Colors.black87),
                      ),
                    ),
                  );
                },
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 18),
          Text(
            'Event Type',
            style: GoogleFonts.jost(
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _SmartMatchmakerScreenState._eventTypeCapacityGuide.keys
                .map(
                  (eventType) => ChoiceChip(
                    label: Text(eventType),
                    selected: selectedEventType == eventType,
                    onSelected: (_) => onEventTypeChanged(eventType),
                    selectedColor: primaryColor.withValues(alpha: 0.16),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Guest Count',
                  style: GoogleFonts.jost(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              _AdjustButton(
                icon: Icons.remove,
                onTap: () => onGuestCountChanged(-25),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '$guestCount',
                  style: GoogleFonts.bodoniModa(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              _AdjustButton(
                icon: Icons.add,
                onTap: () => onGuestCountChanged(25),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Budget',
            style: GoogleFonts.jost(
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Up to PKR ${compactCurrency.format(budget.round())}',
            style: GoogleFonts.jost(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          Slider(
            value: budget,
            min: 50000,
            max: 500000,
            divisions: 18,
            onChanged: onBudgetChanged,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  preferredDate == null
                      ? 'No preferred date selected'
                      : 'Preferred date: ${DateFormat('d MMM yyyy').format(preferredDate!)}',
                  style: GoogleFonts.jost(
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ),
              PlatformTextButton(
                onPressed: onPickDate,
                child: const Text('Pick Date'),
              ),
              if (preferredDate != null)
                PlatformTextButton(
                  onPressed: onClearDate,
                  child: const Text('Clear'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdjustButton extends StatelessWidget {
  const _AdjustButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, size: 18),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.recommendation,
    required this.isDark,
  });

  final _VenueRecommendation recommendation;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: CachedNetworkImage(
              imageUrl:
                  recommendation.venue.imageUrl ??
                  recommendation.hall.imageUrl ??
                  'https://images.unsplash.com/photo-1519167758481-83f550bb49b3?auto=format&fit=crop&q=80&w=1200',
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        recommendation.venue.name,
                        style: GoogleFonts.bodoniModa(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                    _ScoreChip(
                      label: _scoreLabel(recommendation.score),
                      isDark: isDark,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Best hall match: ${recommendation.hall.name}',
                  style: GoogleFonts.jost(
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ReasonPill(
                      text: '${recommendation.hall.capacity} guest capacity',
                      isDark: isDark,
                    ),
                    _ReasonPill(
                      text: 'Hall rent PKR ${recommendation.hall.hallRent}',
                      isDark: isDark,
                    ),
                    _ReasonPill(
                      text:
                          recommendation.stats != null &&
                              recommendation.stats!.count > 0
                          ? '${recommendation.stats!.average.toStringAsFixed(1)} stars'
                          : 'New venue',
                      isDark: isDark,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...recommendation.reasons.map(
                  (reason) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: recommendation.isLikelyAvailable
                              ? Colors.green
                              : primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reason,
                            style: GoogleFonts.jost(
                              height: 1.4,
                              color: isDark
                                  ? Colors.grey[300]
                                  : Colors.grey[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                    Row(
                  children: [
                    Expanded(
                      child: PlatformTextButton(
                        onPressed: () =>
                            context.push('/venues/${recommendation.venue.id}'),
                        child: const Text('View Details'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PlatformElevatedButton(
                        onPressed: () =>
                            context.push('/book/${recommendation.venue.id}'),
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
                        child: const Text('Start Booking'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.label, required this.isDark});

  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch (label) {
      'Best fit' => Colors.green.withValues(alpha: 0.14),
      'Strong match' => AppTheme.goldColor.withValues(alpha: 0.18),
      _ => AppTheme.primaryColor.withValues(alpha: 0.12),
    };

    final foregroundColor = switch (label) {
      'Best fit' => Colors.green[700]!,
      'Strong match' => AppTheme.goldColor,
      _ => isDark ? Colors.white : AppTheme.primaryColor,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: GoogleFonts.jost(
          fontWeight: FontWeight.w700,
          color: foregroundColor,
        ),
      ),
    );
  }
}

class _ReasonPill extends StatelessWidget {
  const _ReasonPill({required this.text, required this.isDark});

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

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(
            Icons.travel_explore_rounded,
            size: 54,
            color: isDark ? Colors.grey[500] : Colors.grey[400],
          ),
          const SizedBox(height: 12),
          Text(
            'No ranked matches yet',
            style: GoogleFonts.bodoniModa(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try a different city, budget, or guest count to expand the shortlist.',
            textAlign: TextAlign.center,
            style: GoogleFonts.jost(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ],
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

class _VenueRecommendation {
  const _VenueRecommendation({
    required this.venue,
    required this.hall,
    required this.score,
    required this.reasons,
    required this.isLikelyAvailable,
    required this.stats,
  });

  final Venue venue;
  final Hall hall;
  final double score;
  final List<String> reasons;
  final bool isLikelyAvailable;
  final ({double average, int count})? stats;
}

List<_VenueRecommendation> _buildRecommendations({
  required List<Venue> venues,
  required List<Hall> allHalls,
  required Map<String, ({double average, int count})> statsByVenue,
  required String? selectedCity,
  required String selectedEventType,
  required int guestCount,
  required int budget,
  required DateTime? preferredDate,
  required Set<String> fullyBookedHallIds,
}) {
  final targetCapacity =
      _SmartMatchmakerScreenState._eventTypeCapacityGuide[selectedEventType] ??
      guestCount;
  final filteredVenues = selectedCity == null
      ? venues
      : venues.where((venue) => venue.city == selectedCity).toList();

  final recommendations = <_VenueRecommendation>[];

  for (final venue in filteredVenues) {
    final venueHalls = allHalls
        .where((hall) => hall.venueId == venue.id)
        .toList();
    if (venueHalls.isEmpty) {
      continue;
    }

    final stats = statsByVenue[venue.id];
    Hall? bestHall;
    double bestScore = -9999;
    bool bestAvailability = preferredDate == null;

    for (final hall in venueHalls) {
      final isLikelyAvailable =
          preferredDate == null || !fullyBookedHallIds.contains(hall.id);
      final capacityGap = hall.capacity - guestCount;
      final capacityGuideGap = hall.capacity - targetCapacity;

      double score = 0;
      if (capacityGap >= 0) {
        final utilization = guestCount / hall.capacity;
        score += 45 + (utilization * 18);
      } else {
        final shortageRatio = (-capacityGap) / math.max(guestCount, 1);
        score += math.max(0, 20 - (shortageRatio * 60));
      }

      if (capacityGuideGap >= 0) {
        score += 8;
      } else {
        score -= 8;
      }

      if (hall.hallRent <= budget) {
        final remainingRatio = (budget - hall.hallRent) / math.max(budget, 1);
        score += 28 - (remainingRatio.clamp(0, 1) * 8);
      } else {
        final overRatio = (hall.hallRent - budget) / math.max(budget, 1);
        score -= math.min(30, overRatio * 30);
      }

      final ratingAverage = stats?.average ?? 0;
      final ratingCount = stats?.count ?? 0;
      score += ratingAverage * 4;
      score += math.min(ratingCount, 12).toDouble();

      if (preferredDate != null) {
        score += isLikelyAvailable ? 20 : -35;
      }

      if (score > bestScore) {
        bestScore = score;
        bestHall = hall;
        bestAvailability = isLikelyAvailable;
      }
    }

    if (bestHall == null) {
      continue;
    }

    final reasons = <String>[
      if (bestHall.capacity >= guestCount)
        'Capacity fit: ${bestHall.name} can host $guestCount guests with ${bestHall.capacity} seats.'
      else
        'Capacity risk: ${bestHall.name} seats ${bestHall.capacity}, which is below your $guestCount guest target.',
      if (bestHall.hallRent <= budget)
        'Budget fit: hall rent of PKR ${bestHall.hallRent} stays within your PKR $budget budget.'
      else
        'Budget gap: hall rent of PKR ${bestHall.hallRent} is above your PKR $budget budget.',
      if (stats != null && stats.count > 0)
        'Rating strength: ${stats.average.toStringAsFixed(1)}/5 from ${stats.count} reviews.'
      else
        'Rating signal: newly listed venue with limited review history.',
      if (preferredDate != null)
        bestAvailability
            ? 'Likely availability: ${bestHall.name} still appears open on ${DateFormat('d MMM yyyy').format(preferredDate)}.'
            : 'Availability risk: ${bestHall.name} currently looks fully booked on ${DateFormat('d MMM yyyy').format(preferredDate)}.',
    ];

    recommendations.add(
      _VenueRecommendation(
        venue: venue,
        hall: bestHall,
        score: bestScore,
        reasons: reasons,
        isLikelyAvailable: bestAvailability,
        stats: stats,
      ),
    );
  }

  recommendations.sort((left, right) => right.score.compareTo(left.score));
  return recommendations.take(6).toList();
}

String _scoreLabel(double score) {
  if (score >= 95) {
    return 'Best fit';
  }
  if (score >= 75) {
    return 'Strong match';
  }
  return 'Consider';
}
