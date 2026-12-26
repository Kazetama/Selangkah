import 'package:material_ui/material_ui.dart';

import '../data/models/daily_log.dart';
import '../utils/habit_ui_helpers.dart';

/// Dialog check-in harian: "Gimana progresmu hari ini?" (mood + catatan refleksi).
Future<void> showDailyCheckInDialog({
  required BuildContext context,
  required int dayNumber,
  required String initialReflection,
  DailyMood? initialMood,
  required Future<void> Function(
    String reflection,
    DailyMood? mood, {
    required bool clearMood,
  }) onSave,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _DailyCheckInDialog(
      dayNumber: dayNumber,
      initialReflection: initialReflection,
      initialMood: initialMood,
      onSave: onSave,
    ),
  );
}

class _DailyCheckInDialog extends StatefulWidget {
  final int dayNumber;
  final String initialReflection;
  final DailyMood? initialMood;
  final Future<void> Function(
    String reflection,
    DailyMood? mood, {
    required bool clearMood,
  }) onSave;

  const _DailyCheckInDialog({
    required this.dayNumber,
    required this.initialReflection,
    this.initialMood,
    required this.onSave,
  });

  @override
  State<_DailyCheckInDialog> createState() => _DailyCheckInDialogState();
}

class _DailyCheckInDialogState extends State<_DailyCheckInDialog> {
  late final TextEditingController _reflectionController;
  DailyMood? _selectedMood;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _reflectionController =
        TextEditingController(text: widget.initialReflection);
    _selectedMood = widget.initialMood;
  }

  @override
  void dispose() {
    _reflectionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(
        _reflectionController.text.trim(),
        _selectedMood,
        clearMood: _selectedMood == null,
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Check-in Hari ke-${widget.dayNumber}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gimana progresmu hari ini?',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DailyMood.values.map((mood) {
                final selected = _selectedMood == mood;
                final color = HabitUiHelpers.moodColor(mood);
                return ChoiceChip(
                  avatar: Icon(
                    HabitUiHelpers.moodIcon(mood),
                    size: 18,
                    color: selected ? Colors.white : color,
                  ),
                  label: Text(mood.label),
                  selected: selected,
                  selectedColor: color,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : null,
                  ),
                  onSelected: (val) {
                    setState(() => _selectedMood = val ? mood : null);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reflectionController,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan Progres / Refleksi',
                hintText:
                    'Ceritakan apa yang berhasil kamu lakukan atau pelajari hari ini...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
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
