import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/repositories/venue_repository.dart';
import 'package:plan_karo_app/core/repositories/review_repository.dart';
import 'package:plan_karo_app/features/booking/providers/booking_controller.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';

class BookingWizardScreen extends ConsumerWidget {
  final String venueId;

  const BookingWizardScreen({super.key, required this.venueId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookingControllerProvider);
    final hallsAsync = ref.watch(venueHallsProvider(venueId));
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return PlatformScaffold(
      iosContentPadding: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PlatformAppBar(
        title: Text(
          'Reserve Your Event',
          style: GoogleFonts.bodoniModa(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: hallsAsync.when(
        data: (halls) {
          final menuDataAsync = ref.watch(venueMenuDataProvider(venueId));

          return menuDataAsync.when(
            data: (menuData) {
              switch (state.step) {
                case 1:
                  return _Step1EventDetails(halls: halls, venueId: venueId);
                case 2:
                  return _Step2PackageSelection(packages: menuData.packages);
                case 3:
                  return _Step3DishCustomization(
                    items: menuData.items,
                    selectedPackage: state.selectedPackage!,
                  );
                case 4:
                  return _Step4DecorSelection(
                    decorPackages: menuData.decorPackages,
                  );
                case 5:
                  return _Step4Review(venueId: venueId);
                default:
                  return Center(
                    child: Text(
                      'Coming Soon',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  );
              }
            },
            loading: () =>
                const Center(child: PlatformCircularProgressIndicator()),
            error: (err, stack) => Center(
              child: Text(
                'Error: $err',
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
              ),
            ),
          );
        },
        loading: () => const Center(child: PlatformCircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(
            'Error: $err',
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
          ),
        ),
      ),
    );
  }
}

class _Step1EventDetails extends ConsumerWidget {
  static const _eventTypes = <String>[
    'Wedding',
    'Nikah',
    'Mehndi',
    'Barat',
    'Valima',
    'Birthday',
    'Corporate',
  ];

  final List<Hall> halls;
  final String venueId;
  const _Step1EventDetails({required this.halls, required this.venueId});

  static Widget buildProgress(int step, bool isDark) {
    final activeColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final inactiveColor = isDark ? Colors.grey[800] : Colors.grey[200];
    final textColor = isDark ? Colors.black : Colors.white;

    return Row(
      children: [
        for (int i = 1; i <= 5; i++) ...[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: i <= step ? activeColor : inactiveColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$i',
                style: TextStyle(
                  color: i <= step ? textColor : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          if (i < 5)
            Expanded(
              child: Divider(
                color: i < step ? activeColor : inactiveColor,
                thickness: 2,
              ),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookingControllerProvider);
    final controller = ref.read(bookingControllerProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final goldColor = isDark ? AppTheme.darkGoldColor : AppTheme.goldColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final availabilityAsync = state.selectedHall != null && state.date != null
        ? ref.watch(
            hallAvailabilityProvider((
              hallId: state.selectedHall!.id,
              date: state.date!,
            )),
          )
        : const AsyncValue<SlotAvailability>.data(SlotAvailability());
    final availability = availabilityAsync.hasValue
        ? availabilityAsync.value
        : null;
    final guestCountExceedsCapacity =
        state.selectedHall != null &&
        state.guestCount > state.selectedHall!.capacity;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildProgress(1, isDark),
          const SizedBox(height: 32),
          Consumer(
            builder: (context, ref, child) {
              final statsAsync = ref.watch(venueStatsProvider(venueId));
              return statsAsync.maybeWhen(
                data: (stats) => stats.count > 0
                    ? Container(
                        margin: const EdgeInsets.only(bottom: 32),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.grey[100]!,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isDark
                                  ? Colors.transparent
                                  : Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: goldColor.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.star_rounded,
                                color: goldColor,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${stats.average.toStringAsFixed(1)} Average Rating',
                                  style: GoogleFonts.jost(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : primaryColor,
                                  ),
                                ),
                                Text(
                                  'Based on ${stats.count} verified reviews',
                                  style: GoogleFonts.jost(
                                    fontSize: 13,
                                    color: Colors.grey[500],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
                orElse: () => const SizedBox.shrink(),
              );
            },
          ),
          Text('Booking Contact', style: _sectionStyle(isDark)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildInputCard(
                  context,
                  isDark: isDark,
                  child: TextFormField(
                    initialValue: state.customerName,
                    onChanged: controller.setCustomerName,
                    decoration: const InputDecoration(
                      labelText: 'Customer Name',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInputCard(
                  context,
                  isDark: isDark,
                  child: TextFormField(
                    initialValue: state.customerPhone,
                    onChanged: controller.setCustomerPhone,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text('Event Type', style: _sectionStyle(isDark)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _eventTypes.map((eventType) {
              final isSelected = state.eventType == eventType;
              return ChoiceChip(
                label: Text(eventType),
                selected: isSelected,
                onSelected: (_) => controller.setEventType(eventType),
                selectedColor: primaryColor,
                backgroundColor: surfaceColor,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? (isDark ? Colors.black : Colors.white)
                      : (isDark ? Colors.white : Colors.black),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSelected
                        ? primaryColor
                        : Colors.grey.withValues(alpha: 0.2),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),
          Text('Guest Count', style: _sectionStyle(isDark)),
          const SizedBox(height: 16),
          _buildInputCard(
            context,
            isDark: isDark,
            child: TextFormField(
              initialValue: state.guestCount.toString(),
              onChanged: (value) =>
                  controller.setGuestCount(int.tryParse(value.trim()) ?? 0),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Expected Guests',
                border: InputBorder.none,
                helperText: state.selectedHall == null
                    ? 'Select a hall to validate capacity'
                    : 'Hall capacity: ${state.selectedHall!.capacity} guests',
              ),
            ),
          ),
          if (guestCountExceedsCapacity) ...[
            const SizedBox(height: 12),
            _buildMessageCard(
              background: Colors.red.withValues(alpha: isDark ? 0.15 : 0.08),
              textColor: Colors.red[300] ?? Colors.red,
              message:
                  'Guest count exceeds the selected hall capacity of ${state.selectedHall!.capacity}.',
            ),
          ],
          const SizedBox(height: 32),
          Text('Choose Hall', style: _sectionStyle(isDark)),
          const SizedBox(height: 16),
          _buildHallSelector(state, controller, isDark),
          const SizedBox(height: 32),
          Text('Event Date', style: _sectionStyle(isDark)),
          const SizedBox(height: 16),
          _buildDatePicker(context, state, controller, isDark),
          const SizedBox(height: 32),
          Text('Timing Slot', style: _sectionStyle(isDark)),
          const SizedBox(height: 16),
          _buildSlotPicker(state, controller, isDark, availabilityAsync),
          if (availabilityAsync.isLoading) ...[
            const SizedBox(height: 12),
            _buildMessageCard(
              background: primaryColor.withValues(alpha: isDark ? 0.18 : 0.08),
              textColor: isDark ? Colors.white : primaryColor,
              message:
                  'Checking live hall availability for the selected date...',
            ),
          ] else if (availabilityAsync.hasError) ...[
            const SizedBox(height: 12),
            _buildMessageCard(
              background: Colors.orange.withValues(alpha: isDark ? 0.18 : 0.08),
              textColor: Colors.orange[300] ?? Colors.orange,
              message:
                  'We could not verify hall availability right now. Please try another date.',
            ),
          ],
          if (state.slot != null &&
              availability != null &&
              !availability.isAvailable(state.slot!)) ...[
            const SizedBox(height: 12),
            _buildMessageCard(
              background: Colors.red.withValues(alpha: isDark ? 0.15 : 0.08),
              textColor: Colors.red[300] ?? Colors.red,
              message:
                  'The selected ${state.slot} slot is no longer available. Pick an open slot to continue.',
            ),
          ],
          const SizedBox(height: 32),
          Text('Special Requests', style: _sectionStyle(isDark)),
          const SizedBox(height: 16),
          _buildInputCard(
            context,
            isDark: isDark,
            child: TextFormField(
              initialValue: state.eventNotes,
              onChanged: controller.setEventNotes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Optional notes for your event',
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 48),
          PlatformElevatedButton(
            onPressed: controller.isStep1Valid(availability)
                ? () => controller.nextStep()
                : null,
            material: (context, platform) => MaterialElevatedButtonData(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                backgroundColor: primaryColor,
                foregroundColor: isDark ? Colors.black : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            cupertino: (context, platform) => CupertinoElevatedButtonData(
              padding: const EdgeInsets.symmetric(vertical: 16),
              borderRadius: BorderRadius.circular(16),
              color: primaryColor,
            ),
            child: const Text(
              'Next: Choose Package',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHallSelector(
    BookingState state,
    BookingController controller,
    bool isDark,
  ) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return Column(
      children: halls.map((hall) {
        final isSelected = state.selectedHall?.id == hall.id;
        return GestureDetector(
          onTap: () => controller.selectHall(hall),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(
                color: isSelected
                    ? primaryColor
                    : (isDark ? Colors.grey[800]! : Colors.grey[300]!),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(16),
              color: isSelected
                  ? primaryColor.withValues(alpha: 0.05)
                  : surfaceColor,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hall.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    Text(
                      'Capacity: ${hall.capacity} guests',
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                    if (hall.hallRent > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Hall rent: PKR ${hall.hallRent}',
                          style: TextStyle(
                            color: isDark ? Colors.grey[400] : Colors.grey[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                if (isSelected) Icon(Icons.check_circle, color: primaryColor),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDatePicker(
    BuildContext context,
    BookingState state,
    BookingController controller,
    bool isDark,
  ) {
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final dateStr = state.date == null
        ? 'Select Date'
        : DateFormat('EEE, MMM d, yyyy').format(state.date!);

    return GestureDetector(
      onTap: () async {
        if (isCupertino(context)) {
          showCupertinoModalPopup(
            context: context,
            builder: (modalContext) => Container(
              height: 250,
              color: surfaceColor,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime:
                    state.date ?? DateTime.now().add(const Duration(days: 1)),
                minimumDate: DateTime.now(),
                onDateTimeChanged: controller.setDate,
              ),
            ),
          );
        } else {
          final picked = await showDatePicker(
            context: context,
            initialDate:
                state.date ?? DateTime.now().add(const Duration(days: 1)),
            firstDate: DateTime.now(),
            lastDate: DateTime.now().add(const Duration(days: 365)),
            builder: (dialogContext, child) {
              return Theme(
                data: Theme.of(dialogContext).copyWith(
                  colorScheme: Theme.of(
                    dialogContext,
                  ).colorScheme.copyWith(surface: surfaceColor),
                ),
                child: child!,
              );
            },
          );
          if (picked != null) {
            controller.setDate(picked);
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surfaceColor,
          border: Border.all(
            color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              dateStr,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            Icon(
              Icons.calendar_today,
              size: 20,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotPicker(
    BookingState state,
    BookingController controller,
    bool isDark,
    AsyncValue<SlotAvailability> availabilityAsync,
  ) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final availability = availabilityAsync.hasValue
        ? availabilityAsync.value
        : null;
    final hasSelectionContext =
        state.selectedHall != null && state.date != null;

    return Row(
      children: ['lunch', 'dinner'].map((slot) {
        final isSelected = state.slot == slot;
        final isAvailable =
            availability?.isAvailable(slot) ?? hasSelectionContext;
        final isEnabled =
            hasSelectionContext && !availabilityAsync.isLoading && isAvailable;

        return Expanded(
          child: GestureDetector(
            onTap: isEnabled ? () => controller.setSlot(slot) : null,
            child: Container(
              margin: EdgeInsets.only(
                right: slot == 'lunch' ? 8 : 0,
                left: slot == 'dinner' ? 8 : 0,
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryColor
                    : (isEnabled
                          ? surfaceColor
                          : surfaceColor.withValues(
                              alpha: isDark ? 0.7 : 0.85,
                            )),
                border: Border.all(
                  color: isSelected
                      ? primaryColor
                      : (isEnabled
                            ? (isDark ? Colors.grey[800]! : Colors.grey[300]!)
                            : Colors.grey),
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      slot.toUpperCase(),
                      style: TextStyle(
                        color: isSelected
                            ? (isDark ? Colors.black : Colors.white)
                            : (isEnabled
                                  ? (isDark ? Colors.white : Colors.black)
                                  : Colors.grey),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      !hasSelectionContext
                          ? 'Select hall & date'
                          : (availabilityAsync.isLoading
                                ? 'Checking...'
                                : (isAvailable ? 'Available' : 'Booked')),
                      style: TextStyle(
                        fontSize: 11,
                        color: isSelected
                            ? (isDark ? Colors.black : Colors.white)
                            : (isEnabled ? Colors.grey[500] : Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildInputCard(
    BuildContext context, {
    required bool isDark,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          inputDecorationTheme: InputDecorationTheme(
            labelStyle: TextStyle(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _buildMessageCard({
    required Color background,
    required Color textColor,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  TextStyle _sectionStyle(bool isDark) => GoogleFonts.jost(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: isDark ? Colors.white : Colors.black,
  );
}

class _Step2PackageSelection extends ConsumerWidget {
  final List<MenuPackage> packages;
  const _Step2PackageSelection({required this.packages});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookingControllerProvider);
    final controller = ref.read(bookingControllerProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: _Step1EventDetails.buildProgress(2, isDark),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: packages.length,
            itemBuilder: (context, index) {
              final pkg = packages[index];
              final isSelected = state.selectedPackage?.id == pkg.id;

              return GestureDetector(
                onTap: () => controller.selectPackage(pkg),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? primaryColor.withValues(alpha: 0.05)
                        : surfaceColor,
                    border: Border.all(
                      color: isSelected
                          ? primaryColor
                          : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              pkg.name,
                              style: GoogleFonts.bodoniModa(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                          Text(
                            'PKR ${pkg.pricePerHead}',
                            style: GoogleFonts.jost(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: (pkg.slots ?? []).map((s) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${s.quantity}x ${s.category?.name ?? "Items"}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.grey[300] : Colors.black,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: PlatformElevatedButton(
                  onPressed: () => controller.prevStep(),
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: surfaceColor,
                      foregroundColor: isDark ? Colors.white : Colors.grey[700],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: PlatformElevatedButton(
                  onPressed: state.selectedPackage != null
                      ? () => controller.nextStep()
                      : null,
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  cupertino: (_, _) => CupertinoElevatedButtonData(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(16),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Customize Menu',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step3DishCustomization extends ConsumerWidget {
  final List<MenuItem> items;
  final MenuPackage selectedPackage;

  const _Step3DishCustomization({
    required this.items,
    required this.selectedPackage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookingControllerProvider);
    final controller = ref.read(bookingControllerProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: _Step1EventDetails.buildProgress(3, isDark),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: selectedPackage.slots?.length ?? 0,
            itemBuilder: (context, index) {
              final slotRule = selectedPackage.slots![index];
              final availableItems = items
                  .where((i) => i.categoryId == slotRule.categoryId)
                  .toList();
              final selectedInSlot = state.selectedDishes[slotRule.id] ?? [];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${slotRule.category?.name} Selection',
                        style: GoogleFonts.jost(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: selectedInSlot.length == slotRule.quantity
                              ? Colors.green.withValues(alpha: 0.1)
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : Colors.grey[100]),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${selectedInSlot.length} / ${slotRule.quantity}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: selectedInSlot.length == slotRule.quantity
                                ? Colors.green[400]
                                : Colors.grey[500],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.8,
                        ),
                    itemCount: availableItems.length,
                    itemBuilder: (context, idx) {
                      final item = availableItems[idx];
                      final isSelected = selectedInSlot.contains(item.id);

                      return GestureDetector(
                        onTap: () => controller.toggleDish(
                          slotRule.id,
                          item.id,
                          slotRule.quantity,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            border: Border.all(
                              color: isSelected
                                  ? primaryColor
                                  : (isDark
                                        ? Colors.grey[800]!
                                        : Colors.grey[200]!),
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(14),
                                  ),
                                  child: item.imageUrl != null
                                      ? CachedNetworkImage(
                                          imageUrl: item.imageUrl!,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) => Center(
                                            child:
                                                PlatformCircularProgressIndicator(),
                                          ),
                                          errorWidget: (context, url, error) =>
                                              Container(
                                                color: isDark
                                                    ? Colors.grey[900]
                                                    : Colors.grey[100],
                                                child: Icon(
                                                  slotRule.category?.name
                                                              .toLowerCase()
                                                              .contains(
                                                                'drink',
                                                              ) ==
                                                          true
                                                      ? Icons
                                                            .local_drink_rounded
                                                      : Icons
                                                            .restaurant_rounded,
                                                  color: Colors.grey[600],
                                                  size: 32,
                                                ),
                                              ),
                                        )
                                      : Container(
                                          color: isDark
                                              ? Colors.grey[900]
                                              : Colors.grey[100],
                                          child: Icon(
                                            slotRule.category?.name
                                                        .toLowerCase()
                                                        .contains('drink') ==
                                                    true
                                                ? Icons.local_drink_rounded
                                                : Icons.restaurant_rounded,
                                            color: Colors.grey[600],
                                            size: 32,
                                          ),
                                        ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  item.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: PlatformElevatedButton(
                  onPressed: () => controller.prevStep(),
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: surfaceColor,
                      foregroundColor: isDark ? Colors.white : Colors.grey[700],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: PlatformElevatedButton(
                  onPressed: controller.isStep3Valid()
                      ? () => controller.nextStep()
                      : null,
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  cupertino: (_, _) => CupertinoElevatedButtonData(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(16),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Choose Decor',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step4DecorSelection extends ConsumerWidget {
  final List<DecorPackage> decorPackages;

  const _Step4DecorSelection({required this.decorPackages});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookingControllerProvider);
    final controller = ref.read(bookingControllerProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final goldColor = isDark ? AppTheme.darkGoldColor : AppTheme.goldColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final selectedPackage = state.selectedDecorPackage;
    final missingRequiredOptions = state.missingRequiredDecorOptions;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: _Step1EventDetails.buildProgress(4, isDark),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Decor Styling',
                    style: GoogleFonts.jost(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  Text(
                    'PKR ${state.decorTotal}',
                    style: GoogleFonts.jost(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _NoDecorCard(
                isSelected: selectedPackage == null,
                isDark: isDark,
                onTap: () => controller.selectDecorPackage(null),
              ),
              const SizedBox(height: 16),
              if (decorPackages.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                    ),
                  ),
                  child: Text(
                    'No active decor packages are available for this venue yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                ...decorPackages.map(
                  (decorPackage) => _DecorPackageCard(
                    decorPackage: decorPackage,
                    isSelected: selectedPackage?.id == decorPackage.id,
                    isDark: isDark,
                    onTap: () => controller.selectDecorPackage(decorPackage),
                  ),
                ),
              if (selectedPackage != null) ...[
                const SizedBox(height: 12),
                _SelectedDecorDetails(
                  decorPackage: selectedPackage,
                  state: state,
                  controller: controller,
                  isDark: isDark,
                ),
              ],
              if (missingRequiredOptions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: isDark ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Complete ${missingRequiredOptions.map((option) => option.optionName).join(', ')} before reviewing.',
                    style: TextStyle(
                      color: Colors.red[300] ?? Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: PlatformElevatedButton(
                  onPressed: () => controller.prevStep(),
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: surfaceColor,
                      foregroundColor: isDark ? Colors.white : Colors.grey[700],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: PlatformElevatedButton(
                  onPressed: controller.isStep4Valid()
                      ? () => controller.nextStep()
                      : null,
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: goldColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  cupertino: (_, _) => CupertinoElevatedButtonData(
                    color: goldColor,
                    borderRadius: BorderRadius.circular(16),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Review Order',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoDecorCard extends StatelessWidget {
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _NoDecorCard({
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.06)
              : surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? primaryColor
                : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected ? primaryColor : Colors.grey,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Continue without decor',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'No decor package or customization will be added.',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecorPackageCard extends StatelessWidget {
  final DecorPackage decorPackage;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _DecorPackageCard({
    required this.decorPackage,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final imageUrl = decorPackage.displayImageUrl;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.05)
              : surfaceColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? primaryColor
                : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 150,
              width: double.infinity,
              child: imageUrl == null
                  ? Container(
                      color: isDark ? Colors.grey[900] : Colors.grey[100],
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.grey[500],
                        size: 34,
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: PlatformCircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: isDark ? Colors.grey[900] : Colors.grey[100],
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.grey[500],
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          decorPackage.name,
                          style: GoogleFonts.bodoniModa(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      Text(
                        'PKR ${decorPackage.resolvedBasePrice}',
                        style: GoogleFonts.jost(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                  if ((decorPackage.shortDescription ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      decorPackage.shortDescription!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _DecorMetricPill('${decorPackage.items.length} included'),
                      _DecorMetricPill('${decorPackage.addons.length} add-ons'),
                      if (decorPackage.customizationOptions.isNotEmpty)
                        _DecorMetricPill(
                          '${decorPackage.customizationOptions.length} custom',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecorMetricPill extends StatelessWidget {
  final String label;

  const _DecorMetricPill(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _SelectedDecorDetails extends StatelessWidget {
  final DecorPackage decorPackage;
  final BookingState state;
  final BookingController controller;
  final bool isDark;

  const _SelectedDecorDetails({
    required this.decorPackage,
    required this.state,
    required this.controller,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withValues(alpha: 0.12) : Colors.grey[50],
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DecorPriceRow('Base Decor', state.decorBaseTotal, isDark),
          _DecorPriceRow('Selected Add-ons', state.decorAddonTotal, isDark),
          _DecorPriceRow(
            'Custom Options',
            state.decorCustomizationTotal,
            isDark,
          ),
          Divider(color: isDark ? Colors.white12 : Colors.grey[200]),
          _DecorPriceRow(
            'Decor Subtotal',
            state.decorTotal,
            isDark,
            bold: true,
          ),
          if (decorPackage.items.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Included Sections',
              style: GoogleFonts.jost(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            ...decorPackage.items.map(
              (link) => _DecorInfoTile(
                title: link.item.name,
                subtitle: link.includedNote ?? link.item.category,
                imageUrl: link.item.imageUrl,
                isDark: isDark,
              ),
            ),
          ],
          if (decorPackage.addons.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Optional Add-ons',
              style: GoogleFonts.jost(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            ...decorPackage.addons.map((link) {
              final isSelected = state.selectedDecorAddonIds.contains(
                link.addon.id,
              );
              return GestureDetector(
                onTap: () => controller.toggleDecorAddon(link.addon.id),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? primaryColor.withValues(alpha: 0.06)
                        : surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? primaryColor
                          : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.add_circle_outline_rounded,
                        color: isSelected ? primaryColor : Colors.grey,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          link.addon.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      Text(
                        '+PKR ${link.addon.extraPrice}',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          if (decorPackage.customizationOptions.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Customization',
              style: GoogleFonts.jost(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            ...decorPackage.customizationOptions.map(
              (option) => _DecorCustomizationField(
                option: option,
                selectedValue: state.decorCustomizations[option.id] ?? '',
                isDark: isDark,
                onChanged: (value) =>
                    controller.setDecorCustomization(option.id, value),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DecorInfoTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? imageUrl;
  final bool isDark;

  const _DecorInfoTile({
    required this.title,
    required this.subtitle,
    this.imageUrl,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 54,
              height: 54,
              child: imageUrl == null
                  ? Container(
                      color: isDark ? Colors.grey[900] : Colors.grey[100],
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.grey[500],
                        size: 20,
                      ),
                    )
                  : CachedNetworkImage(imageUrl: imageUrl!, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DecorCustomizationField extends StatelessWidget {
  final DecorCustomizationOption option;
  final String selectedValue;
  final bool isDark;
  final ValueChanged<String> onChanged;

  const _DecorCustomizationField({
    required this.option,
    required this.selectedValue,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: option.isRequired && selectedValue.trim().isEmpty
              ? Colors.red.withValues(alpha: 0.45)
              : (isDark ? Colors.grey[800]! : Colors.grey[200]!),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${option.optionName}${option.isRequired ? ' *' : ''}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          if (option.optionType == 'text')
            TextFormField(
              initialValue: selectedValue,
              onChanged: onChanged,
              decoration: const InputDecoration(
                labelText: 'Enter details',
                border: OutlineInputBorder(),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: option.values.map((value) {
                final isSelected = selectedValue == value.id;
                return ChoiceChip(
                  label: Text(
                    value.priceDelta > 0
                        ? '${value.valueLabel} +PKR ${value.priceDelta}'
                        : value.valueLabel,
                  ),
                  selected: isSelected,
                  onSelected: (_) => onChanged(
                    isSelected && !option.isRequired ? '' : value.id,
                  ),
                  selectedColor: primaryColor,
                  backgroundColor: surfaceColor,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? (isDark ? Colors.black : Colors.white)
                        : (isDark ? Colors.white : Colors.black),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _DecorPriceRow extends StatelessWidget {
  final String label;
  final int value;
  final bool isDark;
  final bool bold;

  const _DecorPriceRow(
    this.label,
    this.value,
    this.isDark, {
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: bold
                  ? (isDark ? Colors.white : Colors.black)
                  : Colors.grey[500],
              fontWeight: bold ? FontWeight.w900 : FontWeight.bold,
            ),
          ),
          Text(
            'PKR $value',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontWeight: bold ? FontWeight.w900 : FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _Step4Review extends ConsumerWidget {
  const _Step4Review({required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookingControllerProvider);
    final controller = ref.read(bookingControllerProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final goldColor = isDark ? AppTheme.darkGoldColor : AppTheme.goldColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Step1EventDetails.buildProgress(5, isDark),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.grey[100]!,
              ),
            ),
            child: Column(
              children: [
                _buildReviewItem(
                  'Hall',
                  state.selectedHall?.name ?? '',
                  isDark,
                ),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Date',
                  DateFormat('MMMM d, yyyy').format(state.date!),
                  isDark,
                ),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Slot',
                  state.slot?.toUpperCase() ?? '',
                  isDark,
                ),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Package',
                  state.selectedPackage?.name ?? '',
                  isDark,
                ),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Decor',
                  state.selectedDecorPackage?.name ?? 'No decor selected',
                  isDark,
                ),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem('Event Type', state.eventType ?? '', isDark),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem('Guest Count', '${state.guestCount}', isDark),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem('Customer', state.customerName, isDark),
                Divider(
                  height: 32,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem('Phone', state.customerPhone, isDark),
              ],
            ),
          ),
          if (state.eventNotes.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surfaceColor,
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
                    'Special Requests',
                    style: GoogleFonts.jost(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.eventNotes,
                    style: TextStyle(
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          if (state.selectedDecorPackage != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surfaceColor,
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
                    'Decor Selection',
                    style: GoogleFonts.jost(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildReviewItem(
                    'Package',
                    state.selectedDecorPackage!.name,
                    isDark,
                  ),
                  if (state.selectedDecorAddons.isNotEmpty) ...[
                    Divider(
                      height: 24,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : null,
                    ),
                    _buildReviewItem(
                      'Add-ons',
                      state.selectedDecorAddons
                          .map((link) => link.addon.name)
                          .join(', '),
                      isDark,
                    ),
                  ],
                  if (state.selectedDecorCustomizationValues.isNotEmpty) ...[
                    Divider(
                      height: 24,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : null,
                    ),
                    ...state.selectedDecorCustomizationValues.map(
                      (customization) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildReviewItem(
                          customization.option.optionName,
                          customization.textValue,
                          isDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.grey[100]!,
              ),
            ),
            child: Column(
              children: [
                _buildReviewItem(
                  'Hall Rent',
                  'PKR ${state.hallRentTotal}',
                  isDark,
                ),
                Divider(
                  height: 24,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Menu (${state.selectedPackage?.pricePerHead ?? 0} x ${state.guestCount})',
                  'PKR ${state.menuSubtotal}',
                  isDark,
                ),
                if (state.selectedDecorPackage != null) ...[
                  Divider(
                    height: 24,
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                  ),
                  _buildReviewItem(
                    'Decor Base',
                    'PKR ${state.decorBaseTotal}',
                    isDark,
                  ),
                  Divider(
                    height: 24,
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                  ),
                  _buildReviewItem(
                    'Decor Add-ons',
                    'PKR ${state.decorAddonTotal}',
                    isDark,
                  ),
                  Divider(
                    height: 24,
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                  ),
                  _buildReviewItem(
                    'Decor Custom',
                    'PKR ${state.decorCustomizationTotal}',
                    isDark,
                  ),
                ],
                Divider(
                  height: 24,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Deposit Due (30%)',
                  'PKR ${state.depositAmount}',
                  isDark,
                ),
                Divider(
                  height: 24,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Remaining Balance',
                  'PKR ${state.remainingBalance}',
                  isDark,
                ),
                Divider(
                  height: 24,
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : null,
                ),
                _buildReviewItem(
                  'Total Estimate',
                  'PKR ${state.totalPrice}',
                  isDark,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: PlatformElevatedButton(
                  onPressed: () => controller.prevStep(),
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: surfaceColor,
                      foregroundColor: isDark ? Colors.white : Colors.grey[700],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  child: const Text('Edit Decor'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: PlatformElevatedButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () async {
                          final success = await controller.confirmBooking();
                          if (success && context.mounted) {
                            showPlatformDialog(
                              context: context,
                              builder: (dialogContext) => PlatformAlertDialog(
                                title: const Text('Booking Success!'),
                                content: Text(
                                  'Your request has been submitted with a deposit due of PKR ${state.depositAmount}. We will contact you shortly.',
                                ),
                                actions: [
                                  PlatformDialogAction(
                                    child: const Text('Done'),
                                    onPressed: () {
                                      Navigator.of(dialogContext).pop();
                                      context.go('/');
                                    },
                                  ),
                                ],
                              ),
                            );
                          }
                        },
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: goldColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(0, 56),
                    ),
                  ),
                  cupertino: (_, _) => CupertinoElevatedButtonData(
                    color: goldColor,
                    borderRadius: BorderRadius.circular(16),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: state.isSubmitting
                      ? const PlatformCircularProgressIndicator()
                      : const Text(
                          'Confirm Booking',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                state.error!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(String label, String value, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[500],
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ),
      ],
    );
  }
}
