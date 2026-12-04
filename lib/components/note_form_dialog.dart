import 'package:flutter/material.dart';

Future<void> showNoteFormDialog({
  required BuildContext context,
  required Future<void> Function(String content) onSave,
}) async {
  final controller = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Catatan Baru'),
      content: TextField(
        controller: controller,
        maxLines: 4,
        decoration: const InputDecoration(
          hintText: 'Tulis progres atau evaluasi hari ini...',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () async {
            if (controller.text.trim().isEmpty) return;
            await onSave(controller.text);
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}
