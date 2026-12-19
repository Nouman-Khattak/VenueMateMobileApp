import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'review_repository.g.dart';

class ReviewRepository {
  final SupabaseClient _supabase;

  ReviewRepository(this._supabase);

  Future<void> submitReview({
    required String bookingId,
    required String venueId,
    String? hallId,
    required int rating,
    required List<String> tags,
    String? comment,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await _supabase.from('reviews').insert({
      'booking_id': bookingId,
      'venue_id': venueId,
      'hall_id': hallId,
      'user_id': user.id,
      'rating': rating,
      'tags': tags,
      'comment': comment,
    });
  }

  Future<void> deleteReview(String reviewId) async {
    await _supabase.from('reviews').delete().eq('id', reviewId);
  }

  Future<List<Review>> getVenueReviews(String venueId) async {
    final response = await _supabase
        .from('reviews')
        .select('*')
        .eq('venue_id', venueId)
        .order('created_at', ascending: false);

    return (response as List).map((json) => Review.fromJson(json)).toList();
  }

  Future<({double average, int count})> getVenueStats(String venueId) async {
    final response = await _supabase
        .from('reviews')
        .select('rating')
        .eq('venue_id', venueId);

    final reviews = response as List;
    if (reviews.isEmpty) return (average: 0.0, count: 0);

    final sum = reviews.fold<int>(
      0,
      (prev, element) => prev + (element['rating'] as int),
    );
    return (average: sum / reviews.length, count: reviews.length);
  }

  Future<Map<String, ({double average, int count})>> getAllVenueStats() async {
    final response = await _supabase.from('reviews').select('venue_id, rating');
    final grouped = <String, List<int>>{};

    for (final row in response as List) {
      final venueId = row['venue_id'] as String?;
      final rating = row['rating'] as int?;
      if (venueId == null || rating == null) {
        continue;
      }
      grouped.putIfAbsent(venueId, () => <int>[]).add(rating);
    }

    return grouped.map((venueId, ratings) {
      final sum = ratings.fold<int>(0, (total, rating) => total + rating);
      return MapEntry(venueId, (
        average: sum / ratings.length,
        count: ratings.length,
      ));
    });
  }

  Future<Review?> getReviewByBooking(String bookingId) async {
    final response = await _supabase
        .from('reviews')
        .select('*')
        .eq('booking_id', bookingId)
        .maybeSingle();

    if (response == null) return null;
    return Review.fromJson(response);
  }
}

@riverpod
ReviewRepository reviewRepository(Ref ref) {
  return ReviewRepository(Supabase.instance.client);
}

@riverpod
Future<Review?> bookingReview(Ref ref, String bookingId) {
  return ref.watch(reviewRepositoryProvider).getReviewByBooking(bookingId);
}

@riverpod
Future<({double average, int count})> venueStats(Ref ref, String venueId) {
  return ref.watch(reviewRepositoryProvider).getVenueStats(venueId);
}

final venueReviewsProvider = FutureProvider.family<List<Review>, String>(
  (ref, venueId) =>
      ref.watch(reviewRepositoryProvider).getVenueReviews(venueId),
);

final allVenueStatsProvider =
    FutureProvider<Map<String, ({double average, int count})>>(
      (ref) => ref.watch(reviewRepositoryProvider).getAllVenueStats(),
    );
