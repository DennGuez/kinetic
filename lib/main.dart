import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_env.dart';
import 'core/providers/app_bootstrap_provider.dart';
import 'core/providers/app_lifecycle_provider.dart';
import 'core/providers/notifications_provider.dart';
import 'core/providers/session_provider.dart';
import 'core/providers/sync_provider.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppEnv.validate();
  await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();

  await Supabase.initialize(
    url: AppEnv.supabaseUrl,
    anonKey: AppEnv.supabaseAnonKey,
  );

  runApp(const ProviderScope(child: KineticApp()));
}

class KineticApp extends ConsumerStatefulWidget {
  const KineticApp({super.key});

  @override
  ConsumerState<KineticApp> createState() => _KineticAppState();
}

class _KineticAppState extends ConsumerState<KineticApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref.read(appLifecycleProvider.notifier).update(state);

    if (state != AppLifecycleState.resumed) {
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) {
      return;
    }

    unawaited(ref.read(syncServiceProvider).syncNow());
    unawaited(ref.read(notificationBootstrapProvider.future));
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = ref.watch(appBootstrapProvider);
    final router = ref.watch(routerProvider);

    if (bootstrap.isLoading) {
      return MaterialApp(
        title: 'Kinetic',
        theme: AppTheme.darkTheme,
        debugShowCheckedModeBanner: false,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp.router(
      title: 'Kinetic',
      theme: AppTheme.darkTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
