import 'dart:math';

import '../models/visit.dart';

abstract interface class SyncEndpoint {
  Future<void> send(Visit visit, {required bool offline});
}

class FakeSyncEndpoint implements SyncEndpoint {
  FakeSyncEndpoint({Random? random}) : _random = random ?? Random();
  final Random _random;

  @override
  Future<void> send(Visit visit, {required bool offline}) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (offline || _random.nextInt(4) == 0) {
      throw Exception(
        offline ? 'Offline mode is enabled' : 'Temporary sync error',
      );
    }
  }
}
