import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/transaction_model.dart';

class BackupService {
  static const _channel = MethodChannel('budgy/files');

  Future<bool> exportJson(Map<String, Object?> data) async {
    final timestamp = DateTime.now().toIso8601String().split('T').first;
    return await _channel.invokeMethod<bool>('saveTextFile', {
          'name': 'Budgy-backup-$timestamp.json',
          'mime': 'application/json',
          'text': const JsonEncoder.withIndent('  ').convert(data),
        }) ??
        false;
  }

  Future<bool> exportCsv(List<TransactionModel> transactions) async {
    final timestamp = DateTime.now().toIso8601String().split('T').first;
    final rows = <List<Object?>>[
      [
        'Date',
        'Type',
        'Amount',
        'Category',
        'Wallet',
        'Destination wallet',
        'Note',
        'Excluded from budget',
      ],
      ...transactions.map(
        (tx) => [
          tx.date.toIso8601String(),
          tx.type,
          tx.amount.toStringAsFixed(2),
          tx.category,
          tx.walletName,
          tx.destinationWalletName ?? '',
          tx.note,
          tx.excludeFromBudget,
        ],
      ),
    ];
    final csv = rows.map((row) => row.map(_csvCell).join(',')).join('\r\n');
    return await _channel.invokeMethod<bool>('saveTextFile', {
          'name': 'Budgy-transactions-$timestamp.csv',
          'mime': 'text/csv',
          'text': csv,
        }) ??
        false;
  }

  Future<Map<String, Object?>?> importJson() async {
    final text = await _channel.invokeMethod<String>('openTextFile');
    if (text == null) return null;
    return Map<String, Object?>.from(jsonDecode(text) as Map);
  }

  Future<void> saveAutomaticBackup(Map<String, Object?> data) =>
      _channel.invokeMethod<void>('saveAutomaticBackup', jsonEncode(data));

  String _csvCell(Object? value) {
    final text = value?.toString() ?? '';
    return '"${text.replaceAll('"', '""')}"';
  }
}
