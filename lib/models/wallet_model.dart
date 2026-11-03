class WalletModel {
  WalletModel({
    this.id,
    required this.name,
    this.baseBalance = 0,
    required this.balance,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final double baseBalance;
  final double balance;
  final DateTime createdAt;

  WalletModel copyWith({
    int? id,
    String? name,
    double? baseBalance,
    double? balance,
    DateTime? createdAt,
  }) {
    return WalletModel(
      id: id ?? this.id,
      name: name ?? this.name,
      baseBalance: baseBalance ?? this.baseBalance,
      balance: balance ?? this.balance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'base_balance': baseBalance,
    'balance': balance,
    'created_at': createdAt.toIso8601String(),
  };

  factory WalletModel.fromMap(Map<String, Object?> map) => WalletModel(
    id: map['id'] as int?,
    name: map['name'] as String,
    baseBalance: (map['base_balance'] as num? ?? 0).toDouble(),
    balance: (map['balance'] as num).toDouble(),
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}
