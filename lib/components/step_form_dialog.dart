import 'package:flutter/material.dart';

import '../data/models/habit_step.dart';

Future<void> showStepFormDialog({
  required BuildContext context,
  required int Function() generateNotificationId,
  required Future<void> Function(HabitStep step, {required bool isEdit}) onSave,
  HabitStep? existing,
}) async {
  final titleController = TextEditingController(text: existing?.title ?? '');
  var category = existing?.category ?? HabitCategory.general;
  var selectedTime =
      TimeOfDay(hour: existing?.hour ?? 7, minute: existing?.minute ?? 0);
  var selectedDays = List<int>.from(existing?.activeDays ?? HabitStep.allDays);
  var notificationsEnabled = existing?.notificationsEnabled ?? true;

  const dayLabels = {
    1: 'Sen',
    2: 'Sel',
    3: 'Rab',
    4: 'Kam',
    5: 'Jum',
    6: 'Sab',
    7: 'Min',
  };

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text(existing == null ? 'Tambah Langkah' : 'Edit Langkah'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Judul Langkah',
                  hintText: 'Misal: Latihan Gym — Push Day',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<HabitCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: HabitCategory.values
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => category = val);
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Jam Notifikasi'),
                subtitle: Text(
                  '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')} WIB',
                ),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final picked = await showTimePicker(
                      context: ctx, initialTime: selectedTime);
                  if (picked != null) {
                    setDialogState(() => selectedTime = picked);
                  }
                },
              ),
              const SizedBox(height: 8),
              const Text('Hari Aktif',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: HabitStep.allDays.map((day) {
                  return FilterChip(
                    label: Text(dayLabels[day]!),
                    selected: selectedDays.contains(day),
                    onSelected: (val) {
                      setDialogState(() {
                        if (val && !selectedDays.contains(day)) {
                          selectedDays.add(day);
                        } else if (!val && selectedDays.length > 1) {
                          selectedDays.remove(day);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktifkan Notifikasi'),
                value: notificationsEnabled,
                onChanged: (val) =>
                    setDialogState(() => notificationsEnabled = val),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final title = titleController.text.trim();
              if (title.isEmpty) return;

              final step = HabitStep(
                id: existing?.id ??
                    DateTime.now().microsecondsSinceEpoch.toString(),
                notificationId:
                    existing?.notificationId ?? generateNotificationId(),
                title: title,
                category: category,
                hour: selectedTime.hour,
                minute: selectedTime.minute,
                activeDays: selectedDays..sort(),
                notificationsEnabled: notificationsEnabled,
                isCompletedToday: existing?.isCompletedToday ?? false,
              );
              await onSave(step, isEdit: existing != null);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
}
