import 'package:flutter/material.dart';

import '../../logic/date_range.dart';
import '../../logic/format.dart';
import '../../models/task.dart';
import '../../models/time_entry.dart';
import 'common.dart';

/// One tracked session in a list.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.task,
    required this.onTap,
    this.showDate = false,
  });

  final TimeEntry entry;
  final Task? task;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    String time(DateTime value) =>
        TimeOfDay.fromDateTime(value).format(context);
    final nights = DateRange(dateOnly(entry.start), dateOnly(entry.end))
        .dayCount;
    final details = [
      if (showDate) formatShortDate(entry.start),
      '${time(entry.start)} – ${time(entry.end)}'
          '${nights > 0 ? ' (+$nights day)' : ''}',
      if (entry.note.isNotEmpty) entry.note,
    ];
    return ListTile(
      onTap: onTap,
      leading: TaskAvatar(task: task, radius: 18),
      title: Text(
        task?.name ?? 'Unknown task',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        details.join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        formatDuration(entry.duration),
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}
