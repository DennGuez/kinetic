import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://szfrlgczqaigslkzypoh.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN6ZnJsZ2N6cWFpZ3Nsa3p5cG9oIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzgxODIyNDQsImV4cCI6MjA5Mzc1ODI0NH0.77DJL8DIPUsw3xkveVHJkatN3klfahl9tNMhDcdT7tc',
  );

  runApp(
    const ProviderScope(
      child: KineticApp(),
    ),
  );
}

class KineticApp extends ConsumerWidget {
  const KineticApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    
    return MaterialApp.router(
      title: 'Kinetic',
      theme: AppTheme.darkTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
