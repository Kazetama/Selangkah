import 'package:flutter/material.dart';

import '../data/models/habit_step.dart';
import '../utils/habit_ui_helpers.dart';

class StepCard extends StatelessWidget {
  final HabitStep step;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const StepCard({
    super.key,
    required this.step,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = HabitUiHelpers.categoryColor(step.category);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(HabitUiHelpers.categoryIcon(step.category), color: color),
        ),
        title: Text(
          step.title,
          style: TextStyle(
            decoration:
                step.isCompletedToday ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          '${step.formattedTime} WIB • ${step.scheduleLabel}'
          '${step.notificationsEnabled ? '' : ' • Notif Off'}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(value: step.isCompletedToday, onChanged: onToggle),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
