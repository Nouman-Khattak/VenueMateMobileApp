import 'dart:async';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'auth_state_provider.g.dart';

@riverpod
class AuthStateStream extends _$AuthStateStream {
  late final StreamSubscription<AuthState> _subscription;

  @override
  Stream<AuthState> build() {
    final supabase = Supabase.instance.client;
    
    // Listen to auth changes
    _subscription = supabase.auth.onAuthStateChange.listen((data) {
      // Whenever auth state changes, this stream will emit new data
    });

    ref.onDispose(() => _subscription.cancel());

    return supabase.auth.onAuthStateChange;
  }
}

@riverpod
Session? currentSession(Ref ref) {
  final authState = ref.watch(authStateStreamProvider);
  return authState.maybeWhen(
    data: (state) => state.session,
    orElse: () => Supabase.instance.client.auth.currentSession,
  );
}
