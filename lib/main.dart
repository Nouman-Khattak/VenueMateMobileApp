import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plan_karo_app/core/app.dart';

class AppConfig {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ektztagtxzognquawodp.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVrdHp0YWd0eHpvZ25xdWF3b2RwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU1NDc4MDgsImV4cCI6MjA5MTEyMzgwOH0.FdCjz8cVT9q41EpdkTqRtqUTQ4x9K8KSy9Q-eONEZig',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.isConfigured) {
    runApp(
      const _BootstrapFailureApp(
        message:
            'Missing Supabase configuration. Run the app with '
            '--dart-define=SUPABASE_URL=... and --dart-define=SUPABASE_ANON_KEY=...',
      ),
    );
    return;
  }

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  runApp(
    const ProviderScope(
      child: PlanKaroApp(),
    ),
  );
}

class _BootstrapFailureApp extends StatelessWidget {
  final String message;

  const _BootstrapFailureApp({required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              message,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
