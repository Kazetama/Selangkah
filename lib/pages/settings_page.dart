import 'package:flutter/material.dart';

import '../data/app_controller.dart';
import '../utils/habit_ui_helpers.dart';

class SettingsPage extends StatelessWidget {
  final AppController controller;

  const SettingsPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.school_outlined),
          title: const Text('Target Wisuda'),
          subtitle: Text(
            HabitUiHelpers.formatMonthYear(controller.settings.graduationTarget),
          ),
          trailing: const Icon(Icons.edit_calendar_outlined),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: controller.settings.graduationTarget,
              firstDate: DateTime.now(),
              lastDate: DateTime(2035, 12, 31),
            );
            if (picked != null) {
              await controller.updateGraduationDate(picked);
            }
          },
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.notifications_active_outlined),
          title: const Text('Tes Notifikasi'),
          subtitle: const Text('Kirim notifikasi percobaan ke HP sekarang'),
          trailing: FilledButton(
            onPressed: () async {
              await controller.sendTestNotification();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notifikasi percobaan dikirim.')),
              );
            },
            child: const Text('Tes'),
          ),
        ),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Selangkah'),
          subtitle: Text('Versi 1.0.0 • Offline Habit & Reminder Tracker'),
        ),
      ],
    );
  }
}
