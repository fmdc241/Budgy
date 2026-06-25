class WalletModel {
  WalletModel({this.id, required this.name, required this.balance, required this.createdAt});

  final int? id;
  final String name;
  final double balance;
  final DateTime createdAt;

  WalletModel copyWith({int? id, String? name, double? balance, DateTime? createdAt}) {
    return WalletModel(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'balance': balance,
        'created_at': createdAt.toIso8601String(),
      };

  factory WalletModel.fromMap(Map<String, Object?> map) => WalletModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        balance: (map['balance'] as num).toDouble(),
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}
