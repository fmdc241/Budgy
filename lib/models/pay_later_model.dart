class PayLaterModel {
  PayLaterModel({
    this.id,
    required this.provider,
    required this.item,
    required this.principal,
    required this.fees,
    required this.installmentCount,
    required this.firstDueDate,
    required this.walletId,
    required this.walletName,
    this.isActive = true,
    required this.createdAt,
  });

  final int? id;
  final String provider;
  final String item;
  final double principal;
  final double fees;
  final int installmentCount;
  final DateTime firstDueDate;
  final int walletId;
  final String walletName;
  final bool isActive;
  final DateTime createdAt;

  double get totalRepayable => principal + fees;

  Map<String, Object?> toMap() => {
    'id': id,
    'provider': provider,
    'item': item,
    'principal': principal,
    'fees': fees,
    'installment_count': installmentCount,
    'first_due_date': firstDueDate.toIso8601String(),
    'wallet_id': walletId,
    'wallet_name': walletName,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
  };

  factory PayLaterModel.fromMap(Map<String, Object?> map) => PayLaterModel(
    id: map['id'] as int?,
    provider: map['provider'] as String,
    item: map['item'] as String,
    principal: (map['principal'] as num).toDouble(),
    fees: (map['fees'] as num).toDouble(),
    installmentCount: (map['installment_count'] as num).toInt(),
    firstDueDate: DateTime.parse(map['first_due_date'] as String),
    walletId: map['wallet_id'] as int,
    walletName: map['wallet_name'] as String,
    isActive: (map['is_active'] as num? ?? 1) == 1,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

class PayLaterInstallment {
  PayLaterInstallment({
    this.id,
    required this.planId,
    required this.number,
    required this.dueDate,
    required this.amount,
    this.transactionId,
    this.paidAt,
  });

  final int? id;
  final int planId;
  final int number;
  final DateTime dueDate;
  final double amount;
  final int? transactionId;
  final DateTime? paidAt;

  bool get isPaid => transactionId != null;

  Map<String, Object?> toMap() => {
    'id': id,
    'plan_id': planId,
    'installment_number': number,
    'due_date': dueDate.toIso8601String(),
    'amount': amount,
    'transaction_id': transactionId,
    'paid_at': paidAt?.toIso8601String(),
  };

  factory PayLaterInstallment.fromMap(Map<String, Object?> map) =>
      PayLaterInstallment(
        id: map['id'] as int?,
        planId: map['plan_id'] as int,
        number: (map['installment_number'] as num).toInt(),
        dueDate: DateTime.parse(map['due_date'] as String),
        amount: (map['amount'] as num).toDouble(),
        transactionId: map['transaction_id'] as int?,
        paidAt: map['paid_at'] == null
            ? null
            : DateTime.parse(map['paid_at'] as String),
      );
}
