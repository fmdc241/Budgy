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
    this.excludeFromBudget = false,
    this.budgetSpreadType,
    this.budgetInstallments = 1,
    this.destinationWalletId,
    this.destinationWalletName,
  });

  final int? id;
  final double amount;
  final String type;
  final String category;
  final int walletId;
  final String walletName;
  final String note;
  final DateTime date;
  final bool excludeFromBudget;
  final String? budgetSpreadType;
  final int budgetInstallments;
  final int? destinationWalletId;
  final String? destinationWalletName;

  bool get isBudgetSpread =>
      !excludeFromBudget && budgetSpreadType != null && budgetInstallments > 1;

  bool get isIncome => type == 'income';
  bool get isExpense => type == 'expense';
  bool get isTransfer => type == 'transfer';
  bool get isAdjustment => type.startsWith('adjustment_');

  double effectOnWallet(int id) {
    if (isTransfer) {
      if (walletId == id) return -amount;
      if (destinationWalletId == id) return amount;
      return 0;
    }
    if (walletId != id) return 0;
    if (type == 'adjustment_in') return amount;
    if (type == 'adjustment_out') return -amount;
    return isIncome ? amount : -amount;
  }

  TransactionModel copyWith({
    int? id,
    double? amount,
    String? type,
    String? category,
    int? walletId,
    String? walletName,
    String? note,
    DateTime? date,
    bool? excludeFromBudget,
    String? budgetSpreadType,
    int? budgetInstallments,
    int? destinationWalletId,
    String? destinationWalletName,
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
      excludeFromBudget: excludeFromBudget ?? this.excludeFromBudget,
      budgetSpreadType: budgetSpreadType ?? this.budgetSpreadType,
      budgetInstallments: budgetInstallments ?? this.budgetInstallments,
      destinationWalletId: destinationWalletId ?? this.destinationWalletId,
      destinationWalletName:
          destinationWalletName ?? this.destinationWalletName,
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
    'exclude_from_budget': excludeFromBudget ? 1 : 0,
    'budget_spread_type': budgetSpreadType,
    'budget_installments': budgetInstallments,
    'destination_wallet_id': destinationWalletId,
    'destination_wallet_name': destinationWalletName,
  };

  factory TransactionModel.fromMap(Map<String, Object?> map) =>
      TransactionModel(
        id: map['id'] as int?,
        amount: (map['amount'] as num).toDouble(),
        type: map['type'] as String,
        category: map['category'] as String,
        walletId: map['wallet_id'] as int,
        walletName: map['wallet_name'] as String,
        note: map['note'] as String? ?? '',
        date: DateTime.parse(map['date'] as String),
        excludeFromBudget: (map['exclude_from_budget'] as num? ?? 0) == 1,
        budgetSpreadType: map['budget_spread_type'] as String?,
        budgetInstallments: (map['budget_installments'] as num? ?? 1).toInt(),
        destinationWalletId: map['destination_wallet_id'] as int?,
        destinationWalletName: map['destination_wallet_name'] as String?,
      );
}
