import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/manifest_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/home/home_screen.dart';
import 'features/notifications/manifest_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ManifestNotificationService.instance.initialize();
  runApp(const ProviderScope(child: ManifestApp()));
}

class ManifestApp extends ConsumerWidget {
  const ManifestApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final palette = ref.watch(paletteProvider);
    return MaterialApp(
      title: 'Manifest',
      debugShowCheckedModeBanner: false,
      theme: ManifestTheme.lightFor(palette),
      darkTheme: ManifestTheme.darkFor(palette),
      themeMode: mode,
      home: const HomeScreen(),
    );
  }
}
