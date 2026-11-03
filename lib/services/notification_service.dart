import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/bill_model.dart';
import '../models/goal_model.dart';
import '../models/pay_later_model.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

class NotificationSettings {
  const NotificationSettings({
    required this.enabled,
    required this.billAdvanceEnabled,
    required this.billDueEnabled,
    required this.billOverdueEnabled,
    required this.budgetAlertsEnabled,
    required this.lowBalanceEnabled,
    required this.savingsReminderEnabled,
    required this.advanceDays,
    required this.hour,
    required this.minute,
    required this.lowBalanceThreshold,
  });

  final bool enabled;
  final bool billAdvanceEnabled;
  final bool billDueEnabled;
  final bool billOverdueEnabled;
  final bool budgetAlertsEnabled;
  final bool lowBalanceEnabled;
  final bool savingsReminderEnabled;
  final int advanceDays;
  final int hour;
  final int minute;
  final double lowBalanceThreshold;
}

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final _notifications = FlutterLocalNotificationsPlugin();
  final selectedPayload = ValueNotifier<String?>(null);
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Manila'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        if (response.payload?.isNotEmpty ?? false) {
          selectedPayload.value = response.payload;
        }
      },
    );
    final launch = await _notifications.getNotificationAppLaunchDetails();
    final payload = launch?.notificationResponse?.payload;
    if (launch?.didNotificationLaunchApp == true &&
        (payload?.isNotEmpty ?? false)) {
      selectedPayload.value = payload;
    }
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _notifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _notifications
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          true;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      return await _notifications
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          true;
    }
    return true;
  }

  Future<void> syncScheduled({
    required List<BillModel> bills,
    required List<PayLaterModel> payLaterPlans,
    required List<PayLaterInstallment> payLaterInstallments,
    required List<GoalModel> goals,
    required NotificationSettings settings,
  }) async {
    await initialize();
    await _cancelScheduled();
    if (!settings.enabled) return;

    for (final bill in bills) {
      if (bill.id == null || !bill.isActive || bill.walletId == null) continue;
      await _scheduleBillNotifications(bill, settings);
    }
    for (final plan in payLaterPlans) {
      if (plan.id == null || !plan.isActive) continue;
      final next = payLaterInstallments
          .where((item) => item.planId == plan.id && !item.isPaid)
          .firstOrNull;
      if (next != null) {
        await _schedulePayLaterNotifications(plan, next, settings);
      }
    }
    if (settings.savingsReminderEnabled &&
        goals.any((goal) => !goal.isCompleted)) {
      await _scheduleSavingsReminder(settings);
    }
  }

  Future<void> _schedulePayLaterNotifications(
    PayLaterModel plan,
    PayLaterInstallment installment,
    NotificationSettings settings,
  ) async {
    final now = DateTime.now();
    final dueAt = DateTime(
      installment.dueDate.year,
      installment.dueDate.month,
      installment.dueDate.day,
      settings.hour,
      settings.minute,
    );
    final amount = money(installment.amount);
    if (settings.billAdvanceEnabled) {
      final advanceAt = dueAt.subtract(Duration(days: settings.advanceDays));
      if (advanceAt.isAfter(now)) {
        await _schedule(
          id: _payLaterNotificationId(installment.id!, 0),
          date: advanceAt,
          title: '${plan.provider} installment is coming up',
          body: '$amount for ${plan.item} is due soon.',
          payload: 'payments:${plan.id}',
        );
      }
    }
    if (settings.billDueEnabled) {
      final alertAt = dueAt.isAfter(now)
          ? dueAt
          : now.add(const Duration(seconds: 8));
      await _schedule(
        id: _payLaterNotificationId(installment.id!, 1),
        date: alertAt,
        title: '${plan.provider} installment is due',
        body: '$amount will be recorded from ${plan.walletName}.',
        payload: 'payments:${plan.id}',
      );
    }
    if (settings.billOverdueEnabled) {
      final overdueAt = dueAt.add(const Duration(days: 1));
      await _schedule(
        id: _payLaterNotificationId(installment.id!, 2),
        date: overdueAt.isAfter(now)
            ? overdueAt
            : now.add(const Duration(seconds: 9)),
        title: '${plan.provider} installment status',
        body: 'Open Budgy to verify the $amount automatic payment.',
        payload: 'payments:${plan.id}',
      );
    }
  }

  DateTime nextUnpaidBillDue(BillModel bill, DateTime now) {
    final offset = bill.lastPaidMonth == monthKey(now) ? 1 : 0;
    return DateTime(now.year, now.month + offset, bill.dueDay);
  }

  Future<void> _scheduleBillNotifications(
    BillModel bill,
    NotificationSettings settings,
  ) async {
    final now = DateTime.now();
    final due = nextUnpaidBillDue(bill, now);
    final dueAt = DateTime(
      due.year,
      due.month,
      due.day,
      settings.hour,
      settings.minute,
    );
    final amount = money(bill.amount);
    final overdueAt = dueAt.add(const Duration(days: 1));
    final isOverdue = !overdueAt.isAfter(now);

    if (settings.billAdvanceEnabled) {
      final advanceAt = dueAt.subtract(Duration(days: settings.advanceDays));
      if (advanceAt.isAfter(now)) {
        await _schedule(
          id: _billNotificationId(bill.id!, 0),
          date: advanceAt,
          title: '${bill.name} is coming up',
          body:
              '$amount is due in ${settings.advanceDays} day${settings.advanceDays == 1 ? '' : 's'}.',
          payload: 'bills:${bill.id}',
        );
      }
    }
    if (settings.billDueEnabled && !isOverdue) {
      final date = dueAt.isAfter(now)
          ? dueAt
          : now.add(const Duration(seconds: 6));
      await _schedule(
        id: _billNotificationId(bill.id!, 1),
        date: date,
        title: '${bill.name} is due today',
        body:
            '$amount is due${bill.walletName == null ? '' : ' from ${bill.walletName}'}.',
        payload: 'bills:${bill.id}',
      );
    }
    if (settings.billOverdueEnabled) {
      await _schedule(
        id: _billNotificationId(bill.id!, 2),
        date: overdueAt.isAfter(now)
            ? overdueAt
            : now.add(const Duration(seconds: 7)),
        title: '${bill.name} may be overdue',
        body: 'Record the $amount payment in Budgy if you already paid it.',
        payload: 'bills:${bill.id}',
      );
    }
  }

  Future<void> _scheduleSavingsReminder(NotificationSettings settings) async {
    var next = DateTime.now();
    final daysUntilSunday = (DateTime.sunday - next.weekday) % 7;
    next = DateTime(
      next.year,
      next.month,
      next.day + daysUntilSunday,
      settings.hour,
      settings.minute,
    );
    if (!next.isAfter(DateTime.now())) next = next.add(const Duration(days: 7));
    await _notifications.zonedSchedule(
      id: _savingsReminderId,
      title: 'Keep your savings goal moving',
      body: 'A small contribution today can bring your goal closer.',
      scheduledDate: _localDate(next),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: 'goals',
    );
  }

  Future<void> showBudgetAlert({
    required int id,
    required String title,
    required String body,
  }) => _show(
    id: _budgetIdOffset + id,
    title: title,
    body: body,
    payload: 'budget',
  );

  Future<void> showLowBalanceAlert({
    required int walletId,
    required String walletName,
    required double balance,
  }) => _show(
    id: _lowBalanceIdOffset + walletId,
    title: 'Low balance in $walletName',
    body: 'Your available balance is ${money(balance)}.',
    payload: 'wallets:$walletId',
  );

  Future<void> showTestNotification() => _show(
    id: _testNotificationId,
    title: 'Budgy notifications are ready',
    body: 'You will receive the reminders enabled in Settings.',
    payload: 'settings',
  );

  Future<void> _schedule({
    required int id,
    required DateTime date,
    required String title,
    required String body,
    required String payload,
  }) => _notifications.zonedSchedule(
    id: id,
    title: title,
    body: body,
    scheduledDate: _localDate(date),
    notificationDetails: _details,
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    payload: payload,
  );

  Future<void> _show({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    await initialize();
    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
      payload: payload,
    );
  }

  Future<void> cancelBill(int billId) async {
    await initialize();
    for (var type = 0; type < 3; type++) {
      await _notifications.cancel(id: _billNotificationId(billId, type));
    }
  }

  Future<void> cancelAll() async {
    await initialize();
    await _notifications.cancelAll();
  }

  Future<void> _cancelScheduled() async {
    final pending = await _notifications.pendingNotificationRequests();
    for (final item in pending) {
      if ((item.id >= _billIdOffset && item.id < _budgetIdOffset) ||
          (item.id >= _payLaterIdOffset && item.id < _testNotificationId) ||
          item.id == _savingsReminderId) {
        await _notifications.cancel(id: item.id);
      }
    }
  }

  tz.TZDateTime _localDate(DateTime date) => tz.TZDateTime(
    tz.local,
    date.year,
    date.month,
    date.day,
    date.hour,
    date.minute,
    date.second,
  );

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'budgy_reminders',
      'Budgy reminders',
      channelDescription: 'Bill, budget, balance, and savings reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
  );

  static const _billIdOffset = 100000;
  static const _savingsReminderId = 200001;
  static const _budgetIdOffset = 300000;
  static const _lowBalanceIdOffset = 400000;
  static const _payLaterIdOffset = 500000;
  static const _testNotificationId = 900001;

  int _billNotificationId(int billId, int type) =>
      _billIdOffset + billId * 10 + type;

  int _payLaterNotificationId(int installmentId, int type) =>
      _payLaterIdOffset + installmentId * 10 + type;
}
