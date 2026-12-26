import 'package:material_ui/material_ui.dart';

import '../data/models/habit_step.dart';
import '../data/models/wishlist_item.dart';

/// Menampilkan dialog tambah/edit kebiasaan harian dengan validasi & disposal aman.
Future<void> showStepFormDialog({
  required BuildContext context,
  required List<WishlistItem> wishlists,
  required Future<void> Function(HabitStep step, {required bool isEdit}) onSave,
  HabitStep? existing,
  String? preselectedWishlistId,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _StepFormDialog(
      wishlists: wishlists,
      onSave: onSave,
      existing: existing,
      preselectedWishlistId: preselectedWishlistId,
    ),
  );
}

class _StepFormDialog extends StatefulWidget {
  final List<WishlistItem> wishlists;
  final Future<void> Function(HabitStep step, {required bool isEdit}) onSave;
  final HabitStep? existing;
  final String? preselectedWishlistId;

  const _StepFormDialog({
    required this.wishlists,
    required this.onSave,
    this.existing,
    this.preselectedWishlistId,
  });

  @override
  State<_StepFormDialog> createState() => _StepFormDialogState();
}

class _StepFormDialogState extends State<_StepFormDialog> {
  static const _dayLabels = {
    1: 'Sen',
    2: 'Sel',
    3: 'Rab',
    4: 'Kam',
    5: 'Jum',
    6: 'Sab',
    7: 'Min',
  };

  late final TextEditingController _titleController;
  late HabitCategory _category;
  late List<int> _selectedDays;
  String? _selectedWishlistId;
  String? _titleError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existing?.title ?? '');
    _category = widget.existing?.category ?? HabitCategory.general;
    _selectedDays = List<int>.from(
      widget.existing?.normalizedDays ?? HabitStep.allDays,
    );
    final candidateWishlist =
        widget.existing?.wishlistId ?? widget.preselectedWishlistId;
    final exists = widget.wishlists.any((w) => w.id == candidateWishlist);
    _selectedWishlistId = exists ? candidateWishlist : null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Judul kebiasaan wajib diisi.');
      return;
    }

    setState(() {
      _titleError = null;
      _saving = true;
    });

    final sortedDays = List<int>.from(_selectedDays)..sort();
    final step = HabitStep(
      id: widget.existing?.id ?? '',
      title: title,
      category: _category,
      activeDays: sortedDays,
      wishlistId: _selectedWishlistId,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    try {
      await widget.onSave(step, isEdit: widget.existing != null);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeWishlists =
        widget.wishlists.where((w) => !w.isAchieved || w.id == _selectedWishlistId).toList();

    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Tambah Kebiasaan' : 'Edit Kebiasaan',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nama Kebiasaan',
                hintText: 'Misal: Latihan Gym 30 menit',
                errorText: _titleError,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_titleError != null) {
                  setState(() => _titleError = null);
                }
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<HabitCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: HabitCategory.values
                  .map(
                    (c) => DropdownMenuItem(value: c, child: Text(c.label)),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _category = val);
              },
            ),
            if (activeWishlists.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                initialValue: _selectedWishlistId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Dukung Wishlist (Opsional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Tidak ditautkan'),
                  ),
                  ...activeWishlists.map(
                    (w) => DropdownMenuItem<String?>(
                      value: w.id,
                      child: Text(
                        w.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _selectedWishlistId = val),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Hari Aktif',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      if (_selectedDays.length == 7) {
                        _selectedDays = [1, 2, 3, 4, 5];
                      } else {
                        _selectedDays = List<int>.from(HabitStep.allDays);
                      }
                    });
                  },
                  child: Text(
                    _selectedDays.length == 7 ? 'Hari Kerja' : 'Setiap Hari',
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: HabitStep.allDays.map((day) {
                final selected = _selectedDays.contains(day);
                return FilterChip(
                  label: Text(_dayLabels[day]!),
                  selected: selected,
                  onSelected: (val) {
                    setState(() {
                      if (val && !_selectedDays.contains(day)) {
                        _selectedDays.add(day);
                      } else if (!val && _selectedDays.length > 1) {
                        _selectedDays.remove(day);
                      }
                    });
                  },
                );
              }).toList(),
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
