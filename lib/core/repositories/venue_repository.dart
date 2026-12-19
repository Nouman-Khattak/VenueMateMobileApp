import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plan_karo_app/core/models/models.dart';

part 'venue_repository.g.dart';

T? _firstWhereOrNull<T>(Iterable<T> items, bool Function(T item) test) {
  for (final item in items) {
    if (test(item)) {
      return item;
    }
  }
  return null;
}

class VenueRepository {
  final SupabaseClient _supabase;

  VenueRepository(this._supabase);

  Future<List<Venue>> getVenues() async {
    final response = await _supabase.from('venues').select().order('name');

    return (response as List).map((json) => Venue.fromJson(json)).toList();
  }

  Future<List<Venue>> searchVenues(String query) async {
    if (query.isEmpty) return getVenues();

    final response = await _supabase
        .from('venues')
        .select()
        .or('name.ilike.%$query%,city.ilike.%$query%')
        .order('name');

    return (response as List).map((json) => Venue.fromJson(json)).toList();
  }

  Future<List<String>> getCities() async {
    final response = await _supabase.from('venues').select('city');
    final cities = (response as List)
        .map((row) => row['city'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
    cities.sort();
    return cities;
  }

  Future<List<Hall>> getVenueHalls(String venueId) async {
    final response = await _supabase
        .from('halls')
        .select()
        .eq('venue_id', venueId)
        .order('name');

    return (response as List).map((json) => Hall.fromJson(json)).toList();
  }

  Future<List<Hall>> getAllHalls() async {
    final response = await _supabase.from('halls').select().order('name');
    return (response as List).map((json) => Hall.fromJson(json)).toList();
  }

  Future<Set<String>> getFullyBookedHallIds(DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final response = await _supabase
        .from('hall_slots')
        .select('hall_id, slot')
        .eq('date', dateStr);

    final bookedSlotsByHall = <String, Set<String>>{};
    for (final row in response as List) {
      final hallId = row['hall_id'] as String?;
      final slot = row['slot'] as String?;
      if (hallId == null || slot == null) {
        continue;
      }
      bookedSlotsByHall.putIfAbsent(hallId, () => <String>{}).add(slot);
    }

    return bookedSlotsByHall.entries
        .where((entry) => entry.value.length >= 2)
        .map((entry) => entry.key)
        .toSet();
  }

  Future<SlotAvailability> getHallAvailability(
    String hallId,
    DateTime date,
  ) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final response = await _supabase
        .from('hall_slots')
        .select('slot')
        .eq('hall_id', hallId)
        .eq('date', dateStr);

    final slots = (response as List)
        .map((row) => row['slot'] as String? ?? '')
        .toSet();

    return SlotAvailability(
      lunchAvailable: !slots.contains('lunch'),
      dinnerAvailable: !slots.contains('dinner'),
    );
  }

  Future<
    ({
      List<MenuCategory> categories,
      List<MenuItem> items,
      List<MenuPackage> packages,
      List<DecorPackage> decorPackages,
    })
  >
  getVenueMenuData(String venueId) async {
    final futures = await Future.wait<dynamic>([
      _supabase.from('menu_categories').select().order('name'),
      _supabase
          .from('menu_items')
          .select('*, category:menu_categories(*)')
          .eq('venue_id', venueId),
      _supabase
          .from('menu_packages')
          .select('*, slots:package_slots(*, category:menu_categories(*))')
          .eq('venue_id', venueId),
      _getVenueDecorPackages(venueId),
    ]);

    final categories = (futures[0] as List)
        .map((json) => MenuCategory.fromJson(json))
        .toList();

    final items = (futures[1] as List)
        .map((json) => MenuItem.fromJson(json))
        .toList();

    final packages = (futures[2] as List)
        .map((json) => MenuPackage.fromJson(json))
        .toList();

    return (
      categories: categories,
      items: items,
      packages: packages,
      decorPackages: futures[3] as List<DecorPackage>,
    );
  }

  Future<List<DecorPackage>> _getVenueDecorPackages(String venueId) async {
    final List<dynamic> packageRows;

    try {
      packageRows =
          await _supabase
                  .from('decor_packages')
                  .select()
                  .eq('venue_id', venueId)
                  .eq('status', 'active')
                  .order('name')
              as List<dynamic>;
    } catch (_) {
      return [];
    }

    final packageIds = packageRows
        .map((row) => (row as Map<String, dynamic>)['id'] as String?)
        .whereType<String>()
        .toList();

    if (packageIds.isEmpty) {
      return [];
    }

    try {
      final futures = await Future.wait([
        _supabase
            .from('decor_package_items')
            .select()
            .inFilter('package_id', packageIds)
            .order('display_order'),
        _supabase
            .from('decor_package_addons')
            .select()
            .inFilter('package_id', packageIds)
            .order('display_order'),
        _supabase
            .from('decor_customization_options')
            .select()
            .inFilter('package_id', packageIds)
            .order('display_order'),
      ]);

      final packageItems = futures[0] as List<dynamic>;
      final packageAddons = futures[1] as List<dynamic>;
      final customizationOptions = futures[2] as List<dynamic>;

      final itemIds = packageItems
          .map((row) => (row as Map<String, dynamic>)['item_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();
      final addonIds = packageAddons
          .map((row) => (row as Map<String, dynamic>)['addon_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();
      final optionIds = customizationOptions
          .map((row) => (row as Map<String, dynamic>)['id'] as String?)
          .whereType<String>()
          .toList();

      final detailFutures = await Future.wait<dynamic>([
        itemIds.isEmpty
            ? Future<List<dynamic>>.value([])
            : _supabase
                  .from('decor_items')
                  .select()
                  .inFilter('id', itemIds)
                  .eq('is_active', true),
        addonIds.isEmpty
            ? Future<List<dynamic>>.value([])
            : _supabase
                  .from('decor_addons')
                  .select()
                  .inFilter('id', addonIds)
                  .eq('is_active', true),
        optionIds.isEmpty
            ? Future<List<dynamic>>.value([])
            : _supabase
                  .from('decor_customization_values')
                  .select()
                  .inFilter('option_id', optionIds)
                  .eq('is_active', true)
                  .order('display_order'),
      ]);

      final itemsById = {
        for (final item in detailFutures[0] as List<dynamic>)
          (item as Map<String, dynamic>)['id'] as String: item,
      };
      final addonsById = {
        for (final addon in detailFutures[1] as List<dynamic>)
          (addon as Map<String, dynamic>)['id'] as String: addon,
      };
      final valuesByOptionId = <String, List<Map<String, dynamic>>>{};

      for (final value in detailFutures[2] as List<dynamic>) {
        final row = value as Map<String, dynamic>;
        final optionId = row['option_id'] as String?;
        if (optionId == null) continue;
        valuesByOptionId.putIfAbsent(optionId, () => []).add(row);
      }

      return packageRows.map((rawPackage) {
        final package = Map<String, dynamic>.from(
          rawPackage as Map<String, dynamic>,
        );
        final packageId = package['id'] as String;

        package['items'] = packageItems
            .where(
              (link) =>
                  (link as Map<String, dynamic>)['package_id'] == packageId,
            )
            .map((link) {
              final row = Map<String, dynamic>.from(
                link as Map<String, dynamic>,
              );
              row['item'] = itemsById[row['item_id']];
              return row;
            })
            .where((link) => link['item'] != null)
            .toList();

        package['addons'] = packageAddons
            .where(
              (link) =>
                  (link as Map<String, dynamic>)['package_id'] == packageId,
            )
            .map((link) {
              final row = Map<String, dynamic>.from(
                link as Map<String, dynamic>,
              );
              row['addon'] = addonsById[row['addon_id']];
              return row;
            })
            .where((link) => link['addon'] != null)
            .toList();

        package['customization_options'] = customizationOptions
            .where(
              (option) =>
                  (option as Map<String, dynamic>)['package_id'] == packageId,
            )
            .map((option) {
              final row = Map<String, dynamic>.from(
                option as Map<String, dynamic>,
              );
              row['values'] = valuesByOptionId[row['id']] ?? const [];
              return row;
            })
            .toList();

        return DecorPackage.fromJson(package);
      }).toList();
    } catch (_) {
      return packageRows
          .map(
            (row) => DecorPackage.fromJson(
              Map<String, dynamic>.from(row as Map<String, dynamic>),
            ),
          )
          .toList();
    }
  }

  Future<void> submitBooking({
    required String hallId,
    required String customerName,
    required String customerPhone,
    required String eventType, // e.g. 'Wedding'
    required int guestCount,
    required DateTime date,
    required String slot, // 'lunch' or 'dinner'
    required int totalPrice,
    required int depositAmount,
    required String menuPackageId,
    required List<String> selections,
    String? decorPackageId,
    List<String> decorAddonIds = const [],
    List<DecorCustomizationSubmission> decorCustomizations = const [],
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User must be logged in');

    final dateStr = DateFormat('yyyy-MM-dd').format(date);

    // 0. Pre-check availability
    final existingSlot = await _supabase
        .from('hall_slots')
        .select('id')
        .eq('hall_id', hallId)
        .eq('date', dateStr)
        .eq('slot', slot)
        .maybeSingle();

    if (existingSlot != null) {
      throw Exception('This slot was just taken. Please choose another.');
    }

    final hall = await _supabase
        .from('halls')
        .select('id, venue_id, hall_rent')
        .eq('id', hallId)
        .single();
    final menuPackage = await _supabase
        .from('menu_packages')
        .select('id, venue_id, price_per_head')
        .eq('id', menuPackageId)
        .single();

    if (menuPackage['venue_id'] != hall['venue_id']) {
      throw Exception('Selected menu package is not available for this hall.');
    }

    final decorPricing = decorPackageId == null || decorPackageId.isEmpty
        ? null
        : await _resolveDecorPricing(
            venueId: hall['venue_id'] as String,
            packageId: decorPackageId,
            selectedAddonIds: decorAddonIds,
            selectedCustomizations: decorCustomizations,
          );
    final resolvedTotalPrice =
        ((hall['hall_rent'] as num?)?.toInt() ?? 0) +
        (((menuPackage['price_per_head'] as num?)?.toInt() ?? 0) * guestCount) +
        (decorPricing?.finalDecorTotal ?? 0);
    final resolvedDepositAmount = (resolvedTotalPrice * 0.3).round();

    // 1. Insert Booking
    final booking = await _supabase
        .from('bookings')
        .insert({
          'hall_id': hallId,
          'user_id': user.id,
          'customer_name': customerName,
          'customer_phone': customerPhone,
          'event_type': eventType,
          'guest_count': guestCount,
          'date': dateStr,
          'slot': slot,
          'total_price': resolvedTotalPrice,
          'deposit_amount': resolvedDepositAmount,
          'menu_package_id': menuPackageId,
          'decor_package_id': decorPricing?.packageId,
          'status': 'pending',
          'payment_status': 'unpaid',
        })
        .select('id')
        .single();

    final bookingId = booking['id'] as String;

    // 2. Insert Selections
    if (selections.isNotEmpty) {
      final selectionRows = selections
          .map((itemId) => {'booking_id': bookingId, 'menu_item_id': itemId})
          .toList();

      await _supabase.from('booking_menu_selections').insert(selectionRows);
    }

    if (decorPricing != null) {
      final bookingDecor = await _supabase
          .from('booking_decor_selections')
          .insert({
            'booking_id': bookingId,
            'decor_package_id': decorPricing.packageId,
            'package_name': decorPricing.packageName,
            'base_price': decorPricing.basePrice,
            'addons_total': decorPricing.addonsTotal,
            'customization_total': decorPricing.customizationTotal,
            'final_decor_total': decorPricing.finalDecorTotal,
          })
          .select('id')
          .single();

      final bookingDecorSelectionId = bookingDecor['id'] as String;

      if (decorPricing.addons.isNotEmpty) {
        await _supabase
            .from('booking_decor_addons')
            .insert(
              decorPricing.addons
                  .map(
                    (addon) => {
                      'booking_decor_selection_id': bookingDecorSelectionId,
                      'decor_addon_id': addon.id,
                      'addon_name': addon.name,
                      'category': addon.category,
                      'price': addon.price,
                    },
                  )
                  .toList(),
            );
      }

      if (decorPricing.customizations.isNotEmpty) {
        await _supabase
            .from('booking_decor_customizations')
            .insert(
              decorPricing.customizations
                  .map(
                    (customization) => {
                      'booking_decor_selection_id': bookingDecorSelectionId,
                      'customization_option_id': customization.optionId,
                      'customization_value_id': customization.valueId,
                      'option_name': customization.optionName,
                      'selected_value': customization.selectedValue,
                      'price_delta': customization.priceDelta,
                    },
                  )
                  .toList(),
            );
      }
    }
  }

  Future<_DecorPricing> _resolveDecorPricing({
    required String venueId,
    required String packageId,
    required List<String> selectedAddonIds,
    required List<DecorCustomizationSubmission> selectedCustomizations,
  }) async {
    final decorPackage = await _supabase
        .from('decor_packages')
        .select('id, venue_id, name, price, base_price, status')
        .eq('id', packageId)
        .single();

    if (decorPackage['venue_id'] != venueId ||
        decorPackage['status'] != 'active') {
      throw Exception('Selected decor package is not available for this hall.');
    }

    final futures = await Future.wait([
      _supabase
          .from('decor_package_addons')
          .select('addon_id')
          .eq('package_id', packageId),
      _supabase
          .from('decor_customization_options')
          .select('id, option_name, option_type, is_required')
          .eq('package_id', packageId),
    ]);
    final packageAddons = futures[0] as List<dynamic>;
    final customizationOptions = futures[1] as List<dynamic>;

    final availableAddonIds = packageAddons
        .map((link) => (link as Map<String, dynamic>)['addon_id'] as String?)
        .whereType<String>()
        .toList();
    final availableAddons = availableAddonIds.isEmpty
        ? <dynamic>[]
        : await _supabase
                  .from('decor_addons')
                  .select('id, name, category, extra_price, is_active')
                  .inFilter('id', availableAddonIds)
                  .eq('is_active', true)
              as List<dynamic>;

    final uniqueAddonIds = selectedAddonIds.toSet().toList();
    final selectedAddons = uniqueAddonIds.map((addonId) {
      return _firstWhereOrNull(
        availableAddons.cast<Map<String, dynamic>>(),
        (addon) => addon['id'] == addonId,
      );
    }).toList();

    if (selectedAddons.any((addon) => addon == null)) {
      throw Exception(
        'One or more selected decor add-ons are not available for this package.',
      );
    }

    final optionIds = customizationOptions
        .map((option) => (option as Map<String, dynamic>)['id'] as String?)
        .whereType<String>()
        .toList();
    final submittedOptionIds = selectedCustomizations
        .map((item) => item.optionId)
        .toList();

    if (submittedOptionIds.toSet().length != submittedOptionIds.length) {
      throw Exception(
        'Duplicate decor customization selections were submitted.',
      );
    }

    if (submittedOptionIds.any((optionId) => !optionIds.contains(optionId))) {
      throw Exception(
        'One or more decor customization selections are not available for this package.',
      );
    }

    final customizationValues = optionIds.isEmpty
        ? <dynamic>[]
        : await _supabase
                  .from('decor_customization_values')
                  .select('id, option_id, value_label, price_delta, is_active')
                  .inFilter('option_id', optionIds)
                  .eq('is_active', true)
              as List<dynamic>;
    final resolvedCustomizations = <_DecorCustomizationPricing>[];

    for (final rawOption in customizationOptions) {
      final option = rawOption as Map<String, dynamic>;
      final submitted = _firstWhereOrNull(
        selectedCustomizations,
        (item) => item.optionId == option['id'],
      );

      if (option['is_required'] == true && submitted == null) {
        throw Exception(
          '${option['option_name']} is required for this decor package.',
        );
      }

      if (submitted == null) {
        continue;
      }

      if (option['option_type'] == 'text') {
        final textValue = submitted.textValue?.trim();
        if (option['is_required'] == true &&
            (textValue == null || textValue.isEmpty)) {
          throw Exception(
            '${option['option_name']} is required for this decor package.',
          );
        }

        if (textValue != null && textValue.isNotEmpty) {
          resolvedCustomizations.add(
            _DecorCustomizationPricing(
              optionId: option['id'] as String,
              optionName: option['option_name'] as String? ?? 'Customization',
              selectedValue: textValue,
              priceDelta: 0,
            ),
          );
        }
        continue;
      }

      final selectedValue = _firstWhereOrNull(
        customizationValues.cast<Map<String, dynamic>>(),
        (value) =>
            value['option_id'] == option['id'] &&
            value['id'] == submitted.valueId &&
            value['is_active'] == true,
      );

      if (selectedValue == null) {
        throw Exception('${option['option_name']} has an invalid selection.');
      }

      resolvedCustomizations.add(
        _DecorCustomizationPricing(
          optionId: option['id'] as String,
          valueId: selectedValue['id'] as String,
          optionName: option['option_name'] as String? ?? 'Customization',
          selectedValue: selectedValue['value_label'] as String? ?? '',
          priceDelta: (selectedValue['price_delta'] as num?)?.toInt() ?? 0,
        ),
      );
    }

    final basePrice =
        (decorPackage['base_price'] as num?)?.toInt() ??
        (decorPackage['price'] as num?)?.toInt() ??
        0;
    final addons = selectedAddons
        .whereType<Map<String, dynamic>>()
        .map(
          (addon) => _DecorAddonPricing(
            id: addon['id'] as String,
            name: addon['name'] as String? ?? 'Decor add-on',
            category: addon['category'] as String? ?? 'Decor',
            price: (addon['extra_price'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
    final addonsTotal = addons.fold(0, (sum, addon) => sum + addon.price);
    final customizationTotal = resolvedCustomizations.fold(
      0,
      (sum, customization) => sum + customization.priceDelta,
    );

    return _DecorPricing(
      packageId: decorPackage['id'] as String,
      packageName: decorPackage['name'] as String? ?? 'Decor package',
      basePrice: basePrice,
      addons: addons,
      addonsTotal: addonsTotal,
      customizations: resolvedCustomizations,
      customizationTotal: customizationTotal,
      finalDecorTotal: basePrice + addonsTotal + customizationTotal,
    );
  }
}

class _DecorPricing {
  final String packageId;
  final String packageName;
  final int basePrice;
  final List<_DecorAddonPricing> addons;
  final int addonsTotal;
  final List<_DecorCustomizationPricing> customizations;
  final int customizationTotal;
  final int finalDecorTotal;

  const _DecorPricing({
    required this.packageId,
    required this.packageName,
    required this.basePrice,
    required this.addons,
    required this.addonsTotal,
    required this.customizations,
    required this.customizationTotal,
    required this.finalDecorTotal,
  });
}

class _DecorAddonPricing {
  final String id;
  final String name;
  final String category;
  final int price;

  const _DecorAddonPricing({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
  });
}

class _DecorCustomizationPricing {
  final String optionId;
  final String? valueId;
  final String optionName;
  final String selectedValue;
  final int priceDelta;

  const _DecorCustomizationPricing({
    required this.optionId,
    this.valueId,
    required this.optionName,
    required this.selectedValue,
    required this.priceDelta,
  });
}

@riverpod
VenueRepository venueRepository(Ref ref) {
  return VenueRepository(Supabase.instance.client);
}

@riverpod
Future<List<Venue>> venues(Ref ref) {
  return ref.watch(venueRepositoryProvider).getVenues();
}

@riverpod
Future<List<Hall>> venueHalls(Ref ref, String venueId) {
  return ref.watch(venueRepositoryProvider).getVenueHalls(venueId);
}

@riverpod
Future<
  ({
    List<MenuCategory> categories,
    List<MenuItem> items,
    List<MenuPackage> packages,
    List<DecorPackage> decorPackages,
  })
>
venueMenuData(Ref ref, String venueId) {
  return ref.watch(venueRepositoryProvider).getVenueMenuData(venueId);
}

@riverpod
Future<List<Venue>> searchVenues(Ref ref, String query) {
  return ref.watch(venueRepositoryProvider).searchVenues(query);
}

@riverpod
Future<List<String>> venueCities(Ref ref) {
  return ref.watch(venueRepositoryProvider).getCities();
}

final hallAvailabilityProvider = FutureProvider.autoDispose
    .family<SlotAvailability, ({String hallId, DateTime date})>((ref, params) {
      return ref
          .watch(venueRepositoryProvider)
          .getHallAvailability(params.hallId, params.date);
    });

final allHallsProvider = FutureProvider<List<Hall>>((ref) {
  return ref.watch(venueRepositoryProvider).getAllHalls();
});

final fullyBookedHallsByDateProvider =
    FutureProvider.family<Set<String>, DateTime>((ref, date) {
      return ref.watch(venueRepositoryProvider).getFullyBookedHallIds(date);
    });
