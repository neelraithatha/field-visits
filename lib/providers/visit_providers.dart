import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/visit_database.dart';
import '../models/visit.dart';

final visitDatabaseProvider = Provider<VisitDatabase>((ref) => VisitDatabase());

final visitListProvider = FutureProvider<List<Visit>>((ref) async {
  return ref.watch(visitDatabaseProvider).getVisits();
});

final saveVisitProvider = Provider<SaveVisit>((ref) => SaveVisit(ref));

class SaveVisit {
  SaveVisit(this._ref);
  final Ref _ref;

  Future<void> call(Visit visit) async {
    await _ref.read(visitDatabaseProvider).insertVisit(visit);
    _ref.invalidate(visitListProvider);
  }
}
