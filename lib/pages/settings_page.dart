import 'package:material_ui/material_ui.dart';

import '../data/app_controller.dart';
import '../data/models/app_settings.dart';
import '../utils/habit_ui_helpers.dart';

/// Tab 4: Pengaturan Profil, Tanggal Hari ke-1, Pengingat Pagi & Malam, dan Tema.
class SettingsPage extends StatelessWidget {
  final AppController controller;

  const SettingsPage({super.key, required this.controller});

  Future<void> _editNickname(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _NicknameDialog(
        initialName: controller.settings.nickname ?? '',
        onSave: controller.updateNickname,
      ),
    );
  }

  Future<void> _pickJourneyStartDate(BuildContext context) async {
    final today = controller.todayDate;
    final firstDate = DateTime(2020, 1, 1);
    final lastDate = today;

    var initial = controller.settings.journeyStartDate;
    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(lastDate)) initial = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      await controller.updateJourneyStartDate(picked);
    }
  }

  Future<void> _pickMorningTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: controller.settings.morningReminderHour,
        minute: controller.settings.morningReminderMinute,
      ),
    );
    if (picked != null) {
      final result = await controller.updateMorningReminder(
        hour: picked.hour,
        minute: picked.minute,
      );
      if (!context.mounted) return;
      _showSyncFeedback(context, 'Pengingat pagi diperbarui.', result.usedInexactFallback);
    }
  }

  Future<void> _pickEveningTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: controller.settings.eveningReminderHour,
        minute: controller.settings.eveningReminderMinute,
      ),
    );
    if (picked != null) {
      final result = await controller.updateEveningReminder(
        hour: picked.hour,
        minute: picked.minute,
      );
      if (!context.mounted) return;
      _showSyncFeedback(context, 'Check-in malam diperbarui.', result.usedInexactFallback);
    }
  }

  void _showSyncFeedback(
    BuildContext context,
    String baseMessage,
    bool usedInexactFallback,
  ) {
    final message = usedInexactFallback
        ? '$baseMessage (mode hemat daya/inexact)'
        : baseMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          'Profil & Perjalanan',
          style: theme.textTheme.titleSmall?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.person_outline),
          title: const Text('Nama Panggilan'),
          subtitle: Text(
            (settings.nickname?.trim().isNotEmpty ?? false)
                ? settings.nickname!
                : 'Pejuang',
          ),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () => _editNickname(context),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.calendar_today_outlined),
          title: const Text('Mulai Perjalanan (Hari ke-1)'),
          subtitle: Text(
            '${HabitUiHelpers.formatShortDate(settings.journeyStartDate)} • Saat ini Hari ke-${controller.summary.currentDayNumber}',
          ),
          trailing: const Icon(Icons.edit_calendar_outlined),
          onTap: () => _pickJourneyStartDate(context),
        ),
        const Divider(height: 24),
        Text(
          'Pengingat Harian (Pagi & Malam)',
          style: theme.textTheme.titleSmall?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.wb_sunny_outlined),
          title: const Text('Pengingat Pagi'),
          subtitle: Text(
            settings.morningReminderEnabled
                ? 'Aktif setiap hari pukul ${settings.formattedMorningTime}'
                : 'Nonaktif',
          ),
          value: settings.morningReminderEnabled,
          onChanged: (val) => controller.updateMorningReminder(enabled: val),
        ),
        if (settings.morningReminderEnabled)
          ListTile(
            contentPadding: const EdgeInsets.only(left: 40),
            title: const Text('Jam Pengingat Pagi'),
            trailing: FilledButton.tonal(
              onPressed: () => _pickMorningTime(context),
              child: Text(settings.formattedMorningTime),
            ),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.nights_stay_outlined),
          title: const Text('Check-in Malam'),
          subtitle: Text(
            settings.eveningReminderEnabled
                ? '"Gimana progresmu hari ini?" pukul ${settings.formattedEveningTime}'
                : 'Nonaktif',
          ),
          value: settings.eveningReminderEnabled,
          onChanged: (val) => controller.updateEveningReminder(enabled: val),
        ),
        if (settings.eveningReminderEnabled)
          ListTile(
            contentPadding: const EdgeInsets.only(left: 40),
            title: const Text('Jam Check-in Malam'),
            trailing: FilledButton.tonal(
              onPressed: () => _pickEveningTime(context),
              child: Text(settings.formattedEveningTime),
            ),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.public_outlined),
          title: const Text('Zona Waktu Perangkat'),
          subtitle: Text(controller.localTimeZoneLabel),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.notifications_active_outlined),
          title: const Text('Tes Notifikasi Check-in'),
          subtitle: const Text(
            'Kirim contoh notifikasi "Gimana progresmu hari ini?" sekarang',
          ),
          trailing: FilledButton(
            onPressed: () async {
              final sent = await controller.sendTestNotification();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    sent
                        ? 'Notifikasi percobaan dikirim.'
                        : 'Notifikasi tidak didukung atau belum diizinkan di perangkat ini.',
                  ),
                ),
              );
            },
            child: const Text('Tes'),
          ),
        ),
        const Divider(height: 24),
        Text(
          'Tampilan',
          style: theme.textTheme.titleSmall?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        SegmentedButton<AppThemePreference>(
          segments: AppThemePreference.values
              .map(
                (pref) => ButtonSegment(
                  value: pref,
                  label: Text(pref.label),
                ),
              )
              .toList(),
          selected: {settings.themePreference},
          onSelectionChanged: (selection) =>
              controller.updateThemePreference(selection.first),
        ),
        const Divider(height: 28),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(4),
              child: Image.asset(
                'assets/images/logo.png',
                width: 32,
                height: 32,
                semanticLabel: 'Logo Selangkah',
              ),
            ),
          ),
          title: const Text('Selangkah'),
          subtitle: const Text(
            'Versi 2.0.0 • Pendamping Perjalanan Perubahan, Kebiasaan & Wishlist Offline',
          ),
        ),
      ],
    );
  }
}

class _NicknameDialog extends StatefulWidget {
  final String initialName;
  final Future<void> Function(String nickname) onSave;

  const _NicknameDialog({
    required this.initialName,
    required this.onSave,
  });

  @override
  State<_NicknameDialog> createState() => _NicknameDialogState();
}

class _NicknameDialogState extends State<_NicknameDialog> {
  late final TextEditingController _controller;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final clean = _controller.text.trim();
    if (clean.isEmpty) {
      setState(() => _errorText = 'Nama panggilan tidak boleh kosong.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(clean);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Nama Panggilan'),
      content: TextField(
        controller: _controller,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: 'Nama Panggilan',
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) {
          if (_errorText != null) setState(() => _errorText = null);
        },
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
