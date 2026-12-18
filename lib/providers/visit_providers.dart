import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';

import '../data/fake_sync_endpoint.dart';
import '../data/visit_database.dart';
import '../models/visit.dart';

final visitDatabaseProvider = Provider<VisitDatabase>((ref) => VisitDatabase());
final offlineModeProvider = StateProvider<bool>((ref) => false);
final fakeSyncEndpointProvider = Provider<SyncEndpoint>(
  (ref) => FakeSyncEndpoint(),
);

final visitListProvider = FutureProvider<List<Visit>>((ref) async {
  return ref.watch(visitDatabaseProvider).getVisits();
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(ref, now: ref.read(syncClockProvider));
  ref.onDispose(service.dispose);
  return service;
});
final syncClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final saveVisitProvider = Provider<SaveVisit>((ref) => SaveVisit(ref));

class SaveVisit {
  SaveVisit(this._ref);
  final Ref _ref;

  Future<void> call(Visit visit) async {
    await _ref.read(visitDatabaseProvider).insertVisit(visit);
    _ref.invalidate(visitListProvider);
    unawaited(_ref.read(syncServiceProvider).syncNow());
  }
}

class SyncService {
  SyncService(this._ref, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final Ref _ref;
  final DateTime Function() _now;
  Timer? _retryTimer;
  bool _running = false;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    _retryTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(syncNow()),
    );
    unawaited(syncNow());
  }

  void dispose() => _retryTimer?.cancel();

  Future<void> syncNow() async {
    if (_running) return;
    _running = true;
    try {
      final db = _ref.read(visitDatabaseProvider);
      final now = _now();
      final visits = await db.getVisits();
      for (final visit in visits) {
        final eligible =
            visit.syncStatus == SyncStatus.pending ||
            (visit.syncStatus == SyncStatus.failed &&
                (visit.nextRetryAt == null ||
                    !visit.nextRetryAt!.isAfter(now)));
        if (!eligible) continue;
        try {
          await _ref
              .read(fakeSyncEndpointProvider)
              .send(visit, offline: _ref.read(offlineModeProvider));
          await db.updateVisit(
            _updated(
              visit,
              status: SyncStatus.synced,
              retryCount: visit.retryCount,
              nextRetryAt: null,
              lastError: null,
            ),
          );
        } catch (error) {
          final retryCount = visit.retryCount + 1;
          final delaySeconds = (1 << (retryCount - 1)).clamp(1, 300);
          await db.updateVisit(
            _updated(
              visit,
              status: SyncStatus.failed,
              retryCount: retryCount,
              nextRetryAt: _now().add(Duration(seconds: delaySeconds)),
              lastError: error.toString(),
            ),
          );
        }
        _ref.invalidate(visitListProvider);
      }
    } finally {
      _running = false;
    }
  }

  Visit _updated(
    Visit v, {
    required SyncStatus status,
    required int retryCount,
    required DateTime? nextRetryAt,
    required String? lastError,
  }) => Visit(
    id: v.id,
    shopName: v.shopName,
    outcome: v.outcome,
    note: v.note,
    createdAt: v.createdAt,
    syncStatus: status,
    retryCount: retryCount,
    nextRetryAt: nextRetryAt,
    lastError: lastError,
  );
}
