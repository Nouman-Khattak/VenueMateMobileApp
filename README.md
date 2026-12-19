# Plan Karo

A new Flutter project.

## Development setup

This app currently boots with default Supabase values defined in
`lib/main.dart`, so teammates can run it without a local
`development_config.json` file.

Typical commands:

```bash
flutter pub get
flutter run
```

If you need to override Supabase for another environment, run with
`--dart-define` values instead of adding local config files to Git:

```bash
flutter run \
  --dart-define=SUPABASE_URL=your-url \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
