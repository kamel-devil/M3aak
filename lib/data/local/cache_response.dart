import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
part 'cache_response.g.dart';

class CacheResponse extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get endPoint => text().unique()();
  TextColumn get header => text()();
  TextColumn get response => text()();
  BoolColumn get isSuccess => boolean().withDefault(const Constant(true))();
}

@DriftDatabase(tables: [CacheResponse])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// Serializes all SQLite mutations so parallel cold-start API responses
  /// never contend on the same write lock (`database has been locked for 10s`).
  Future<void> _writeTail = Future<void>.value();

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (OpeningDetails details) async {
          try {
            await customStatement('PRAGMA journal_mode = WAL;');
            await customStatement('PRAGMA synchronous = NORMAL;');
            await customStatement('PRAGMA busy_timeout = 5000;');
          } catch (_) {
            // In-memory / web backends may not support WAL PRAGMAs; ignore safely.
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'cache_response_new_db');
  }

  Future<T> _enqueueWrite<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    _writeTail = _writeTail.catchError((_) {}).then((_) async {
      try {
        final T result = await action();
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<int> insertCacheResponse(CacheResponseCompanion entry) {
    return _enqueueWrite(() => into(cacheResponse).insert(
          entry,
          mode: InsertMode.insertOrReplace,
        ));
  }

  Future<List<CacheResponseData>> getAllCacheResponses() async {
    return await select(cacheResponse).get();
  }

  Future<CacheResponseData?> getCacheResponseById(String endPoint) async {
    return await (select(cacheResponse)
          ..where((tbl) => tbl.endPoint.equals(endPoint)))
        .getSingleOrNull();
  }

  Future<int> updateCacheResponse(
      String endPoint, CacheResponseCompanion entry) {
    return _enqueueWrite(() => (update(cacheResponse)
          ..where((tbl) => tbl.endPoint.equals(endPoint)))
        .write(entry));
  }

  Future<int> deleteCacheResponse(int id) {
    return _enqueueWrite(
        () => (delete(cacheResponse)..where((tbl) => tbl.id.equals(id))).go());
  }

  Future<int> clearCacheResponses() {
    return _enqueueWrite(() => delete(cacheResponse).go());
  }
}
