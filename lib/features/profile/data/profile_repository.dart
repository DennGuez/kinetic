import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local/app_database.dart';
import '../domain/entities/app_profile.dart';

class ProfileRepository {
  ProfileRepository(this._database);

  final AppDatabase _database;

  Stream<AppProfile?> watchProfile(String userId) {
    final query = _database.select(_database.profilesLocal)
      ..where((tbl) => tbl.id.equals(userId) & tbl.deletedAt.isNull());

    return query.watchSingleOrNull().map(_mapProfile);
  }

  Future<AppProfile?> getProfile(String userId) async {
    final query = _database.select(_database.profilesLocal)
      ..where((tbl) => tbl.id.equals(userId) & tbl.deletedAt.isNull());

    return _mapProfile(await query.getSingleOrNull());
  }

  Future<void> ensureProfileForUser(User user) async {
    final existing = await getProfile(user.id);
    if (existing != null) {
      return;
    }

    final now = DateTime.now();
    final metadata = user.userMetadata ?? <String, dynamic>{};

    await _database
        .into(_database.profilesLocal)
        .insert(
          ProfilesLocalCompanion.insert(
            id: user.id,
            displayName: Value(metadata['full_name'] as String? ?? user.email),
            avatarUrl: Value(metadata['avatar_url'] as String?),
            createdAt: now,
            updatedAt: now,
            syncStatus: const Value(SyncStatuses.pendingCreate),
          ),
        );
  }

  Future<void> updateProfile({
    required String userId,
    String? displayName,
    String? avatarUrl,
    String? weightUnit,
    String? membershipLabel,
  }) async {
    await (_database.update(
      _database.profilesLocal,
    )..where((tbl) => tbl.id.equals(userId))).write(
      ProfilesLocalCompanion(
        displayName: Value(displayName),
        avatarUrl: Value(avatarUrl),
        weightUnit: weightUnit != null
            ? Value(weightUnit)
            : const Value.absent(),
        membershipLabel: membershipLabel != null
            ? Value(membershipLabel)
            : const Value.absent(),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value(SyncStatuses.pendingUpdate),
      ),
    );
  }

  AppProfile? _mapProfile(ProfilesLocalData? row) {
    if (row == null) {
      return null;
    }

    return AppProfile(
      id: row.id,
      displayName: row.displayName,
      avatarUrl: row.avatarUrl,
      weightUnit: row.weightUnit,
      membershipLabel: row.membershipLabel,
    );
  }
}
