import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local/app_database.dart';
import '../../../core/sync/sync_queue.dart';
import '../domain/entities/app_profile.dart';

class ProfileRepository {
  ProfileRepository(this._database);

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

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

    await _enqueueUniqueSyncOperation(
      operation: SyncOperations.uploadProfile,
      entityId: user.id,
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

    await _enqueueUniqueSyncOperation(
      operation: SyncOperations.uploadProfile,
      entityId: userId,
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

  Future<void> _enqueueUniqueSyncOperation({
    required String operation,
    required String entityId,
  }) async {
    await (_database.delete(_database.syncQueueLocal)
      ..where(
        (tbl) => tbl.operation.equals(operation) & tbl.entityId.equals(entityId),
      )).go();

    await _database.into(_database.syncQueueLocal).insert(
      SyncQueueLocalCompanion.insert(
        id: _uuid.v4(),
        operation: operation,
        entityId: entityId,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }
}
