import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plan_karo_app/core/models/models.dart';

class NotificationRepository {
  final SupabaseClient _supabase;

  NotificationRepository(this._supabase);

  Future<List<NotificationItem>> getMyNotifications() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return [];
    }

    final response = await _supabase
        .from('notifications')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => NotificationItem.fromJson(json))
        .toList();
  }

  Future<void> markRead(String notificationId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    await _supabase
        .from('notifications')
        .update({'read': true})
        .eq('id', notificationId)
        .eq('user_id', user.id);
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(Supabase.instance.client),
);

final myNotificationsProvider = FutureProvider<List<NotificationItem>>(
  (ref) => ref.watch(notificationRepositoryProvider).getMyNotifications(),
);
