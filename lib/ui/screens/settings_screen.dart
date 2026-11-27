import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../logic/csv_export.dart';
import '../../state/tracker_store.dart';
import '../actions.dart';
import '../tracker_scope.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _export(BuildContext context, TrackerStore store) async {
    final csv = buildCsv(store.tasks, store.entries);
    try {
      await Clipboard.setData(ClipboardData(text: csv));
    } on PlatformException {
      if (context.mounted) showMessage(context, 'Could not copy the data');
      return;
    }
    if (context.mounted) {
      showMessage(
        context,
        'Copied ${store.entries.length} sessions. Paste into a spreadsheet.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = TrackerScope.of(context);
    final theme = Theme.of(context);
    final archived = store.archivedTasks;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Week starts on', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: DateTime.saturday, label: Text('Sat')),
                ButtonSegment(value: DateTime.sunday, label: Text('Sun')),
                ButtonSegment(value: DateTime.monday, label: Text('Mon')),
              ],
              selected: {store.weekStart},
              onSelectionChanged: (selection) =>
                  store.setWeekStart(selection.first),
            ),
            const Divider(height: 32),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.table_view_outlined),
              title: const Text('Copy history as CSV'),
              subtitle: const Text('Finished sessions, to the clipboard'),
              onTap: () => _export(context, store),
            ),
            const Divider(height: 32),
            Text('Archived tasks', style: theme.textTheme.titleMedium),
            if (archived.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('No archived tasks.'),
              ),
            for (final task in archived)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: TaskAvatar(task: task, radius: 18),
                title: Text(task.name),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Restore ${task.name}',
                      icon: const Icon(Icons.unarchive_outlined),
                      onPressed: () => store.setArchived(task.id, false),
                    ),
                    IconButton(
                      tooltip: 'Delete ${task.name}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await confirmDeleteTask(context, task)) {
                          store.deleteTask(task.id);
                        }
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
