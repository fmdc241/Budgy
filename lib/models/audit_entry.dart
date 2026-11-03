import 'dart:convert';

class AuditEntry {
  const AuditEntry({
    this.id,
    required this.action,
    required this.entityType,
    required this.description,
    this.beforeData,
    this.afterData,
    required this.createdAt,
    this.undone = false,
  });

  final int? id;
  final String action;
  final String entityType;
  final String description;
  final Map<String, Object?>? beforeData;
  final Map<String, Object?>? afterData;
  final DateTime createdAt;
  final bool undone;

  bool get canUndo =>
      !undone &&
      entityType == 'transaction' &&
      ((action == 'created' && afterData != null) ||
          ((action == 'updated' || action == 'deleted') && beforeData != null));

  Map<String, Object?> toMap() => {
    'id': id,
    'action': action,
    'entity_type': entityType,
    'description': description,
    'before_json': beforeData == null ? null : jsonEncode(beforeData),
    'after_json': afterData == null ? null : jsonEncode(afterData),
    'created_at': createdAt.toIso8601String(),
    'undone': undone ? 1 : 0,
  };

  factory AuditEntry.fromMap(Map<String, Object?> map) => AuditEntry(
    id: map['id'] as int?,
    action: map['action'] as String,
    entityType: map['entity_type'] as String,
    description: map['description'] as String,
    beforeData: _decode(map['before_json'] as String?),
    afterData: _decode(map['after_json'] as String?),
    createdAt: DateTime.parse(map['created_at'] as String),
    undone: (map['undone'] as num? ?? 0) == 1,
  );

  static Map<String, Object?>? _decode(String? value) {
    if (value == null) return null;
    return Map<String, Object?>.from(jsonDecode(value) as Map);
  }
}
