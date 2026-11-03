class BillModel {
  BillModel({
    this.id,
    required this.name,
    required this.amount,
    required this.dueDay,
    required this.category,
    this.walletId,
    this.walletName,
    this.isActive = true,
    this.lastPaidMonth,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final double amount;
  final int dueDay;
  final String category;
  final int? walletId;
  final String? walletName;
  final bool isActive;
  final String? lastPaidMonth;
  final DateTime createdAt;

  BillModel copyWith({
    int? id,
    String? name,
    double? amount,
    int? dueDay,
    String? category,
    int? walletId,
    String? walletName,
    bool clearWallet = false,
    bool? isActive,
    String? lastPaidMonth,
    bool clearLastPaidMonth = false,
    DateTime? createdAt,
  }) {
    return BillModel(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dueDay: dueDay ?? this.dueDay,
      category: category ?? this.category,
      walletId: clearWallet ? null : walletId ?? this.walletId,
      walletName: clearWallet ? null : walletName ?? this.walletName,
      isActive: isActive ?? this.isActive,
      lastPaidMonth: clearLastPaidMonth
          ? null
          : lastPaidMonth ?? this.lastPaidMonth,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'amount': amount,
    'due_day': dueDay,
    'category': category,
    'wallet_id': walletId,
    'wallet_name': walletName,
    'is_active': isActive ? 1 : 0,
    'last_paid_month': lastPaidMonth,
    'created_at': createdAt.toIso8601String(),
  };

  factory BillModel.fromMap(Map<String, Object?> map) => BillModel(
    id: map['id'] as int?,
    name: map['name'] as String,
    amount: (map['amount'] as num).toDouble(),
    dueDay: map['due_day'] as int,
    category: map['category'] as String,
    walletId: map['wallet_id'] as int?,
    walletName: map['wallet_name'] as String?,
    isActive: (map['is_active'] as num? ?? 1) == 1,
    lastPaidMonth: map['last_paid_month'] as String?,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}
