class GoalModel {
  GoalModel({
    this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.deadline,
    this.walletId,
    this.walletName,
    required this.notes,
  });

  final int? id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime deadline;
  final int? walletId;
  final String? walletName;
  final String notes;

  double get progress => targetAmount == 0 ? 0 : (savedAmount / targetAmount).clamp(0, 1);
  bool get isCompleted => savedAmount >= targetAmount;

  GoalModel copyWith({
    int? id,
    String? name,
    double? targetAmount,
    double? savedAmount,
    DateTime? deadline,
    int? walletId,
    String? walletName,
    String? notes,
  }) {
    return GoalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      deadline: deadline ?? this.deadline,
      walletId: walletId ?? this.walletId,
      walletName: walletName ?? this.walletName,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'target_amount': targetAmount,
        'saved_amount': savedAmount,
        'deadline': deadline.toIso8601String(),
        'wallet_id': walletId,
        'wallet_name': walletName,
        'notes': notes,
      };

  factory GoalModel.fromMap(Map<String, Object?> map) => GoalModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        targetAmount: (map['target_amount'] as num).toDouble(),
        savedAmount: (map['saved_amount'] as num).toDouble(),
        deadline: DateTime.parse(map['deadline'] as String),
        walletId: map['wallet_id'] as int?,
        walletName: map['wallet_name'] as String?,
        notes: map['notes'] as String? ?? '',
      );
}
