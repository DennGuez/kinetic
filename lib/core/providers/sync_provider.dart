import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/database_provider.dart';
import '../providers/supabase_provider.dart';
import '../sync/sync_service.dart';

final syncServiceProvider = Provider<SyncService>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final supabase = ref.watch(supabaseProvider);
  return SyncService(database, supabase);
});
