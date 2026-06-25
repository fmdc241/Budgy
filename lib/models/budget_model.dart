class BudgetModel {
  BudgetModel({this.id, required this.category, required this.month, required this.limit});

  final int? id;
  final String category;
  final String month;
  final double limit;

  BudgetModel copyWith({int? id, String? category, String? month, double? limit}) {
    return BudgetModel(
      id: id ?? this.id,
      category: category ?? this.category,
      month: month ?? this.month,
      limit: limit ?? this.limit,
    );
  }

  Map<String, Object?> toMap() => {'id': id, 'category': category, 'month': month, 'limit_amount': limit};

  factory BudgetModel.fromMap(Map<String, Object?> map) => BudgetModel(
        id: map['id'] as int?,
        category: map['category'] as String,
        month: map['month'] as String,
        limit: (map['limit_amount'] as num).toDouble(),
      );
}
