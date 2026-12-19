import 'dart:math' as math;

List<Map<String, dynamic>> _jsonObjectList(dynamic value) {
  if (value == null) {
    return const [];
  }

  if (value is Map<String, dynamic>) {
    return [value];
  }

  if (value is List) {
    return value.whereType<Map<String, dynamic>>().toList();
  }

  return const [];
}

Map<String, dynamic>? _firstJsonObject(dynamic value) {
  final objects = _jsonObjectList(value);
  return objects.isEmpty ? null : objects.first;
}

class Venue {
  final String id;
  final String name;
  final String? description;
  final String? location;
  final String? city;
  final String? imageUrl;

  const Venue({
    required this.id,
    required this.name,
    this.description,
    this.location,
    this.city,
    this.imageUrl,
  });

  factory Venue.fromJson(Map<String, dynamic> json) => Venue(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    location: json['address'] as String?,
    city: json['city'] as String?,
    imageUrl: json['cover_image'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'location': location,
    'city': city,
    'cover_image': imageUrl,
  };

  Venue copyWith({
    String? id,
    String? name,
    String? description,
    String? location,
    String? city,
    String? imageUrl,
  }) {
    return Venue(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      location: location ?? this.location,
      city: city ?? this.city,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

class Hall {
  final String id;
  final String venueId;
  final String name;
  final int capacity;
  final int hallRent;
  final String? imageUrl;
  final List<String> facilities;
  final List<String> gallery;
  final String? location;
  final String? city;
  final Venue? venue;

  const Hall({
    required this.id,
    required this.venueId,
    required this.name,
    required this.capacity,
    required this.hallRent,
    this.imageUrl,
    this.facilities = const [],
    this.gallery = const [],
    this.location,
    this.city,
    this.venue,
  });

  factory Hall.fromJson(Map<String, dynamic> json) => Hall(
    id: json['id'] as String,
    venueId: json['venue_id'] as String,
    name: json['name'] as String,
    capacity: (json['capacity'] as num?)?.toInt() ?? 0,
    hallRent: (json['hall_rent'] as num).toInt(),
    imageUrl: json['image_url'] as String?,
    facilities: (json['facilities'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => item as String)
        .toList(),
    gallery: (json['gallery'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => item as String)
        .toList(),
    location: json['address'] as String?,
    city: json['city'] as String?,
    venue: json['venues'] != null
        ? Venue.fromJson(json['venues'] as Map<String, dynamic>)
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'venue_id': venueId,
    'name': name,
    'capacity': capacity,
    'hall_rent': hallRent,
    'image_url': imageUrl,
    'facilities': facilities,
    'gallery': gallery,
    'address': location,
    'city': city,
  };
}

class SlotAvailability {
  final bool lunchAvailable;
  final bool dinnerAvailable;

  const SlotAvailability({
    this.lunchAvailable = true,
    this.dinnerAvailable = true,
  });

  bool isAvailable(String slot) {
    return switch (slot) {
      'lunch' => lunchAvailable,
      'dinner' => dinnerAvailable,
      _ => false,
    };
  }
}

class MenuCategory {
  final String id;
  final String name;
  final String? description;

  const MenuCategory({required this.id, required this.name, this.description});

  factory MenuCategory.fromJson(Map<String, dynamic> json) => MenuCategory(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
  };
}

class MenuItem {
  final String id;
  final String categoryId;
  final String name;
  final String? description;
  final String? imageUrl;
  final MenuCategory? category;

  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    this.description,
    this.imageUrl,
    this.category,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    id: json['id'] as String,
    categoryId: json['category_id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    imageUrl: json['image_url'] as String?,
    category: json['category'] != null
        ? MenuCategory.fromJson(json['category'] as Map<String, dynamic>)
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'category_id': categoryId,
    'name': name,
    'description': description,
    'image_url': imageUrl,
  };
}

class PackageSlot {
  final String id;
  final String packageId;
  final String categoryId;
  final int quantity;
  final MenuCategory? category;

  const PackageSlot({
    required this.id,
    required this.packageId,
    required this.categoryId,
    required this.quantity,
    this.category,
  });

  factory PackageSlot.fromJson(Map<String, dynamic> json) => PackageSlot(
    id: json['id'] as String,
    packageId: json['package_id'] as String,
    categoryId: json['category_id'] as String,
    quantity: (json['quantity'] as num).toInt(),
    category: json['category'] != null
        ? MenuCategory.fromJson(json['category'] as Map<String, dynamic>)
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'package_id': packageId,
    'category_id': categoryId,
    'quantity': quantity,
  };

  PackageSlot copyWith({
    String? id,
    String? packageId,
    String? categoryId,
    int? quantity,
    MenuCategory? category,
  }) {
    return PackageSlot(
      id: id ?? this.id,
      packageId: packageId ?? this.packageId,
      categoryId: categoryId ?? this.categoryId,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
    );
  }
}

class MenuPackage {
  final String id;
  final String venueId;
  final String name;
  final int pricePerHead;
  final String? description;
  final List<PackageSlot>? slots;

  const MenuPackage({
    required this.id,
    required this.venueId,
    required this.name,
    required this.pricePerHead,
    this.description,
    this.slots,
  });

  factory MenuPackage.fromJson(Map<String, dynamic> json) => MenuPackage(
    id: json['id'] as String,
    venueId: json['venue_id'] as String,
    name: json['name'] as String,
    pricePerHead: (json['price_per_head'] as num).toInt(),
    description: json['description'] as String?,
    slots: (json['slots'] as List?)
        ?.map((e) => PackageSlot.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'venue_id': venueId,
    'name': name,
    'price_per_head': pricePerHead,
    'description': description,
  };

  MenuPackage copyWith({
    String? id,
    String? venueId,
    String? name,
    int? pricePerHead,
    String? description,
    List<PackageSlot>? slots,
  }) {
    return MenuPackage(
      id: id ?? this.id,
      venueId: venueId ?? this.venueId,
      name: name ?? this.name,
      pricePerHead: pricePerHead ?? this.pricePerHead,
      description: description ?? this.description,
      slots: slots ?? this.slots,
    );
  }
}

class DecorPackage {
  final String id;
  final String venueId;
  final String name;
  final String? description;
  final int price;
  final String? imageUrl;
  final String? themeType;
  final String? suitableEventType;
  final int basePrice;
  final String? coverImageUrl;
  final String? shortDescription;
  final String status;
  final List<String> galleryImages;
  final List<DecorPackageItem> items;
  final List<DecorPackageAddon> addons;
  final List<DecorCustomizationOption> customizationOptions;
  final DateTime? createdAt;

  const DecorPackage({
    required this.id,
    required this.venueId,
    required this.name,
    this.description,
    this.price = 0,
    this.imageUrl,
    this.themeType,
    this.suitableEventType,
    this.basePrice = 0,
    this.coverImageUrl,
    this.shortDescription,
    this.status = 'active',
    this.galleryImages = const [],
    this.items = const [],
    this.addons = const [],
    this.customizationOptions = const [],
    this.createdAt,
  });

  factory DecorPackage.fromJson(Map<String, dynamic> json) => DecorPackage(
    id: json['id'] as String,
    venueId: json['venue_id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    price:
        (json['price'] as num?)?.toInt() ??
        (json['base_price'] as num?)?.toInt() ??
        0,
    imageUrl: (json['image_url'] ?? json['cover_image_url']) as String?,
    themeType: json['theme_type'] as String?,
    suitableEventType: json['suitable_event_type'] as String?,
    basePrice:
        (json['base_price'] as num?)?.toInt() ??
        (json['price'] as num?)?.toInt() ??
        0,
    coverImageUrl: (json['cover_image_url'] ?? json['image_url']) as String?,
    shortDescription:
        (json['short_description'] ?? json['description']) as String?,
    status: json['status'] as String? ?? 'active',
    galleryImages: (json['gallery_images'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(),
    items: (json['items'] as List<dynamic>? ?? const [])
        .map((item) => DecorPackageItem.fromJson(item as Map<String, dynamic>))
        .toList(),
    addons: (json['addons'] as List<dynamic>? ?? const [])
        .map(
          (addon) => DecorPackageAddon.fromJson(addon as Map<String, dynamic>),
        )
        .toList(),
    customizationOptions:
        (json['customization_options'] as List<dynamic>? ??
                json['customizationOptions'] as List<dynamic>? ??
                const [])
            .map(
              (option) => DecorCustomizationOption.fromJson(
                option as Map<String, dynamic>,
              ),
            )
            .toList(),
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'] as String)
        : null,
  );

  int get resolvedBasePrice => basePrice > 0 ? basePrice : price;

  String? get displayImageUrl =>
      coverImageUrl ??
      imageUrl ??
      (galleryImages.isNotEmpty ? galleryImages.first : null);
}

class DecorItem {
  final String id;
  final String venueId;
  final String name;
  final String category;
  final String? description;
  final String? imageUrl;
  final bool isActive;

  const DecorItem({
    required this.id,
    required this.venueId,
    required this.name,
    required this.category,
    this.description,
    this.imageUrl,
    this.isActive = true,
  });

  factory DecorItem.fromJson(Map<String, dynamic> json) => DecorItem(
    id: json['id'] as String? ?? '',
    venueId: json['venue_id'] as String? ?? '',
    name: json['name'] as String? ?? 'Decor item',
    category: json['category'] as String? ?? 'Decor',
    description: json['description'] as String?,
    imageUrl: json['image_url'] as String?,
    isActive: json['is_active'] as bool? ?? true,
  );
}

class DecorPackageItem {
  final String id;
  final String packageId;
  final String itemId;
  final int displayOrder;
  final String? includedNote;
  final DecorItem item;

  const DecorPackageItem({
    required this.id,
    required this.packageId,
    required this.itemId,
    this.displayOrder = 0,
    this.includedNote,
    required this.item,
  });

  factory DecorPackageItem.fromJson(Map<String, dynamic> json) {
    final itemJson =
        (json['item'] ?? json['decor_items']) as Map<String, dynamic>?;
    return DecorPackageItem(
      id: json['id'] as String,
      packageId: json['package_id'] as String,
      itemId: json['item_id'] as String,
      displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
      includedNote: json['included_note'] as String?,
      item: DecorItem.fromJson(itemJson ?? const <String, dynamic>{}),
    );
  }
}

class DecorAddon {
  final String id;
  final String venueId;
  final String name;
  final String category;
  final String? description;
  final int extraPrice;
  final String? imageUrl;
  final bool isActive;

  const DecorAddon({
    required this.id,
    required this.venueId,
    required this.name,
    required this.category,
    this.description,
    this.extraPrice = 0,
    this.imageUrl,
    this.isActive = true,
  });

  factory DecorAddon.fromJson(Map<String, dynamic> json) => DecorAddon(
    id: json['id'] as String? ?? '',
    venueId: json['venue_id'] as String? ?? '',
    name: json['name'] as String? ?? 'Decor add-on',
    category: json['category'] as String? ?? 'Decor',
    description: json['description'] as String?,
    extraPrice: (json['extra_price'] as num?)?.toInt() ?? 0,
    imageUrl: json['image_url'] as String?,
    isActive: json['is_active'] as bool? ?? true,
  );
}

class DecorPackageAddon {
  final String id;
  final String packageId;
  final String addonId;
  final int displayOrder;
  final DecorAddon addon;

  const DecorPackageAddon({
    required this.id,
    required this.packageId,
    required this.addonId,
    this.displayOrder = 0,
    required this.addon,
  });

  factory DecorPackageAddon.fromJson(Map<String, dynamic> json) {
    final addonJson =
        (json['addon'] ?? json['decor_addons']) as Map<String, dynamic>?;
    return DecorPackageAddon(
      id: json['id'] as String,
      packageId: json['package_id'] as String,
      addonId: json['addon_id'] as String,
      displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
      addon: DecorAddon.fromJson(addonJson ?? const <String, dynamic>{}),
    );
  }
}

class DecorCustomizationValue {
  final String id;
  final String optionId;
  final String valueLabel;
  final int priceDelta;
  final int displayOrder;
  final bool isActive;

  const DecorCustomizationValue({
    required this.id,
    required this.optionId,
    required this.valueLabel,
    this.priceDelta = 0,
    this.displayOrder = 0,
    this.isActive = true,
  });

  factory DecorCustomizationValue.fromJson(Map<String, dynamic> json) =>
      DecorCustomizationValue(
        id: json['id'] as String,
        optionId: json['option_id'] as String,
        valueLabel: json['value_label'] as String? ?? '',
        priceDelta: (json['price_delta'] as num?)?.toInt() ?? 0,
        displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
        isActive: json['is_active'] as bool? ?? true,
      );
}

class DecorCustomizationOption {
  final String id;
  final String packageId;
  final String optionName;
  final String optionType;
  final bool isRequired;
  final int displayOrder;
  final List<DecorCustomizationValue> values;

  const DecorCustomizationOption({
    required this.id,
    required this.packageId,
    required this.optionName,
    this.optionType = 'select',
    this.isRequired = false,
    this.displayOrder = 0,
    this.values = const [],
  });

  factory DecorCustomizationOption.fromJson(
    Map<String, dynamic> json,
  ) => DecorCustomizationOption(
    id: json['id'] as String,
    packageId: json['package_id'] as String,
    optionName: json['option_name'] as String? ?? 'Customization',
    optionType: json['option_type'] as String? ?? 'select',
    isRequired: json['is_required'] as bool? ?? false,
    displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
    values: (json['values'] as List<dynamic>? ?? const [])
        .map(
          (value) =>
              DecorCustomizationValue.fromJson(value as Map<String, dynamic>),
        )
        .toList(),
  );
}

class DecorCustomizationSubmission {
  final String optionId;
  final String? valueId;
  final String? textValue;

  const DecorCustomizationSubmission({
    required this.optionId,
    this.valueId,
    this.textValue,
  });
}

class BookingDecorAddon {
  final String id;
  final String addonName;
  final String category;
  final int price;

  const BookingDecorAddon({
    required this.id,
    required this.addonName,
    required this.category,
    this.price = 0,
  });

  factory BookingDecorAddon.fromJson(Map<String, dynamic> json) =>
      BookingDecorAddon(
        id: json['id'] as String,
        addonName: json['addon_name'] as String? ?? 'Decor add-on',
        category: json['category'] as String? ?? 'Decor',
        price: (json['price'] as num?)?.toInt() ?? 0,
      );
}

class BookingDecorCustomization {
  final String id;
  final String optionName;
  final String selectedValue;
  final int priceDelta;

  const BookingDecorCustomization({
    required this.id,
    required this.optionName,
    required this.selectedValue,
    this.priceDelta = 0,
  });

  factory BookingDecorCustomization.fromJson(Map<String, dynamic> json) =>
      BookingDecorCustomization(
        id: json['id'] as String,
        optionName: json['option_name'] as String? ?? 'Customization',
        selectedValue: json['selected_value'] as String? ?? '',
        priceDelta: (json['price_delta'] as num?)?.toInt() ?? 0,
      );
}

class BookingDecorSelection {
  final String id;
  final String bookingId;
  final String decorPackageId;
  final String packageName;
  final int basePrice;
  final int addonsTotal;
  final int customizationTotal;
  final int finalDecorTotal;
  final List<BookingDecorAddon> addons;
  final List<BookingDecorCustomization> customizations;

  const BookingDecorSelection({
    required this.id,
    required this.bookingId,
    required this.decorPackageId,
    required this.packageName,
    this.basePrice = 0,
    this.addonsTotal = 0,
    this.customizationTotal = 0,
    this.finalDecorTotal = 0,
    this.addons = const [],
    this.customizations = const [],
  });

  factory BookingDecorSelection.fromJson(Map<String, dynamic> json) =>
      BookingDecorSelection(
        id: json['id'] as String,
        bookingId: json['booking_id'] as String,
        decorPackageId: json['decor_package_id'] as String,
        packageName: json['package_name'] as String? ?? 'Decor package',
        basePrice: (json['base_price'] as num?)?.toInt() ?? 0,
        addonsTotal: (json['addons_total'] as num?)?.toInt() ?? 0,
        customizationTotal: (json['customization_total'] as num?)?.toInt() ?? 0,
        finalDecorTotal: (json['final_decor_total'] as num?)?.toInt() ?? 0,
        addons: _jsonObjectList(
          json['addons'] ?? json['booking_decor_addons'],
        ).map(BookingDecorAddon.fromJson).toList(),
        customizations: _jsonObjectList(
          json['customizations'] ?? json['booking_decor_customizations'],
        ).map(BookingDecorCustomization.fromJson).toList(),
      );
}

class Payment {
  final String id;
  final String bookingId;
  final int amount;
  final String method;
  final String status;
  final String? reference;
  final String? receiptUrl;
  final String? receiptPath;
  final String? paymentNote;
  final DateTime createdAt;

  const Payment({
    required this.id,
    required this.bookingId,
    required this.amount,
    required this.method,
    required this.status,
    this.reference,
    this.receiptUrl,
    this.receiptPath,
    this.paymentNote,
    required this.createdAt,
  });

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
    id: json['id'] as String,
    bookingId: json['booking_id'] as String,
    amount: (json['amount'] as num).toInt(),
    method: json['method'] as String,
    status: json['status'] as String,
    reference: json['reference'] as String?,
    receiptUrl: json['receipt_url'] as String?,
    receiptPath: json['receipt_path'] as String?,
    paymentNote: json['payment_note'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'booking_id': bookingId,
    'amount': amount,
    'method': method,
    'status': status,
    'reference': reference,
    'receipt_url': receiptUrl,
    'receipt_path': receiptPath,
    'payment_note': paymentNote,
    'created_at': createdAt.toIso8601String(),
  };
}

class Booking {
  final String id;
  final String? hallId;
  final String? userId;
  final String? customerName;
  final String? customerPhone;
  final String? eventType;
  final int? guestCount;
  final DateTime date;
  final String slot;
  final int totalPrice;
  final int depositAmount;
  final String status;
  final String paymentStatus;
  final String? menuPackageId;
  final String? decorPackageId;
  final DateTime? createdAt;
  final Hall? hall;
  final MenuPackage? menuPackage;
  final BookingDecorSelection? decorSelection;
  final List<Payment>? payments;
  final String? chatThreadId;
  final DateTime? customerChatLastReadAt;

  const Booking({
    required this.id,
    this.hallId,
    this.userId,
    this.customerName,
    this.customerPhone,
    this.eventType,
    this.guestCount,
    required this.date,
    required this.slot,
    required this.totalPrice,
    this.depositAmount = 0,
    required this.status,
    required this.paymentStatus,
    this.menuPackageId,
    this.decorPackageId,
    this.createdAt,
    this.hall,
    this.menuPackage,
    this.decorSelection,
    this.payments,
    this.chatThreadId,
    this.customerChatLastReadAt,
  });

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: json['id'] as String,
    hallId: json['hall_id'] as String?,
    userId: json['user_id'] as String?,
    customerName: json['customer_name'] as String?,
    customerPhone: json['customer_phone'] as String?,
    eventType: json['event_type'] as String?,
    guestCount: json['guest_count'] as int?,
    date: DateTime.parse(json['date'] as String),
    slot: json['slot'] as String,
    totalPrice: (json['total_price'] as num).toInt(),
    depositAmount: (json['deposit_amount'] as num?)?.toInt() ?? 0,
    status: json['status'] as String,
    paymentStatus: json['payment_status'] as String? ?? 'unpaid',
    menuPackageId: json['menu_package_id'] as String?,
    decorPackageId: json['decor_package_id'] as String?,
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'] as String)
        : null,
    hall: json['halls'] != null
        ? Hall.fromJson(json['halls'] as Map<String, dynamic>)
        : null,
    menuPackage: json['menu_packages'] != null
        ? MenuPackage.fromJson(json['menu_packages'] as Map<String, dynamic>)
        : null,
    decorSelection:
        _firstJsonObject(
              json['decorSelection'] ?? json['booking_decor_selections'],
            ) !=
            null
        ? BookingDecorSelection.fromJson(
            _firstJsonObject(
              json['decorSelection'] ?? json['booking_decor_selections'],
            )!,
          )
        : null,
    payments: (json['payments'] as List?)
        ?.map((e) => Payment.fromJson(e as Map<String, dynamic>))
        .toList(),
    chatThreadId:
        _firstJsonObject(
              json['chatThreads'] ?? json['booking_chat_threads'],
            )?['id']
            as String?,
    customerChatLastReadAt:
        _firstJsonObject(
              json['chatThreads'] ?? json['booking_chat_threads'],
            )?['customer_last_read_at'] !=
            null
        ? DateTime.parse(
            _firstJsonObject(
                  json['chatThreads'] ?? json['booking_chat_threads'],
                )!['customer_last_read_at']
                as String,
          )
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'hall_id': hallId,
    'user_id': userId,
    'customer_name': customerName,
    'customer_phone': customerPhone,
    'event_type': eventType,
    'guest_count': guestCount,
    'date': date.toIso8601String(),
    'slot': slot,
    'total_price': totalPrice,
    'deposit_amount': depositAmount,
    'status': status,
    'payment_status': paymentStatus,
    'menu_package_id': menuPackageId,
    'decor_package_id': decorPackageId,
    'created_at': createdAt?.toIso8601String(),
  };

  int get primaryDueAmount => depositAmount > 0 ? depositAmount : totalPrice;

  int get nonRejectedPaidAmount {
    return (payments ?? const <Payment>[])
        .where((payment) => payment.status.toLowerCase() != 'rejected')
        .fold(0, (total, payment) => total + payment.amount);
  }

  int get pendingVerificationAmount {
    return (payments ?? const <Payment>[])
        .where(
          (payment) => payment.status.toLowerCase() == 'pending_verification',
        )
        .fold(0, (total, payment) => total + payment.amount);
  }

  int get remainingAmount {
    final target = primaryDueAmount > nonRejectedPaidAmount
        ? primaryDueAmount
        : totalPrice;
    return math.max(target - nonRejectedPaidAmount, 0);
  }

  String get paymentLifecycleStatus {
    final latestPayment = (payments ?? const <Payment>[]).fold<Payment?>(null, (
      latest,
      current,
    ) {
      if (latest == null) {
        return current;
      }
      return current.createdAt.isAfter(latest.createdAt) ? current : latest;
    });

    if (latestPayment != null) {
      return latestPayment.status;
    }

    return paymentStatus;
  }

  Payment? get latestPaymentWithReceipt {
    final paymentsWithReceipt = (payments ?? const <Payment>[])
        .where((payment) => (payment.receiptUrl ?? '').isNotEmpty)
        .toList();

    if (paymentsWithReceipt.isEmpty) {
      return null;
    }

    paymentsWithReceipt.sort(
      (left, right) => right.createdAt.compareTo(left.createdAt),
    );
    return paymentsWithReceipt.first;
  }

  bool get hasUploadedPaymentProof {
    return (payments ?? const <Payment>[]).any((payment) {
      final status = payment.status.toLowerCase();
      final hasReceipt =
          (payment.receiptUrl ?? '').isNotEmpty ||
          (payment.receiptPath ?? '').isNotEmpty;
      return status != 'rejected' && hasReceipt;
    });
  }

  bool get canStartChat {
    return status.trim().toLowerCase() == 'approved' && hasUploadedPaymentProof;
  }

  bool get hasChat => (chatThreadId ?? '').isNotEmpty;
}

class BookingChatMessage {
  final String id;
  final String threadId;
  final String senderId;
  final String body;
  final DateTime? readAt;
  final DateTime createdAt;

  const BookingChatMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.body,
    this.readAt,
    required this.createdAt,
  });

  factory BookingChatMessage.fromJson(Map<String, dynamic> json) =>
      BookingChatMessage(
        id: json['id'] as String,
        threadId: json['thread_id'] as String,
        senderId: json['sender_id'] as String,
        body: json['body'] as String,
        readAt: json['read_at'] != null
            ? DateTime.parse(json['read_at'] as String)
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class Review {
  final String id;
  final String bookingId;
  final String venueId;
  final String? hallId;
  final String userId;
  final int rating;
  final List<String> tags;
  final String? comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.bookingId,
    required this.venueId,
    this.hallId,
    required this.userId,
    required this.rating,
    required this.tags,
    this.comment,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: json['id'] as String,
    bookingId: json['booking_id'] as String,
    venueId: json['venue_id'] as String,
    hallId: json['hall_id'] as String?,
    userId: json['user_id'] as String,
    rating: json['rating'] as int,
    tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
    comment: json['comment'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'booking_id': bookingId,
    'venue_id': venueId,
    'hall_id': hallId,
    'user_id': userId,
    'rating': rating,
    'tags': tags,
    'comment': comment,
    'created_at': createdAt.toIso8601String(),
  };
}

class NotificationItem {
  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime createdAt;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) =>
      NotificationItem(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Notification',
        body: json['body'] as String? ?? '',
        type: json['type'] as String? ?? 'system',
        read: json['read'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
