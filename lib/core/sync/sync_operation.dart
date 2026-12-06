import 'package:equatable/equatable.dart';

/// Operation types persisted in each account's encrypted Hive outbox.
enum SyncOperationType {
  upsertTransaction('upsert_transaction'),
  deleteTransaction('delete_transaction'),
  upsertUserProfile('upsert_user_profile');

  const SyncOperationType(this.value);
  final String value;

  static SyncOperationType fromValue(String? raw) {
    return SyncOperationType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => SyncOperationType.upsertTransaction,
    );
  }
}

/// Persistent, idempotent offline mutation queued for a single account [uid].
class SyncOperation extends Equatable {
  const SyncOperation({
    required this.id,
    required this.uid,
    required this.type,
    required this.entityId,
    required this.payload,
    required this.createdAt,
    required this.sequence,
    this.hadCloudCopy = false,
    this.retryCount = 0,
    this.lastError,
  });

  final String id;
  final String uid;
  final SyncOperationType type;
  final String entityId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int sequence;
  final bool hadCloudCopy;
  final int retryCount;
  final String? lastError;

  SyncOperation copyWith({
    SyncOperationType? type,
    Map<String, dynamic>? payload,
    int? sequence,
    bool? hadCloudCopy,
    int? retryCount,
    String? Function()? lastError,
  }) {
    return SyncOperation(
      id: id,
      uid: uid,
      type: type ?? this.type,
      entityId: entityId,
      payload: payload ?? this.payload,
      createdAt: createdAt,
      sequence: sequence ?? this.sequence,
      hadCloudCopy: hadCloudCopy ?? this.hadCloudCopy,
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError != null ? lastError() : this.lastError,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'uid': uid,
        'type': type.value,
        'entityId': entityId,
        'payload': payload,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'sequence': sequence,
        'hadCloudCopy': hadCloudCopy,
        'retryCount': retryCount,
        if (lastError != null) 'lastError': lastError,
      };

  static SyncOperation fromMap(Map<dynamic, dynamic> raw) {
    final rawPayload = raw['payload'];
    final payload = rawPayload is Map
        ? _deepStringKeyMap(rawPayload)
        : const <String, dynamic>{};

    return SyncOperation(
      id: (raw['id'] as String?) ?? '',
      uid: (raw['uid'] as String?) ?? '',
      type: SyncOperationType.fromValue(raw['type'] as String?),
      entityId: (raw['entityId'] as String?) ?? '',
      payload: payload,
      createdAt: DateTime.tryParse((raw['createdAt'] as String?) ?? '')
              ?.toUtc() ??
          DateTime.now().toUtc(),
      sequence: (raw['sequence'] as num?)?.toInt() ?? 0,
      hadCloudCopy: (raw['hadCloudCopy'] as bool?) ?? false,
      retryCount: (raw['retryCount'] as num?)?.toInt() ?? 0,
      lastError: raw['lastError'] as String?,
    );
  }

  static Map<String, dynamic> _deepStringKeyMap(Map<dynamic, dynamic> input) {
    return input.map((key, value) {
      if (value is Map) {
        return MapEntry(key.toString(), _deepStringKeyMap(value));
      }
      if (value is List) {
        return MapEntry(
          key.toString(),
          value
              .map((item) => item is Map ? _deepStringKeyMap(item) : item)
              .toList(),
        );
      }
      return MapEntry(key.toString(), value);
    });
  }

  @override
  List<Object?> get props => [
        id,
        uid,
        type,
        entityId,
        createdAt,
        sequence,
        hadCloudCopy,
        retryCount,
        lastError,
      ];
}
