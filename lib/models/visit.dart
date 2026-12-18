import 'package:uuid/uuid.dart';

enum SyncStatus { pending, synced, failed }

class Visit {
  Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.retryCount = 0,
    this.nextRetryAt,
    this.lastError,
  });

  factory Visit.create({
    required String shopName,
    required String outcome,
    required String note,
  }) => Visit(
    id: const Uuid().v4(),
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: DateTime.now(),
  );

  final String id;
  final String shopName;
  final String outcome;
  final String note;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final int retryCount;
  final DateTime? nextRetryAt;
  final String? lastError;

  Map<String, Object?> toMap() => {
    'id': id,
    'shop_name': shopName,
    'outcome': outcome,
    'note': note,
    'created_at': createdAt.toIso8601String(),
    'sync_status': syncStatus.name,
    'retry_count': retryCount,
    'next_retry_at': nextRetryAt?.toIso8601String(),
    'last_error': lastError,
  };

  factory Visit.fromMap(Map<String, Object?> map) => Visit(
    id: map['id']! as String,
    shopName: map['shop_name']! as String,
    outcome: map['outcome']! as String,
    note: map['note']! as String,
    createdAt: DateTime.parse(map['created_at']! as String),
    syncStatus: SyncStatus.values.byName(map['sync_status']! as String),
    retryCount: map['retry_count']! as int,
    nextRetryAt: map['next_retry_at'] == null
        ? null
        : DateTime.parse(map['next_retry_at']! as String),
    lastError: map['last_error'] as String?,
  );
}
