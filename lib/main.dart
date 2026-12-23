import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: GeGoTeacherApp()));
}

class GeGoTeacherApp extends ConsumerWidget {
  const GeGoTeacherApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branding = ref.watch(brandingProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: branding.schoolName,
      debugShowCheckedModeBanner: false,
      theme: schoolTheme(branding),
      routerConfig: router,
    );
  }
}
