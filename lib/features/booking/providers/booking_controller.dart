import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/repositories/venue_repository.dart';

part 'booking_controller.g.dart';

class BookingState {
  static const _unset = Object();

  final int step;
  final Hall? selectedHall;
  final DateTime? date;
  final String? slot; // 'lunch' or 'dinner'
  final int guestCount;
  final String customerName;
  final String customerPhone;
  final String? eventType;
  final String eventNotes;
  final MenuPackage? selectedPackage;
  final Map<String, List<String>> selectedDishes; // slotId -> list of dishIds
  final DecorPackage? selectedDecorPackage;
  final List<String> selectedDecorAddonIds;
  final Map<String, String> decorCustomizations; // optionId -> valueId/text
  final bool isSubmitting;
  final String? error;

  BookingState({
    this.step = 1,
    this.selectedHall,
    this.date,
    this.slot,
    this.guestCount = 100,
    this.customerName = '',
    this.customerPhone = '',
    this.eventType,
    this.eventNotes = '',
    this.selectedPackage,
    this.selectedDishes = const {},
    this.selectedDecorPackage,
    this.selectedDecorAddonIds = const [],
    this.decorCustomizations = const {},
    this.isSubmitting = false,
    this.error,
  });

  BookingState copyWith({
    int? step,
    Object? selectedHall = _unset,
    Object? date = _unset,
    Object? slot = _unset,
    int? guestCount,
    Object? customerName = _unset,
    Object? customerPhone = _unset,
    Object? eventType = _unset,
    Object? eventNotes = _unset,
    Object? selectedPackage = _unset,
    Map<String, List<String>>? selectedDishes,
    Object? selectedDecorPackage = _unset,
    List<String>? selectedDecorAddonIds,
    Map<String, String>? decorCustomizations,
    bool? isSubmitting,
    Object? error = _unset,
  }) {
    return BookingState(
      step: step ?? this.step,
      selectedHall: identical(selectedHall, _unset)
          ? this.selectedHall
          : selectedHall as Hall?,
      date: identical(date, _unset) ? this.date : date as DateTime?,
      slot: identical(slot, _unset) ? this.slot : slot as String?,
      guestCount: guestCount ?? this.guestCount,
      customerName: identical(customerName, _unset)
          ? this.customerName
          : customerName as String,
      customerPhone: identical(customerPhone, _unset)
          ? this.customerPhone
          : customerPhone as String,
      eventType: identical(eventType, _unset)
          ? this.eventType
          : eventType as String?,
      eventNotes: identical(eventNotes, _unset)
          ? this.eventNotes
          : eventNotes as String,
      selectedPackage: identical(selectedPackage, _unset)
          ? this.selectedPackage
          : selectedPackage as MenuPackage?,
      selectedDishes: selectedDishes ?? this.selectedDishes,
      selectedDecorPackage: identical(selectedDecorPackage, _unset)
          ? this.selectedDecorPackage
          : selectedDecorPackage as DecorPackage?,
      selectedDecorAddonIds:
          selectedDecorAddonIds ?? this.selectedDecorAddonIds,
      decorCustomizations: decorCustomizations ?? this.decorCustomizations,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: identical(error, _unset) ? this.error : error as String?,
    );
  }

  int get menuSubtotal => (selectedPackage?.pricePerHead ?? 0) * guestCount;
  int get hallRentTotal => selectedHall?.hallRent ?? 0;
  List<DecorPackageAddon> get selectedDecorAddons {
    final package = selectedDecorPackage;
    if (package == null) return const [];
    return package.addons
        .where((link) => selectedDecorAddonIds.contains(link.addon.id))
        .toList();
  }

  List<
    ({
      DecorCustomizationOption option,
      DecorCustomizationValue? value,
      String textValue,
      int priceDelta,
    })
  >
  get selectedDecorCustomizationValues {
    final package = selectedDecorPackage;
    if (package == null) return const [];

    final values =
        <
          ({
            DecorCustomizationOption option,
            DecorCustomizationValue? value,
            String textValue,
            int priceDelta,
          })
        >[];

    for (final option in package.customizationOptions) {
      final rawValue = decorCustomizations[option.id];
      if (rawValue == null || rawValue.trim().isEmpty) {
        continue;
      }

      if (option.optionType == 'text') {
        values.add((
          option: option,
          value: null,
          textValue: rawValue.trim(),
          priceDelta: 0,
        ));
        continue;
      }

      final selectedValue = _firstWhereOrNull(
        option.values,
        (value) => value.id == rawValue,
      );
      if (selectedValue != null) {
        values.add((
          option: option,
          value: selectedValue,
          textValue: selectedValue.valueLabel,
          priceDelta: selectedValue.priceDelta,
        ));
      }
    }

    return values;
  }

  List<DecorCustomizationOption> get missingRequiredDecorOptions {
    final package = selectedDecorPackage;
    if (package == null) return const [];
    return package.customizationOptions
        .where(
          (option) =>
              option.isRequired &&
              (decorCustomizations[option.id]?.trim().isEmpty ?? true),
        )
        .toList();
  }

  int get decorBaseTotal => selectedDecorPackage?.resolvedBasePrice ?? 0;
  int get decorAddonTotal =>
      selectedDecorAddons.fold(0, (sum, link) => sum + link.addon.extraPrice);
  int get decorCustomizationTotal => selectedDecorCustomizationValues.fold(
    0,
    (sum, item) => sum + item.priceDelta,
  );
  int get decorTotal => selectedDecorPackage == null
      ? 0
      : decorBaseTotal + decorAddonTotal + decorCustomizationTotal;
  int get totalPrice => hallRentTotal + menuSubtotal + decorTotal;
  int get depositAmount => (totalPrice * 0.3).round();
  int get remainingBalance => totalPrice - depositAmount;
}

T? _firstWhereOrNull<T>(Iterable<T> items, bool Function(T item) test) {
  for (final item in items) {
    if (test(item)) return item;
  }
  return null;
}

@riverpod
class BookingController extends _$BookingController {
  @override
  BookingState build() {
    final user = Supabase.instance.client.auth.currentUser;
    final fullName =
        user?.userMetadata?['full_name'] as String? ??
        user?.email?.split('@').first ??
        '';
    final phone =
        user?.phone ?? (user?.userMetadata?['phone_number'] as String?) ?? '';

    return BookingState(customerName: fullName, customerPhone: phone);
  }

  void nextStep() => state = state.copyWith(step: state.step + 1);
  void prevStep() => state = state.copyWith(step: state.step - 1);
  void goToStep(int step) => state = state.copyWith(step: step);

  void selectHall(Hall hall) =>
      state = state.copyWith(selectedHall: hall, slot: null, error: null);

  void setDate(DateTime date) =>
      state = state.copyWith(date: date, slot: null, error: null);

  void setSlot(String slot) => state = state.copyWith(slot: slot, error: null);

  void setGuestCount(int count) =>
      state = state.copyWith(guestCount: count < 0 ? 0 : count, error: null);

  void setCustomerName(String value) =>
      state = state.copyWith(customerName: value, error: null);

  void setCustomerPhone(String value) =>
      state = state.copyWith(customerPhone: value, error: null);

  void setEventType(String value) =>
      state = state.copyWith(eventType: value, error: null);

  void setEventNotes(String value) =>
      state = state.copyWith(eventNotes: value, error: null);

  void selectPackage(MenuPackage package) {
    state = state.copyWith(
      selectedPackage: package,
      selectedDishes: {}, // Reset selections when package changes
    );
  }

  void selectDecorPackage(DecorPackage? package) {
    state = state.copyWith(
      selectedDecorPackage: package,
      selectedDecorAddonIds: [],
      decorCustomizations: {},
      error: null,
    );
  }

  void toggleDecorAddon(String addonId) {
    final selectedIds = List<String>.from(state.selectedDecorAddonIds);
    if (selectedIds.contains(addonId)) {
      selectedIds.remove(addonId);
    } else {
      selectedIds.add(addonId);
    }
    state = state.copyWith(selectedDecorAddonIds: selectedIds, error: null);
  }

  void setDecorCustomization(String optionId, String value) {
    final customizations = Map<String, String>.from(state.decorCustomizations);
    if (value.trim().isEmpty) {
      customizations.remove(optionId);
    } else {
      customizations[optionId] = value;
    }
    state = state.copyWith(decorCustomizations: customizations, error: null);
  }

  void toggleDish(String slotId, String dishId, int maxQuantity) {
    final currentDishes = Map<String, List<String>>.from(state.selectedDishes);
    final selectedInSlot = List<String>.from(currentDishes[slotId] ?? []);

    if (selectedInSlot.contains(dishId)) {
      selectedInSlot.remove(dishId);
    } else if (selectedInSlot.length < maxQuantity) {
      selectedInSlot.add(dishId);
    }

    currentDishes[slotId] = selectedInSlot;
    state = state.copyWith(selectedDishes: currentDishes);
  }

  bool isStep3Valid() {
    final pkg = state.selectedPackage;
    if (pkg == null || pkg.slots == null) return false;

    for (final slot in pkg.slots!) {
      final selected = state.selectedDishes[slot.id] ?? [];
      if (selected.length != slot.quantity) return false;
    }
    return true;
  }

  bool isStep4Valid() {
    return state.missingRequiredDecorOptions.isEmpty;
  }

  bool isStep1Valid(SlotAvailability? availability) {
    final phoneDigits = state.customerPhone.replaceAll(RegExp(r'\D'), '');
    final hallCapacity = state.selectedHall?.capacity ?? 0;

    if (state.selectedHall == null ||
        state.date == null ||
        state.slot == null ||
        state.customerName.trim().isEmpty ||
        phoneDigits.length < 10 ||
        state.eventType == null ||
        state.guestCount <= 0) {
      return false;
    }

    if (hallCapacity > 0 && state.guestCount > hallCapacity) {
      return false;
    }

    if (availability == null || !availability.isAvailable(state.slot!)) {
      return false;
    }

    return true;
  }

  Future<bool> confirmBooking() async {
    if (state.isSubmitting) return false;

    state = state.copyWith(isSubmitting: true, error: null);

    try {
      final repo = ref.read(venueRepositoryProvider);
      final selections = state.selectedDishes.values
          .expand((element) => element)
          .toList();

      await repo.submitBooking(
        hallId: state.selectedHall!.id,
        customerName: state.customerName.trim(),
        customerPhone: state.customerPhone.trim(),
        eventType: state.eventType!,
        guestCount: state.guestCount,
        date: state.date!,
        slot: state.slot!,
        totalPrice: state.totalPrice,
        depositAmount: state.depositAmount,
        menuPackageId: state.selectedPackage!.id,
        selections: selections,
        decorPackageId: state.selectedDecorPackage?.id,
        decorAddonIds: state.selectedDecorAddonIds,
        decorCustomizations: _buildDecorCustomizationPayload(),
      );

      state = state.copyWith(isSubmitting: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
      return false;
    }
  }

  List<DecorCustomizationSubmission> _buildDecorCustomizationPayload() {
    final package = state.selectedDecorPackage;
    if (package == null) return const [];

    return package.customizationOptions
        .map((option) {
          final rawValue = state.decorCustomizations[option.id];
          if (rawValue == null || rawValue.trim().isEmpty) {
            return null;
          }

          if (option.optionType == 'text') {
            return DecorCustomizationSubmission(
              optionId: option.id,
              textValue: rawValue.trim(),
            );
          }

          return DecorCustomizationSubmission(
            optionId: option.id,
            valueId: rawValue,
          );
        })
        .whereType<DecorCustomizationSubmission>()
        .toList();
  }
}
