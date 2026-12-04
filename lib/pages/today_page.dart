import 'package:flutter/material.dart';

import '../components/step_card.dart';
import '../components/step_form_dialog.dart';
import '../data/app_controller.dart';
import '../utils/habit_ui_helpers.dart';

class TodayPage extends StatelessWidget {
  final AppController controller;

  const TodayPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final steps = controller.steps;
    final completedCount = steps.where((s) => s.isCompletedToday).length;
    final totalCount = steps.length;
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (settings.nickname != null && settings.nickname!.isNotEmpty) ...[
          Text(
            'Halo, ${settings.nickname}!',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${controller.daysUntilGraduation} Hari Lagi • Target Wisuda ${HabitUiHelpers.formatMonthYear(settings.graduationTarget)}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text('Satu langkah kecil setiap hari menuju versi terbaikmu.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$completedCount dari $totalCount langkah selesai',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Chip(label: Text('Streak: ${settings.currentStreak} hari')),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Daftar Pengingat Hari Ini',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (steps.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text('Belum ada langkah. Tekan tombol + untuk menambah.'),
            ),
          )
        else
          ...steps.map(
            (step) => StepCard(
              step: step,
              onToggle: (val) => controller.toggleStep(step, val),
              onEdit: () => showStepFormDialog(
                context: context,
                generateNotificationId: controller.generateNextNotificationId,
                onSave: (s, {required isEdit}) =>
                    controller.saveStep(s, isEdit: isEdit),
                existing: step,
              ),
              onDelete: () => controller.deleteStep(step),
            ),
          ),
      ],
    );
  }
}
