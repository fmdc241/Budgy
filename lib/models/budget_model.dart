class BudgetModel {
  BudgetModel({
    this.id,
    this.category,
    required this.periodType,
    required this.periodKey,
    this.isRecurring = false,
    required this.limit,
    this.recoveryAmount = 0,
    this.recoveryCoveredDeficit = 0,
    this.recoverySourceKey,
    this.recoveryStartKey,
    this.recoveryInstallments = 0,
    this.rebalanceStartKey,
    this.rebalanceEndMonth,
    this.rebalanceDailyLimit = 0,
  });

  final int? id;
  final String? category;
  final String periodType;
  final String periodKey;
  final bool isRecurring;
  final double limit;
  final double recoveryAmount;
  final double recoveryCoveredDeficit;
  final String? recoverySourceKey;
  final String? recoveryStartKey;
  final int recoveryInstallments;
  final String? rebalanceStartKey;
  final String? rebalanceEndMonth;
  final double rebalanceDailyLimit;

  bool get isWeekly => periodType == 'weekly';
  bool get isOverall => category == null;
  bool get hasRecoveryPlan =>
      recoveryAmount > 0 &&
      recoveryStartKey != null &&
      recoveryInstallments > 0;
  bool get hasRebalancePlan =>
      rebalanceStartKey != null &&
      rebalanceEndMonth != null &&
      rebalanceDailyLimit > 0;

  BudgetModel copyWith({
    int? id,
    String? category,
    bool clearCategory = false,
    String? periodType,
    String? periodKey,
    bool? isRecurring,
    double? limit,
    double? recoveryAmount,
    double? recoveryCoveredDeficit,
    String? recoverySourceKey,
    String? recoveryStartKey,
    int? recoveryInstallments,
    bool clearRecovery = false,
    String? rebalanceStartKey,
    String? rebalanceEndMonth,
    double? rebalanceDailyLimit,
    bool clearRebalance = false,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      category: clearCategory ? null : category ?? this.category,
      periodType: periodType ?? this.periodType,
      periodKey: periodKey ?? this.periodKey,
      isRecurring: isRecurring ?? this.isRecurring,
      limit: limit ?? this.limit,
      recoveryAmount: clearRecovery ? 0 : recoveryAmount ?? this.recoveryAmount,
      recoveryCoveredDeficit: clearRecovery
          ? 0
          : recoveryCoveredDeficit ?? this.recoveryCoveredDeficit,
      recoverySourceKey: clearRecovery
          ? null
          : recoverySourceKey ?? this.recoverySourceKey,
      recoveryStartKey: clearRecovery
          ? null
          : recoveryStartKey ?? this.recoveryStartKey,
      recoveryInstallments: clearRecovery
          ? 0
          : recoveryInstallments ?? this.recoveryInstallments,
      rebalanceStartKey: clearRebalance
          ? null
          : rebalanceStartKey ?? this.rebalanceStartKey,
      rebalanceEndMonth: clearRebalance
          ? null
          : rebalanceEndMonth ?? this.rebalanceEndMonth,
      rebalanceDailyLimit: clearRebalance
          ? 0
          : rebalanceDailyLimit ?? this.rebalanceDailyLimit,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'category': category ?? '',
    'month': periodKey,
    'period_type': periodType,
    'is_recurring': isRecurring ? 1 : 0,
    'limit_amount': limit,
    'recovery_amount': recoveryAmount,
    'recovery_covered_deficit': recoveryCoveredDeficit,
    'recovery_source_key': recoverySourceKey,
    'recovery_start_key': recoveryStartKey,
    'recovery_installments': recoveryInstallments,
    'rebalance_start_key': rebalanceStartKey,
    'rebalance_end_month': rebalanceEndMonth,
    'rebalance_daily_limit': rebalanceDailyLimit,
  };

  factory BudgetModel.fromMap(Map<String, Object?> map) {
    final storedCategory = map['category'] as String?;
    return BudgetModel(
      id: map['id'] as int?,
      category: storedCategory == null || storedCategory.isEmpty
          ? null
          : storedCategory,
      periodType: map['period_type'] as String? ?? 'monthly',
      periodKey: map['month'] as String,
      isRecurring: (map['is_recurring'] as num? ?? 0) == 1,
      limit: (map['limit_amount'] as num).toDouble(),
      recoveryAmount: (map['recovery_amount'] as num? ?? 0).toDouble(),
      recoveryCoveredDeficit: (map['recovery_covered_deficit'] as num? ?? 0)
          .toDouble(),
      recoverySourceKey: map['recovery_source_key'] as String?,
      recoveryStartKey: map['recovery_start_key'] as String?,
      recoveryInstallments: map['recovery_installments'] as int? ?? 0,
      rebalanceStartKey: map['rebalance_start_key'] as String?,
      rebalanceEndMonth: map['rebalance_end_month'] as String?,
      rebalanceDailyLimit: (map['rebalance_daily_limit'] as num? ?? 0)
          .toDouble(),
    );
  }
}
