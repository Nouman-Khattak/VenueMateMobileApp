import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/providers/favorite_venues_provider.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';
import 'package:plan_karo_app/core/repositories/review_repository.dart';
import 'package:plan_karo_app/core/repositories/venue_repository.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  static const Map<String, int> _eventTypeCapacityGuide = {
    'Wedding': 250,
    'Nikah': 150,
    'Mehndi': 180,
    'Barat': 250,
    'Valima': 250,
    'Birthday': 60,
    'Corporate': 100,
  };

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCity;
  String? _selectedEventType;
  int _minimumCapacity = 0;
  double _minimumRating = 0;
  double _maxBudget = 0;
  bool _favoritesOnly = false;
  DateTime? _preferredDate;

  int get _effectiveMinimumCapacity {
    final preset = _selectedEventType == null
        ? 0
        : (_eventTypeCapacityGuide[_selectedEventType] ?? 0);
    return math.max(_minimumCapacity, preset);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final searchResults = ref.watch(searchVenuesProvider(_searchQuery));
    final citiesAsync = ref.watch(venueCitiesProvider);
    final allHallsAsync = ref.watch(allHallsProvider);
    final statsAsync = ref.watch(allVenueStatsProvider);
    final favorites = ref.watch(favoriteVenuesProvider);
    final fullyBookedAsync = _preferredDate == null
        ? const AsyncValue.data(<String>{})
        : ref.watch(fullyBookedHallsByDateProvider(_preferredDate!));

    return PlatformScaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: searchResults.when(
        data: (venues) => allHallsAsync.when(
          data: (allHalls) => statsAsync.when(
            data: (statsByVenue) => fullyBookedAsync.when(
              data: (fullyBookedHallIds) {
                final filteredVenues = venues.where((venue) {
                  if (_selectedCity != null && venue.city != _selectedCity) {
                    return false;
                  }

                  if (_favoritesOnly && !favorites.contains(venue.id)) {
                    return false;
                  }

                  final stats = statsByVenue[venue.id];
                  if (_minimumRating > 0 &&
                      ((stats?.average ?? 0) < _minimumRating)) {
                    return false;
                  }

                  final venueHalls = allHalls
                      .where((hall) => hall.venueId == venue.id)
                      .toList();

                  if (venueHalls.isEmpty) {
                    return false;
                  }

                  if (_effectiveMinimumCapacity > 0 &&
                      !venueHalls.any(
                        (hall) => hall.capacity >= _effectiveMinimumCapacity,
                      )) {
                    return false;
                  }

                  if (_maxBudget > 0 &&
                      !venueHalls.any(
                        (hall) => hall.hallRent <= _maxBudget.round(),
                      )) {
                    return false;
                  }

                  if (_preferredDate != null &&
                      !venueHalls.any(
                        (hall) => !fullyBookedHallIds.contains(hall.id),
                      )) {
                    return false;
                  }

                  return true;
                }).toList();

                final shortlist =
                    venues
                        .where((venue) => favorites.contains(venue.id))
                        .toList()
                      ..sort((left, right) {
                        final leftRating = statsByVenue[left.id]?.average ?? 0;
                        final rightRating =
                            statsByVenue[right.id]?.average ?? 0;
                        return rightRating.compareTo(leftRating);
                      });

                return CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 140,
                      floating: true,
                      pinned: true,
                      backgroundColor: Theme.of(
                        context,
                      ).appBarTheme.backgroundColor?.withValues(alpha: 0.8),
                      flexibleSpace: FlexibleSpaceBar(
                        title: Text(
                          'Explore Venues',
                          style: GoogleFonts.bodoniModa(
                            color: isDark ? Colors.white : Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        centerTitle: false,
                        titlePadding: const EdgeInsets.only(
                          left: 24,
                          bottom: 60,
                        ),
                      ),
                      bottom: PreferredSize(
                        // The search field plus bottom padding needs a bit more
                        // room on smaller devices to avoid a tiny flex overflow.
                        preferredSize: const Size.fromHeight(64),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                          child: Hero(
                            tag: 'search_bar',
                            child: Container(
                              decoration: BoxDecoration(
                                color: surfaceColor,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: isDark ? 0.2 : 0.05,
                                    ),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: PlatformTextField(
                                controller: _searchController,
                                hintText: 'Search by name or city...',
                                onChanged: (value) =>
                                    setState(() => _searchQuery = value),
                                material: (_, _) => MaterialTextFieldData(
                                  decoration: InputDecoration(
                                    hintStyle: GoogleFonts.jost(
                                      color: Colors.grey,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search,
                                      color: primaryColor,
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                  ),
                                ),
                                cupertino: (_, _) => CupertinoTextFieldData(
                                  placeholderStyle: GoogleFonts.jost(
                                    color: Colors.grey,
                                  ),
                                  prefix: Padding(
                                    padding: const EdgeInsets.only(left: 12),
                                    child: Icon(
                                      CupertinoIcons.search,
                                      color: primaryColor,
                                      size: 20,
                                    ),
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Colors.transparent,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 8,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: _FilterPanel(
                          isDark: isDark,
                          primaryColor: primaryColor,
                          selectedCity: _selectedCity,
                          citiesAsync: citiesAsync,
                          selectedEventType: _selectedEventType,
                          favoritesOnly: _favoritesOnly,
                          minimumCapacity: _minimumCapacity,
                          effectiveMinimumCapacity: _effectiveMinimumCapacity,
                          minimumRating: _minimumRating,
                          maxBudget: _maxBudget,
                          preferredDate: _preferredDate,
                          onCityChanged: (city) =>
                              setState(() => _selectedCity = city),
                          onEventTypeChanged: (eventType) =>
                              setState(() => _selectedEventType = eventType),
                          onFavoritesChanged: (value) =>
                              setState(() => _favoritesOnly = value),
                          onMinimumCapacityChanged: (value) =>
                              setState(() => _minimumCapacity = value.round()),
                          onMinimumRatingChanged: (value) =>
                              setState(() => _minimumRating = value),
                          onMaxBudgetChanged: (value) =>
                              setState(() => _maxBudget = value),
                          onPickDate: _pickPreferredDate,
                          onClearDate: () =>
                              setState(() => _preferredDate = null),
                          onReset: () {
                            setState(() {
                              _selectedCity = null;
                              _selectedEventType = null;
                              _minimumCapacity = 0;
                              _minimumRating = 0;
                              _maxBudget = 0;
                              _favoritesOnly = false;
                              _preferredDate = null;
                            });
                          },
                        ),
                      ),
                    ),
                    if (shortlist.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                          child: _ShortlistReviewCard(
                            isDark: isDark,
                            venues: shortlist.take(3).toList(),
                            statsByVenue: statsByVenue,
                            allHalls: allHalls,
                            preferredDate: _preferredDate,
                            fullyBookedHallIds: fullyBookedHallIds,
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Results',
                                style: GoogleFonts.jost(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                            ),
                            Text(
                              '${filteredVenues.length} matches',
                              style: GoogleFonts.jost(
                                color: isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (filteredVenues.isEmpty)
                      SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 64,
                                color: isDark
                                    ? Colors.grey[800]
                                    : Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No venues found',
                                style: GoogleFonts.bodoniModa(
                                  fontSize: 18,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Adjust budget, capacity, rating, or date filters.',
                                style: GoogleFonts.jost(color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 20,
                                crossAxisSpacing: 20,
                                childAspectRatio: 0.72,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final venue = filteredVenues[index];
                            final hallSummary = _venueHallSummary(
                              allHalls,
                              venue.id,
                            );
                            final isLikelyAvailable =
                                _preferredDate == null ||
                                allHalls
                                    .where((hall) => hall.venueId == venue.id)
                                    .any(
                                      (hall) =>
                                          !fullyBookedHallIds.contains(hall.id),
                                    );

                            return _ExploreVenueCard(
                              venue: venue,
                              stats: statsByVenue[venue.id],
                              hallSummary: hallSummary,
                              isLikelyAvailable: isLikelyAvailable,
                              preferredDate: _preferredDate,
                            );
                          }, childCount: filteredVenues.length),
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

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.isDark,
    required this.primaryColor,
    required this.selectedCity,
    required this.citiesAsync,
    required this.selectedEventType,
    required this.favoritesOnly,
    required this.minimumCapacity,
    required this.effectiveMinimumCapacity,
    required this.minimumRating,
    required this.maxBudget,
    required this.preferredDate,
    required this.onCityChanged,
    required this.onEventTypeChanged,
    required this.onFavoritesChanged,
    required this.onMinimumCapacityChanged,
    required this.onMinimumRatingChanged,
    required this.onMaxBudgetChanged,
    required this.onPickDate,
    required this.onClearDate,
    required this.onReset,
  });

  final bool isDark;
  final Color primaryColor;
  final String? selectedCity;
  final AsyncValue<List<String>> citiesAsync;
  final String? selectedEventType;
  final bool favoritesOnly;
  final int minimumCapacity;
  final int effectiveMinimumCapacity;
  final double minimumRating;
  final double maxBudget;
  final DateTime? preferredDate;
  final ValueChanged<String?> onCityChanged;
  final ValueChanged<String?> onEventTypeChanged;
  final ValueChanged<bool> onFavoritesChanged;
  final ValueChanged<double> onMinimumCapacityChanged;
  final ValueChanged<double> onMinimumRatingChanged;
  final ValueChanged<double> onMaxBudgetChanged;
  final VoidCallback onPickDate;
  final VoidCallback onClearDate;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.compact();
    final dateLabel = preferredDate == null
        ? 'Any date'
        : DateFormat('d MMM yyyy').format(preferredDate!);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Decision Filters',
                  style: GoogleFonts.jost(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              PlatformTextButton(
                onPressed: onReset,
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: const Text('Favorites only'),
                selected: favoritesOnly,
                onSelected: onFavoritesChanged,
                selectedColor: primaryColor,
                checkmarkColor: isDark ? Colors.black : Colors.white,
              ),
              FilterChip(
                label: Text(dateLabel),
                selected: preferredDate != null,
                onSelected: (_) => onPickDate(),
                selectedColor: primaryColor.withValues(alpha: 0.16),
              ),
              if (preferredDate != null)
                ActionChip(
                  label: const Text('Clear date'),
                  onPressed: onClearDate,
                ),
            ],
          ),
          const SizedBox(height: 18),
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
                      label: Text(isAll ? 'All cities' : city!),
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
            'Event Type Preset',
            style: GoogleFonts.jost(
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Any event'),
                selected: selectedEventType == null,
                onSelected: (_) => onEventTypeChanged(null),
              ),
              for (final entry
                  in _ExploreScreenState._eventTypeCapacityGuide.entries)
                ChoiceChip(
                  label: Text(entry.key),
                  selected: selectedEventType == entry.key,
                  onSelected: (_) => onEventTypeChanged(entry.key),
                  selectedColor: primaryColor.withValues(alpha: 0.16),
                ),
            ],
          ),
          if (selectedEventType != null) ...[
            const SizedBox(height: 8),
            Text(
              'Preset keeps venues with at least $effectiveMinimumCapacity guest capacity.',
              style: GoogleFonts.jost(
                fontSize: 12,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ],
          const SizedBox(height: 18),
          _SliderField(
            label: 'Minimum hall capacity',
            value: minimumCapacity.toDouble(),
            displayValue: '$effectiveMinimumCapacity guests',
            min: 0,
            max: 1000,
            divisions: 20,
            onChanged: onMinimumCapacityChanged,
            isDark: isDark,
          ),
          _SliderField(
            label: 'Minimum rating',
            value: minimumRating,
            displayValue: minimumRating == 0
                ? 'Any rating'
                : '${minimumRating.toStringAsFixed(1)}+ stars',
            min: 0,
            max: 5,
            divisions: 10,
            onChanged: onMinimumRatingChanged,
            isDark: isDark,
          ),
          _SliderField(
            label: 'Maximum starting rent',
            value: maxBudget,
            displayValue: maxBudget == 0
                ? 'Any budget'
                : 'Up to PKR ${currency.format(maxBudget.round())}',
            min: 0,
            max: 500000,
            divisions: 20,
            onChanged: onMaxBudgetChanged,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class _SliderField extends StatelessWidget {
  const _SliderField({
    required this.label,
    required this.value,
    required this.displayValue,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    required this.isDark,
  });

  final String label;
  final double value;
  final String displayValue;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.jost(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              Text(
                displayValue,
                style: GoogleFonts.jost(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _ShortlistReviewCard extends StatelessWidget {
  const _ShortlistReviewCard({
    required this.isDark,
    required this.venues,
    required this.statsByVenue,
    required this.allHalls,
    required this.preferredDate,
    required this.fullyBookedHallIds,
  });

  final bool isDark;
  final List<Venue> venues;
  final Map<String, ({double average, int count})> statsByVenue;
  final List<Hall> allHalls;
  final DateTime? preferredDate;
  final Set<String> fullyBookedHallIds;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shortlist Review',
            style: GoogleFonts.jost(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            preferredDate == null
                ? 'Compare your saved venues by rating, rent, and capacity.'
                : 'Availability is calculated for ${DateFormat('d MMM').format(preferredDate!)}.',
            style: GoogleFonts.jost(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 14),
          for (final venue in venues)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => context.push('/venues/${venue.id}'),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        venue.name,
                        style: GoogleFonts.jost(
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 70,
                      child: Text(
                        statsByVenue[venue.id]?.count != null &&
                                (statsByVenue[venue.id]?.count ?? 0) > 0
                            ? '${statsByVenue[venue.id]!.average.toStringAsFixed(1)} stars'
                            : 'New',
                        textAlign: TextAlign.end,
                        style: GoogleFonts.jost(
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 88,
                      child: Text(
                        _venueHallSummary(allHalls, venue.id) == null
                            ? 'Ask venue'
                            : 'PKR ${_venueHallSummary(allHalls, venue.id)!.minRent}',
                        textAlign: TextAlign.end,
                        style: GoogleFonts.jost(
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 92,
                      child: Text(
                        preferredDate == null
                            ? '${_venueHallSummary(allHalls, venue.id)?.maxCapacity ?? 0} guests'
                            : _hasLikelyAvailability(
                                venue.id,
                                allHalls,
                                fullyBookedHallIds,
                              )
                            ? 'Likely free'
                            : 'Busy date',
                        textAlign: TextAlign.end,
                        style: GoogleFonts.jost(
                          color:
                              preferredDate != null &&
                                  _hasLikelyAvailability(
                                    venue.id,
                                    allHalls,
                                    fullyBookedHallIds,
                                  )
                              ? Colors.green
                              : (isDark ? Colors.grey[400] : Colors.grey[600]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExploreVenueCard extends ConsumerWidget {
  const _ExploreVenueCard({
    required this.venue,
    required this.stats,
    required this.hallSummary,
    required this.isLikelyAvailable,
    required this.preferredDate,
  });

  final Venue venue;
  final ({double average, int count})? stats;
  final ({int minRent, int maxCapacity, int hallCount})? hallSummary;
  final bool isLikelyAvailable;
  final DateTime? preferredDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final favorites = ref.watch(favoriteVenuesProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);
    final isFavorite = favorites.contains(venue.id);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return GestureDetector(
      onTap: () => context.push('/venues/${venue.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.transparent
                  : Colors.black.withValues(alpha: 0.04),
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
            Expanded(
              child: Stack(
                children: [
                  CachedNetworkImage(
                    imageUrl:
                        venue.imageUrl ??
                        'https://images.unsplash.com/photo-1519167758481-83f550bb49b3?auto=format&fit=crop&q=80&w=800',
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: isDark ? Colors.grey[900] : Colors.grey[100],
                    ),
                    errorWidget: (context, url, err) => Icon(
                      Icons.error,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: GestureDetector(
                      onTap: () => ref
                          .read(favoriteVenuesProvider.notifier)
                          .toggle(venue.id),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border,
                          color: isFavorite ? Colors.redAccent : Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.star,
                            color: (stats?.count ?? 0) > 0
                                ? Colors.amber
                                : Colors.grey[400],
                            size: 10,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            (stats?.count ?? 0) > 0
                                ? stats!.average.toStringAsFixed(1)
                                : 'New',
                            style: GoogleFonts.jost(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    venue.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.bodoniModa(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 12, color: primaryColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          venue.city ?? 'Unknown',
                          style: GoogleFonts.jost(
                            fontSize: 11,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hallSummary != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'From PKR ${hallSummary!.minRent}',
                      style: GoogleFonts.jost(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    Text(
                      'Up to ${hallSummary!.maxCapacity} guests',
                      style: GoogleFonts.jost(
                        fontSize: 11,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                  if (preferredDate != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      isLikelyAvailable
                          ? 'Likely available on ${DateFormat('d MMM').format(preferredDate!)}'
                          : 'Fully booked on ${DateFormat('d MMM').format(preferredDate!)}',
                      style: GoogleFonts.jost(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isLikelyAvailable
                            ? Colors.green
                            : Colors.redAccent,
                      ),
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
      .reduce((left, right) => left < right ? left : right);
  final maxCapacity = venueHalls
      .map((hall) => hall.capacity)
      .reduce((left, right) => left > right ? left : right);

  return (
    minRent: minRent,
    maxCapacity: maxCapacity,
    hallCount: venueHalls.length,
  );
}

bool _hasLikelyAvailability(
  String venueId,
  List<Hall> halls,
  Set<String> fullyBookedHallIds,
) {
  return halls
      .where((hall) => hall.venueId == venueId)
      .any((hall) => !fullyBookedHallIds.contains(hall.id));
}
