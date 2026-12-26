import 'package:material_ui/material_ui.dart';

import '../data/models/wishlist_item.dart';

/// Dialog cepat untuk mencatat aktivitas yang dilakukan hari ini ("Hari ke-N ngapain aja").
Future<void> showActivityFormDialog({
  required BuildContext context,
  required int dayNumber,
  required List<WishlistItem> wishlists,
  required Future<void> Function(String title, {String? wishlistId}) onSave,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _ActivityFormDialog(
      dayNumber: dayNumber,
      wishlists: wishlists,
      onSave: onSave,
    ),
  );
}

class _ActivityFormDialog extends StatefulWidget {
  final int dayNumber;
  final List<WishlistItem> wishlists;
  final Future<void> Function(String title, {String? wishlistId}) onSave;

  const _ActivityFormDialog({
    required this.dayNumber,
    required this.wishlists,
    required this.onSave,
  });

  @override
  State<_ActivityFormDialog> createState() => _ActivityFormDialogState();
}

class _ActivityFormDialogState extends State<_ActivityFormDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _selectedWishlistId;
  String? _errorText;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final clean = _controller.text.trim();
    if (clean.isEmpty) {
      setState(() => _errorText = 'Tulis aktivitas yang kamu lakukan.');
      return;
    }

    setState(() {
      _errorText = null;
      _saving = true;
    });

    try {
      await widget.onSave(clean, wishlistId: _selectedWishlistId);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeWishlists =
        widget.wishlists.where((w) => !w.isAchieved).toList();

    return AlertDialog(
      title: Text('Catat Aktivitas • Hari ke-${widget.dayNumber}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Apa yang kamu lakukan hari ini?',
                hintText: 'Misal: Latihan gym 45 menit, daftar member gym...',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            if (activeWishlists.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                initialValue: _selectedWishlistId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Menuju Wishlist (Opsional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Umum (tanpa wishlist)'),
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
