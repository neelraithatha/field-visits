import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:field_visits/data/fake_sync_endpoint.dart';
import 'package:field_visits/data/visit_database.dart';
import 'package:field_visits/models/visit.dart';
import 'package:field_visits/providers/visit_providers.dart';

class MemoryVisitDatabase extends VisitDatabase {
  final visits = <Visit>[];
  @override
  Future<List<Visit>> getVisits() async => List.of(visits);
  @override
  Future<void> updateVisit(Visit visit) async {
    visits[visits.indexWhere((v) => v.id == visit.id)] = visit;
  }
}

class ControllableEndpoint implements SyncEndpoint {
  bool fail = true;
  @override
  Future<void> send(Visit visit, {required bool offline}) async {
    if (fail) throw Exception('forced failure');
  }
}

void main() {
  test('failed send records failure and retry, then success marks synced', () async {
    var now = DateTime(2026, 1, 1);
    final database = MemoryVisitDatabase();
    final endpoint = ControllableEndpoint();
    database.visits.add(Visit(
      id: 'visit-1', shopName: 'Shop', outcome: 'Successful', note: '',
      createdAt: now,
    ));
    final container = ProviderContainer(overrides: [
      visitDatabaseProvider.overrideWithValue(database),
      fakeSyncEndpointProvider.overrideWithValue(endpoint),
      syncClockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(container.dispose);

    final service = container.read(syncServiceProvider);
    await service.syncNow();
    final failed = database.visits.single;
    expect(failed.syncStatus, SyncStatus.failed);
    expect(failed.retryCount, 1);
    expect(failed.nextRetryAt, now.add(const Duration(seconds: 1)));

    now = failed.nextRetryAt!.add(const Duration(milliseconds: 1));
    endpoint.fail = false;
    await service.syncNow();
    expect(database.visits.single.syncStatus, SyncStatus.synced);
    expect(database.visits.single.nextRetryAt, isNull);
  });
}
