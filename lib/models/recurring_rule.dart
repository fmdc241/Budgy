class RecurringRule {
  const RecurringRule({
    this.id,
    required this.name,
    required this.amount,
    required this.type,
    required this.category,
    required this.walletId,
    required this.walletName,
    this.destinationWalletId,
    this.destinationWalletName,
    required this.note,
    required this.frequency,
    required this.nextRun,
    this.isActive = true,
  });

  final int? id;
  final String name;
  final double amount;
  final String type;
  final String category;
  final int walletId;
  final String walletName;
  final int? destinationWalletId;
  final String? destinationWalletName;
  final String note;
  final String frequency;
  final DateTime nextRun;
  final bool isActive;

  bool get isTransfer => type == 'transfer';

  DateTime nextOccurrence() {
    if (frequency == 'weekly') return nextRun.add(const Duration(days: 7));
    final month = DateTime(nextRun.year, nextRun.month + 1);
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    final day = nextRun.day.clamp(1, lastDay).toInt();
    return DateTime(month.year, month.month, day, 9);
  }

  RecurringRule copyWith({
    int? id,
    String? name,
    double? amount,
    String? type,
    String? category,
    int? walletId,
    String? walletName,
    int? destinationWalletId,
    String? destinationWalletName,
    String? note,
    String? frequency,
    DateTime? nextRun,
    bool? isActive,
  }) => RecurringRule(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    type: type ?? this.type,
    category: category ?? this.category,
    walletId: walletId ?? this.walletId,
    walletName: walletName ?? this.walletName,
    destinationWalletId: destinationWalletId ?? this.destinationWalletId,
    destinationWalletName: destinationWalletName ?? this.destinationWalletName,
    note: note ?? this.note,
    frequency: frequency ?? this.frequency,
    nextRun: nextRun ?? this.nextRun,
    isActive: isActive ?? this.isActive,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'amount': amount,
    'type': type,
    'category': category,
    'wallet_id': walletId,
    'wallet_name': walletName,
    'destination_wallet_id': destinationWalletId,
    'destination_wallet_name': destinationWalletName,
    'note': note,
    'frequency': frequency,
    'next_run': nextRun.toIso8601String(),
    'is_active': isActive ? 1 : 0,
  };

  factory RecurringRule.fromMap(Map<String, Object?> map) => RecurringRule(
    id: map['id'] as int?,
    name: map['name'] as String,
    amount: (map['amount'] as num).toDouble(),
    type: map['type'] as String,
    category: map['category'] as String,
    walletId: map['wallet_id'] as int,
    walletName: map['wallet_name'] as String,
    destinationWalletId: map['destination_wallet_id'] as int?,
    destinationWalletName: map['destination_wallet_name'] as String?,
    note: map['note'] as String? ?? '',
    frequency: map['frequency'] as String,
    nextRun: DateTime.parse(map['next_run'] as String),
    isActive: (map['is_active'] as num? ?? 1) == 1,
  );
}
