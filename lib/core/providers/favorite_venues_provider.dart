import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:plan_karo_app/core/providers/auth_state_provider.dart';

class FavoriteVenuesController extends Notifier<Set<String>> {
  String get _storageKey {
    final userId = ref.watch(currentSessionProvider)?.user.id ?? 'guest';
    return 'favorite_venues_$userId';
  }

  @override
  Set<String> build() {
    _load();
    return <String>{};
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getStringList(_storageKey)?.toSet() ?? <String>{};
  }

  Future<void> toggle(String venueId) async {
    final next = Set<String>.from(state);
    if (next.contains(venueId)) {
      next.remove(venueId);
    } else {
      next.add(venueId);
    }

    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, next.toList());
  }
}

final favoriteVenuesProvider =
    NotifierProvider<FavoriteVenuesController, Set<String>>(
      FavoriteVenuesController.new,
    );
