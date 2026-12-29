// import 'dart:math';
//
// import 'package:collection/collection.dart';
// import 'package:drift/drift.dart';
// import 'package:immich_mobile/constants/constants.dart';
// import 'package:immich_mobile/domain/models/asset/base_asset.model.dart';
// import 'package:immich_mobile/infrastructure/entities/local_asset.entity.drift.dart';
// import 'package:immich_mobile/infrastructure/entities/trashed_local_asset.entity.drift.dart';
// import 'package:immich_mobile/infrastructure/repositories/db.repository.dart';
//
// /*  example for benchmarking: 1000, 10000, 100000 records
// *
// *    var total = 1000;
//     print('_syncTrashedAssets, for $total records');
//     await _trashedLocalAssetRepository.seedTrashedLocalAssets(total: total);
//     var result = await _trashedLocalAssetRepository.benchApplyRestored( idsCount: total);
//     print(result);
//     total = 10000;
//     print('_syncTrashedAssets, for $total records');
//     await _trashedLocalAssetRepository.seedTrashedLocalAssets(total: total);
//     result = await _trashedLocalAssetRepository.benchApplyRestored( idsCount: total);
//     print(result);
//     total = 100000;
//     print('_syncTrashedAssets, for $total records');
//     await _trashedLocalAssetRepository.seedTrashedLocalAssets(total: total);
//     result = await _trashedLocalAssetRepository.benchApplyRestored( idsCount: total);
//     print(result);
// *
// * results:
// * _syncTrashedAssets, for 1000 records
// seedTrashedLocalAssets: inserted 1000 rows in 0:00:00.053651
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:00.071012,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.124800,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.002214}
//
// _syncTrashedAssets, for 10000 records
// seedTrashedLocalAssets: inserted 10000 rows in 0:00:00.484959
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:01.167364,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.143771,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.016489}
//
// _syncTrashedAssets, for 100000 records
// seedTrashedLocalAssets: inserted 100000 rows in 0:00:04.391353
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:11.639370,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.814513,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.398017}
//
// _syncTrashedAssets, for 1000 records
// seedTrashedLocalAssets: inserted 1000 rows in 0:00:00.036216
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:00.082621,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.194771,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.001824}
//
// seedTrashedLocalAssets: inserted 1000 rows in 0:00:00.056713
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:00.074339,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.001539,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.002320}
//
// _syncTrashedAssets, for 10000 records
// seedTrashedLocalAssets: inserted 10000 rows in 0:00:00.593800
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:01.156488,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.189765,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.019862}
//
// _syncTrashedAssets, for 1000 records
// seedTrashedLocalAssets: inserted 1000 rows in 0:00:00.104539
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:00.163972,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.002776,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.0033
//
// _syncTrashedAssets, for 100000 records
// seedTrashedLocalAssets: inserted 100000 rows in 0:00:04.464307
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:12.864827,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.774499,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.3812
//
// _syncTrashedAssets, for 100000 records
// seedTrashedLocalAssets: inserted 100000 rows in 0:00:03.795522
// {v0_batch_insertAllOnConflictUpdate + deleteWhere loop: 0:00:08.915459,
//  v1_insertAll(insertOrReplace) +   batched delete isIn: 0:00:00.305568,
//  v2_loop insertOnConflictUpdate +  batched delete isIn: 0:00:00.196237}
// *
// * */
//
//
//
// class DriftTrashedLocalAssetRepository extends DriftDatabaseRepository {
//   final Drift _db;
//
//   const DriftTrashedLocalAssetRepository(this._db) : super(_db);
//
//   Future<List<TrashedLocalAssetEntityData>> _selectTrashedByIds(Iterable<String> ids) async {
//     if (ids.isEmpty) return const [];
//
//     final result = <TrashedLocalAssetEntityData>[];
//
//     final idList = ids.toList();
//
//     for (final slice in idList.slices(kDriftMaxChunk)) {
//       final q = _db.select(_db.trashedLocalAssetEntity)..where((t) => t.id.isIn(slice));
//       result.addAll(await q.get());
//     }
//
//     return result;
//   }
//
//   Future<void> seedTrashedLocalAssets({int total = 120000, int albums = 100, int? seed, bool truncate = true}) async {
//     final sw = Stopwatch()..start();
//     final rnd = Random(seed ?? 42);
//
//     if (truncate) {
//       await _db.delete(_db.trashedLocalAssetEntity).go();
//     }
//
//     final albumIds = List.generate(albums, (i) => 'album_${i.toString().padLeft(3, '0')}');
//
//     String? randChecksum() {
//       if (rnd.nextDouble() < 0.2) return null;
//       const chars = '0123456789abcdef';
//       final s = List.generate(20, (_) => chars[rnd.nextInt(chars.length)]).join();
//       return s;
//     }
//
//     int orientationOrNull() => rnd.nextDouble() < 0.1 ? 0 : ([-90, 0, 90, 180]..shuffle(rnd)).first;
//
//     int nextType() => rnd.nextDouble() < 0.8 ? 0 : 1;
//     int nextDurationForType(int t) => t == 1 ? rnd.nextInt(240) + 1 : 0;
//
//     DateTime randCreated() {
//       final now = DateTime.now();
//       return now.subtract(Duration(days: rnd.nextInt(365), minutes: rnd.nextInt(1440)));
//     }
//
//     DateTime randUpdated(DateTime created) {
//       return created.add(Duration(minutes: rnd.nextInt(1440)));
//     }
//
//     final companions = <TrashedLocalAssetEntityCompanion>[];
//
//     for (int i = 0; i < total; i++) {
//       final id = 'gen_${i.toString().padLeft(6, '0')}';
//       final albumId = albumIds[rnd.nextInt(albumIds.length)];
//       final type = nextType();
//       final createdAt = randCreated();
//       final updatedAt = randUpdated(createdAt);
//
//       final c = TrashedLocalAssetEntityCompanion(
//         id: Value(id),
//         name: Value('IMG_${i.toString().padLeft(6, '0')}.jpg'),
//         albumId: Value(albumId),
//         checksum: (randChecksum() == null) ? const Value.absent() : Value(randChecksum()),
//         type: const Value(AssetType.image),
//         width: Value(800 + rnd.nextInt(2400)),
//         height: Value(600 + rnd.nextInt(1800)),
//         durationInSeconds: Value(nextDurationForType(type)),
//         isFavorite: Value(rnd.nextBool()),
//         orientation: Value(orientationOrNull()),
//         createdAt: Value(createdAt),
//         updatedAt: Value(updatedAt),
//       );
//
//       companions.add(c);
//
//       if (companions.length >= kDriftMaxChunk) {
//         await _db.trashedLocalAssetEntity.insertAll(companions, mode: InsertMode.insertOrReplace);
//         companions.clear();
//       }
//     }
//
//     if (companions.isNotEmpty) {
//       await _db.trashedLocalAssetEntity.insertAll(companions, mode: InsertMode.insertOrReplace);
//     }
//
//     sw.stop();
//     print('seedTrashedLocalAssets: inserted $total rows in ${sw.elapsed}');
//   }
//
//   Future<Map<String, Duration>> benchApplyRestored({int idsCount = 50000}) async {
//     final ids =
//     await (_db.selectOnly(_db.trashedLocalAssetEntity)
//       ..addColumns([_db.trashedLocalAssetEntity.id])
//       ..limit(idsCount))
//         .map((r) => r.read(_db.trashedLocalAssetEntity.id)!)
//         .get();
//
//     final sw0 = Stopwatch()..start();
//     await _applyRestoredAssets_v0(ids);
//     sw0.stop();
//
//     await _undoRestored(ids);
//
//     final sw1 = Stopwatch()..start();
//     await _applyRestoredAssets_v1(ids);
//     sw1.stop();
//
//     await _undoRestored(ids);
//
//     final sw2 = Stopwatch()..start();
//     await _applyRestoredAssets_v2(ids);
//     sw2.stop();
//
//     await _undoRestored(ids);
//
//     return {
//       'v0_batch_insertAllOnConflictUpdate + deleteWhere loop': sw0.elapsed,
//       'v1_insertAll(insertOrReplace) +   batched delete isIn': sw1.elapsed,
//       'v2_loop insertOnConflictUpdate +  batched delete isIn': sw2.elapsed,
//     };
//   }
//
//   Future<void> _undoRestored(List<String> ids) async {
//     await _db.transaction(() async {
//       for (final slice in ids.slices(kDriftMaxChunk)) {
//         await (_db.delete(_db.localAssetEntity)..where((t) => t.id.isIn(slice))).go();
//       }
//     });
//   }
//
//   Future<void> _applyRestoredAssets_v0(Iterable<String> ids) async {
//     if (ids.isEmpty) return;
//
//     final localAssets = await _localAssetsForIds(ids);
//     if (localAssets.isEmpty) return;
//
//     await _db.transaction(() async {
//       await _db.batch((batch) {
//         batch.insertAllOnConflictUpdate(_db.localAssetEntity, localAssets);
//         for (final id in ids) {
//           batch.deleteWhere(_db.trashedLocalAssetEntity, (row) => row.id.equals(id));
//         }
//       });
//     });
//   }
//
//   /// Alternative #1
//   Future<void> _applyRestoredAssets_v1(Iterable<String> ids) async {
//     if (ids.isEmpty) return;
//
//     final localAssets = await _localAssetsForIds(ids);
//     if (localAssets.isEmpty) return;
//
//     final idsList = ids.toList();
//
//     await _db.transaction(() async {
//       await _db.localAssetEntity.insertAll(localAssets, mode: InsertMode.insertOrReplace);
//       for (final slice in idsList.slices(kDriftMaxChunk)) {
//         await (_db.delete(_db.trashedLocalAssetEntity)..where((t) => t.id.isIn(slice))).go();
//       }
//     });
//   }
//
//   /// Alternative #2
//   Future<void> _applyRestoredAssets_v2(Iterable<String> ids) async {
//     if (ids.isEmpty) return;
//
//     final localAssets = await _localAssetsForIds(ids);
//     if (localAssets.isEmpty) return;
//
//     final idsList = ids.toList();
//
//     await _db.transaction(() async {
//       for (final c in localAssets) {
//         await _db.into(_db.localAssetEntity).insertOnConflictUpdate(c);
//       }
//       for (final slice in idsList.slices(kDriftMaxChunk)) {
//         await (_db.delete(_db.trashedLocalAssetEntity)..where((t) => t.id.isIn(slice))).go();
//       }
//     });
//   }
//
//   Future<List<LocalAssetEntityCompanion>> _localAssetsForIds(Iterable<String> ids) async {
//     if (ids.isEmpty) return const [];
//     final trashed = await _selectTrashedByIds(ids);
//     if (trashed.isEmpty) return const [];
//     return trashed
//         .map(
//           (e) => LocalAssetEntityCompanion.insert(
//         id: e.id,
//         name: e.name,
//         type: e.type,
//         createdAt: Value(e.createdAt),
//         updatedAt: Value(e.updatedAt),
//         width: Value(e.width),
//         height: Value(e.height),
//         durationInSeconds: Value(e.durationInSeconds),
//         checksum: Value(e.checksum),
//         isFavorite: Value(e.isFavorite),
//         orientation: Value(e.orientation),
//       ),
//     )
//         .toList();
//   }
// }
