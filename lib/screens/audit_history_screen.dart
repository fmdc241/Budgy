import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/audit_entry.dart';
import '../providers/app_provider.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';

class AuditHistoryScreen extends StatelessWidget {
  const AuditHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<AppProvider>().auditEntries;
    return Scaffold(
      appBar: AppBar(title: const Text('Activity history')),
      body: entries.isEmpty
          ? const EmptyState(
              icon: Icons.history_rounded,
              title: 'No activity yet',
              message: 'New changes will appear here with their date and time.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) => _AuditCard(entry: entries[index]),
            ),
    );
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({required this.entry});

  final AuditEntry entry;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        child: Icon(entry.undone ? Icons.undo_rounded : Icons.history_rounded),
      ),
      title: Text(
        entry.description,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        '${entry.action}${entry.undone ? ' · Undone' : ''}\n${shortDate(entry.createdAt)} · ${TimeOfDay.fromDateTime(entry.createdAt).format(context)}',
      ),
      isThreeLine: true,
      trailing: entry.canUndo
          ? TextButton(
              onPressed: () => _undo(context),
              child: const Text('Undo'),
            )
          : null,
    ),
  );

  Future<void> _undo(BuildContext context) async {
    final changed = await context.read<AppProvider>().undoAudit(entry);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          changed ? 'Change undone.' : 'This change cannot be undone.',
        ),
      ),
    );
  }
}
