import 'package:material_ui/material_ui.dart';

import '../components/step_form_dialog.dart';
import '../components/wishlist_form_dialog.dart';
import '../data/app_controller.dart';
import '../data/models/wishlist_item.dart';
import '../utils/habit_ui_helpers.dart';

enum _WishlistFilter { all, active, achieved }

/// Tab 3: Daftar Wishlist / Impian dengan lazy rendering SliverList.builder
/// dan lookup kontribusi O(1) dari AppController.
class WishlistPage extends StatefulWidget {
  final AppController controller;

  const WishlistPage({super.key, required this.controller});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  _WishlistFilter _filter = _WishlistFilter.all;

  Future<void> _confirmDelete(BuildContext context, WishlistItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Wishlist?'),
        content: Text('Wishlist "${item.title}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.controller.deleteWishlist(item);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Wishlist "${item.title}" dihapus.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => widget.controller.restoreWishlist(item),
        ),
      ),
    );
  }

  Future<void> _toggleAchieved(BuildContext context, WishlistItem item) async {
    final willBeAchieved = !item.isAchieved;
    await widget.controller.toggleWishlistAchieved(item);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          willBeAchieved
              ? 'Selamat! "${item.title}" tercapai (+100 XP)!'
              : '"${item.title}" dikembalikan ke daftar aktif.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final all = controller.wishlists;
    final activeCount = all.where((w) => !w.isAchieved).length;
    final achievedCount = all.length - activeCount;

    final filtered = all.where((item) {
      switch (_filter) {
        case _WishlistFilter.all:
          return true;
        case _WishlistFilter.active:
          return !item.isAchieved;
        case _WishlistFilter.achieved:
          return item.isAchieved;
      }
    }).toList();

    return CustomScrollView(
      key: const PageStorageKey<String>('wishlist_scroll'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          sliver: SliverToBoxAdapter(
            child: SegmentedButton<_WishlistFilter>(
              segments: [
                ButtonSegment(
                  value: _WishlistFilter.all,
                  label: Text('Semua (${all.length})'),
                ),
                ButtonSegment(
                  value: _WishlistFilter.active,
                  label: Text('Aktif ($activeCount)'),
                ),
                ButtonSegment(
                  value: _WishlistFilter.achieved,
                  label: Text('Tercapai ($achievedCount)'),
                ),
              ],
              selected: {_filter},
              onSelectionChanged: (selection) {
                setState(() => _filter = selection.first);
              },
            ),
          ),
        ),
        if (filtered.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
            sliver: SliverToBoxAdapter(
              child: Card(
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 42,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        all.isEmpty
                            ? 'Belum ada Wishlist impian'
                            : 'Tidak ada wishlist pada filter ini',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tulis target perubahan yang ingin kamu capai (misalnya: rutin gym tahun depan, belajar skill baru, atau hidup lebih sehat).',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
            sliver: SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                return RepaintBoundary(
                  child: _buildWishlistCard(context, filtered[index]),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildWishlistCard(BuildContext context, WishlistItem item) {
    final controller = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = HabitUiHelpers.categoryColor(item.category);
    final linkedHabits = controller.habitsForWishlist(item.id);
    final contributions = controller.contributionCountForWishlist(item.id);
    final daysRemaining = item.daysRemaining(now: controller.now);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: item.isAchieved
              ? Colors.green.withValues(alpha: 0.5)
              : scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: item.isAchieved
                      ? Colors.green.withValues(alpha: 0.16)
                      : color.withValues(alpha: 0.15),
                  child: Icon(
                    item.isAchieved
                        ? Icons.emoji_events
                        : HabitUiHelpers.categoryIcon(item.category),
                    color: item.isAchieved ? Colors.green : color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          decoration: item.isAchieved
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (item.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opsi wishlist',
                  onSelected: (value) {
                    if (value == 'edit') {
                      showWishlistFormDialog(
                        context: context,
                        existing: item,
                        onSave: (w, {required isEdit}) =>
                            controller.saveWishlist(w, isEdit: isEdit),
                      );
                    } else if (value == 'add_habit') {
                      showStepFormDialog(
                        context: context,
                        wishlists: controller.wishlists,
                        preselectedWishlistId: item.id,
                        onSave: (s, {required isEdit}) =>
                            controller.saveStep(s, isEdit: isEdit),
                      );
                    } else if (value == 'delete') {
                      _confirmDelete(context, item);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'add_habit',
                      child: Row(
                        children: [
                          Icon(Icons.add_circle_outline, size: 18),
                          SizedBox(width: 8),
                          Text('Tambah Kebiasaan Pendukung'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18),
                          SizedBox(width: 8),
                          Text('Hapus'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(item.category.label),
                ),
                if (item.isAchieved && item.achievedAt != null)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: Colors.green,
                    ),
                    label: Text(
                      'Tercapai ${HabitUiHelpers.formatShortDate(item.achievedAt!)}',
                    ),
                  )
                else if (item.targetDate != null && daysRemaining != null)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.event, size: 16),
                    label: Text(
                      '$daysRemaining hari lagi • ${HabitUiHelpers.formatMonthYear(item.targetDate!)}',
                    ),
                  ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.repeat, size: 16),
                  label: Text('${linkedHabits.length} kebiasaan'),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.directions_walk, size: 16),
                  label: Text('$contributions langkah tercatat'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: item.isAchieved
                  ? OutlinedButton.icon(
                      onPressed: () => _toggleAchieved(context, item),
                      icon: const Icon(Icons.replay, size: 18),
                      label: const Text('Buka Kembali'),
                    )
                  : FilledButton.tonalIcon(
                      onPressed: () => _toggleAchieved(context, item),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Tandai Tercapai'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
