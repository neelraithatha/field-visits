import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/visit.dart';
import 'providers/visit_providers.dart';

void main() => runApp(const ProviderScope(child: FieldVisitsApp()));

class FieldVisitsApp extends StatelessWidget {
  const FieldVisitsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Field visits',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      useMaterial3: true,
    ),
    home: const TodayVisitsScreen(),
  );
}

class TodayVisitsScreen extends ConsumerWidget {
  const TodayVisitsScreen({super.key});

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncServiceProvider).start();
    final offline = ref.watch(offlineModeProvider);
    final visits = ref.watch(visitListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's visits"),
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Offline'),
              Switch(
                value: offline,
                onChanged: (value) {
                  ref.read(offlineModeProvider.notifier).state = value;
                  if (!value) ref.read(syncServiceProvider).syncNow();
                },
              ),
            ],
          ),
          IconButton(
            tooltip: 'Refresh visits',
            onPressed: () => ref.invalidate(visitListProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: visits.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load visits: $error')),
        data: (allVisits) {
          final today = allVisits
              .where((visit) => _isToday(visit.createdAt))
              .toList();
          if (today.isEmpty)
            return const Center(child: Text('No visits logged today.'));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: today.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final visit = today[index];
              return Card(
                child: ListTile(
                  title: Text(visit.shopName),
                  subtitle: Text('${visit.outcome}\n${visit.note}'),
                  isThreeLine: visit.note.isNotEmpty,
                  trailing: _SyncBadge(status: visit.syncStatus),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const LogVisitScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
    );
  }
}

class _SyncBadge extends StatelessWidget {
  const _SyncBadge({required this.status});
  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color) = switch (status) {
      SyncStatus.pending => (
        'Pending',
        Icons.cloud_upload_outlined,
        Colors.orange,
      ),
      SyncStatus.synced => ('Synced', Icons.cloud_done_outlined, Colors.green),
      SyncStatus.failed => ('Failed', Icons.cloud_off_outlined, Colors.red),
    };
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

class LogVisitScreen extends ConsumerStatefulWidget {
  const LogVisitScreen({super.key});

  @override
  ConsumerState<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends ConsumerState<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopController = TextEditingController();
  final _noteController = TextEditingController();
  String? _outcome;
  bool _saving = false;

  @override
  void dispose() {
    _shopController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(saveVisitProvider)(
        Visit.create(
          shopName: _shopController.text.trim(),
          outcome: _outcome!,
          note: _noteController.text.trim(),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save visit: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Log a visit')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            controller: _shopController,
            decoration: const InputDecoration(
              labelText: 'Shop name',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a shop name'
                : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _outcome,
            decoration: const InputDecoration(
              labelText: 'Outcome',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'Successful', child: Text('Successful')),
              DropdownMenuItem(
                value: 'Follow-up needed',
                child: Text('Follow-up needed'),
              ),
              DropdownMenuItem(value: 'No contact', child: Text('No contact')),
            ],
            onChanged: (value) => setState(() => _outcome = value),
            validator: (value) => value == null ? 'Choose an outcome' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _noteController,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Notes',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save visit'),
          ),
        ],
      ),
    ),
  );
}
