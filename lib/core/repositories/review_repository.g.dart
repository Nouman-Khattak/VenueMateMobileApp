// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reviewRepository)
final reviewRepositoryProvider = ReviewRepositoryProvider._();

final class ReviewRepositoryProvider
    extends
        $FunctionalProvider<
          ReviewRepository,
          ReviewRepository,
          ReviewRepository
        >
    with $Provider<ReviewRepository> {
  ReviewRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReviewRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReviewRepository create(Ref ref) {
    return reviewRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewRepository>(value),
    );
  }
}

String _$reviewRepositoryHash() => r'01a2a6c5f1bedf1fd05f17a962d47174ac5f7479';

@ProviderFor(bookingReview)
final bookingReviewProvider = BookingReviewFamily._();

final class BookingReviewProvider
    extends $FunctionalProvider<AsyncValue<Review?>, Review?, FutureOr<Review?>>
    with $FutureModifier<Review?>, $FutureProvider<Review?> {
  BookingReviewProvider._({
    required BookingReviewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'bookingReviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookingReviewHash();

  @override
  String toString() {
    return r'bookingReviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Review?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Review?> create(Ref ref) {
    final argument = this.argument as String;
    return bookingReview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BookingReviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookingReviewHash() => r'3a40ebc387e58b11e3d41d99f91e6eaba3bc11fb';

final class BookingReviewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Review?>, String> {
  BookingReviewFamily._()
    : super(
        retry: null,
        name: r'bookingReviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  BookingReviewProvider call(String bookingId) =>
      BookingReviewProvider._(argument: bookingId, from: this);

  @override
  String toString() => r'bookingReviewProvider';
}

@ProviderFor(venueStats)
final venueStatsProvider = VenueStatsFamily._();

final class VenueStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<({double average, int count})>,
          ({double average, int count}),
          FutureOr<({double average, int count})>
        >
    with
        $FutureModifier<({double average, int count})>,
        $FutureProvider<({double average, int count})> {
  VenueStatsProvider._({
    required VenueStatsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'venueStatsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$venueStatsHash();

  @override
  String toString() {
    return r'venueStatsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<({double average, int count})> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<({double average, int count})> create(Ref ref) {
    final argument = this.argument as String;
    return venueStats(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VenueStatsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$venueStatsHash() => r'6f046c1951552459a0875d1a4ab2a94e92e788e1';

final class VenueStatsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<({double average, int count})>,
          String
        > {
  VenueStatsFamily._()
    : super(
        retry: null,
        name: r'venueStatsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  VenueStatsProvider call(String venueId) =>
      VenueStatsProvider._(argument: venueId, from: this);

  @override
  String toString() => r'venueStatsProvider';
}
