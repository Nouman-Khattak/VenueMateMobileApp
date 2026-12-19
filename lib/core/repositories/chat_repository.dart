import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatRepository {
  final SupabaseClient _supabase;

  ChatRepository(this._supabase);

  User? get currentUser => _supabase.auth.currentUser;

  Future<String?> getThreadIdForBooking(String bookingId) async {
    final response = await _supabase
        .from('booking_chat_threads')
        .select('id')
        .eq('booking_id', bookingId)
        .maybeSingle();

    return response?['id'] as String?;
  }

  Future<String> startBookingChat(String bookingId) async {
    final response = await _supabase.rpc(
      'start_booking_chat',
      params: {'target_booking_id': bookingId},
    );

    return response as String;
  }

  Future<List<BookingChatMessage>> getMessages(String threadId) async {
    final response = await _supabase
        .from('booking_chat_messages')
        .select()
        .eq('thread_id', threadId)
        .order('created_at', ascending: true);

    return (response as List)
        .map(
          (json) => BookingChatMessage.fromJson(json as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> sendMessage({
    required String threadId,
    required String body,
  }) async {
    await _supabase.rpc(
      'send_booking_chat_message',
      params: {'target_thread_id': threadId, 'message_body': body},
    );
  }

  Future<void> markRead(String threadId) async {
    await _supabase.rpc(
      'mark_booking_chat_read',
      params: {'target_thread_id': threadId},
    );
  }

  RealtimeChannel subscribeToMessages({
    required String threadId,
    required void Function(BookingChatMessage message) onMessage,
  }) {
    final channel = _supabase.channel('booking-chat:$threadId');

    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'booking_chat_messages',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'thread_id',
        value: threadId,
      ),
      callback: (payload) {
        onMessage(BookingChatMessage.fromJson(payload.newRecord));
      },
    );

    channel.subscribe();
    return channel;
  }

  Future<void> unsubscribe(RealtimeChannel channel) {
    return _supabase.removeChannel(channel);
  }
}

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(Supabase.instance.client),
);

final bookingChatThreadProvider = FutureProvider.family<String?, String>(
  (ref, bookingId) =>
      ref.watch(chatRepositoryProvider).getThreadIdForBooking(bookingId),
);
