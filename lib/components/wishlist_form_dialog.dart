import 'package:material_ui/material_ui.dart';

import '../data/models/habit_category.dart';
import '../data/models/wishlist_item.dart';
import '../utils/habit_ui_helpers.dart';

/// Menampilkan dialog tambah/edit Wishlist (impian / target perubahan).
Future<void> showWishlistFormDialog({
  required BuildContext context,
  required Future<void> Function(WishlistItem item, {required bool isEdit})
      onSave,
  WishlistItem? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _WishlistFormDialog(
      onSave: onSave,
      existing: existing,
    ),
  );
}

class _WishlistFormDialog extends StatefulWidget {
  final Future<void> Function(WishlistItem item, {required bool isEdit}) onSave;
  final WishlistItem? existing;

  const _WishlistFormDialog({
    required this.onSave,
    this.existing,
  });

  @override
  State<_WishlistFormDialog> createState() => _WishlistFormDialogState();
}

class _WishlistFormDialogState extends State<_WishlistFormDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late HabitCategory _category;
  DateTime? _targetDate;
  String? _titleError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existing?.title ?? '');
    _descController =
        TextEditingController(text: widget.existing?.description ?? '');
    _category = widget.existing?.category ?? HabitCategory.general;
    _targetDate = widget.existing?.targetDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = DateTime(today.year - 1, 1, 1);
    final lastDate = DateTime(today.year + 15, 12, 31);

    var initial = _targetDate ?? DateTime(today.year + 1, today.month, today.day);
    if (initial.isBefore(firstDate)) initial = today;
    if (initial.isAfter(lastDate)) initial = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Judul wishlist wajib diisi.');
      return;
    }

    setState(() {
      _titleError = null;
      _saving = true;
    });

    final item = WishlistItem(
      id: widget.existing?.id ?? '',
      title: title,
      description: _descController.text.trim(),
      category: _category,
      targetDate: _targetDate,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      isAchieved: widget.existing?.isAchieved ?? false,
      achievedAt: widget.existing?.achievedAt,
    );

    try {
      await widget.onSave(item, isEdit: widget.existing != null);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Wishlist Baru' : 'Edit Wishlist'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Impian / Target Perubahan',
                hintText: 'Misal: Rutin gym & badan lebih bugar',
                errorText: _titleError,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_titleError != null) setState(() => _titleError = null);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Alasan / Detail (Opsional)',
                hintText: 'Kenapa target ini penting buat kamu?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<HabitCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: HabitCategory.values
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _category = val);
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: const Text('Target Waktu (Opsional)'),
              subtitle: Text(
                _targetDate == null
                    ? 'Belum ditentukan'
                    : HabitUiHelpers.formatShortDate(_targetDate!),
              ),
              trailing: _targetDate == null
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      tooltip: 'Hapus target waktu',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _targetDate = null),
                    ),
              onTap: _pickTargetDate,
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
