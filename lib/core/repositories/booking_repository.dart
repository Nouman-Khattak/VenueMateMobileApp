import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'booking_repository.g.dart';

class BookingRepository {
  final SupabaseClient _supabase;

  BookingRepository(this._supabase);

  Future<List<Booking>> getMyBookings() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    final response = await _supabase
        .from('bookings')
        .select(
          '*, halls(*, venues(*)), menu_packages(*), payments(*), booking_chat_threads(id, customer_last_read_at), booking_decor_selections(*, booking_decor_addons(*), booking_decor_customizations(*))',
        )
        .eq('user_id', user.id)
        .order('date', ascending: false);

    return (response as List).map((json) => Booking.fromJson(json)).toList();
  }

  Future<Booking?> getMyBooking(String bookingId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final response = await _supabase
        .from('bookings')
        .select(
          '*, halls(*, venues(*)), menu_packages(*), payments(*), booking_chat_threads(id, customer_last_read_at), booking_decor_selections(*, booking_decor_addons(*), booking_decor_customizations(*))',
        )
        .eq('id', bookingId)
        .eq('user_id', user.id)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return Booking.fromJson(response);
  }

  Future<({String path, String url})> uploadPaymentReceipt({
    required String bookingId,
    required List<int> bytes,
    required String fileName,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final path = '${user.id}/$bookingId/$fileName';

    await _supabase.storage
        .from('payment-receipts')
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
        );

    // Get the signed URL for the image since it's a private bucket
    final signedUrl = await _supabase.storage
        .from('payment-receipts')
        .createSignedUrl(path, 60 * 60 * 24 * 7); // 7 days

    return (path: path, url: signedUrl);
  }

  Future<void> submitPaymentProof({
    required String bookingId,
    required int amount,
    required String transactionId,
    String? note,
    String? receiptUrl,
    String? receiptPath,
  }) async {
    await _supabase
        .from('payments')
        .insert({
          'booking_id': bookingId,
          'amount': amount,
          'reference': transactionId,
          'payment_note': note,
          'receipt_url': receiptUrl,
          'receipt_path': receiptPath,
          'status': 'pending_verification',
          'method': 'manual',
        })
        .select('id')
        .single();
  }
}

@riverpod
BookingRepository bookingRepository(Ref ref) {
  return BookingRepository(Supabase.instance.client);
}

@riverpod
Future<List<Booking>> myBookings(Ref ref) {
  return ref.watch(bookingRepositoryProvider).getMyBookings();
}

final myBookingProvider = FutureProvider.family<Booking?, String>(
  (ref, bookingId) =>
      ref.watch(bookingRepositoryProvider).getMyBooking(bookingId),
);
