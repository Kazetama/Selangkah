import 'package:flutter/material.dart';

import '../data/app_controller.dart';
import '../utils/habit_ui_helpers.dart';

class NotesPage extends StatelessWidget {
  final AppController controller;

  const NotesPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final notes = controller.notes;

    if (notes.isEmpty) {
      return const Center(
        child: Text('Belum ada catatan. Tekan tombol + untuk menulis.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: notes.length,
      itemBuilder: (ctx, index) {
        final note = notes[index];
        return Card(
          child: ListTile(
            title: Text(note.content),
            subtitle: Text(HabitUiHelpers.formatNoteDateTime(note.createdAt)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => controller.deleteNote(note),
            ),
          ),
        );
      },
    );
  }
}
