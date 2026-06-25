class TransactionModel {
  TransactionModel({
    this.id,
    required this.amount,
    required this.type,
    required this.category,
    required this.walletId,
    required this.walletName,
    required this.note,
    required this.date,
  });

  final int? id;
  final double amount;
  final String type;
  final String category;
  final int walletId;
  final String walletName;
  final String note;
  final DateTime date;

  bool get isIncome => type == 'income';

  TransactionModel copyWith({
    int? id,
    double? amount,
    String? type,
    String? category,
    int? walletId,
    String? walletName,
    String? note,
    DateTime? date,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      walletId: walletId ?? this.walletId,
      walletName: walletName ?? this.walletName,
      note: note ?? this.note,
      date: date ?? this.date,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'amount': amount,
        'type': type,
        'category': category,
        'wallet_id': walletId,
        'wallet_name': walletName,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory TransactionModel.fromMap(Map<String, Object?> map) => TransactionModel(
        id: map['id'] as int?,
        amount: (map['amount'] as num).toDouble(),
        type: map['type'] as String,
        category: map['category'] as String,
        walletId: map['wallet_id'] as int,
        walletName: map['wallet_name'] as String,
        note: map['note'] as String? ?? '',
        date: DateTime.parse(map['date'] as String),
      );
}
