import 'package:material_ui/material_ui.dart';

import '../components/activity_form_dialog.dart';
import '../components/daily_checkin_dialog.dart';
import '../components/step_card.dart';
import '../components/step_form_dialog.dart';
import '../data/app_controller.dart';
import '../data/models/daily_log.dart';
import '../data/models/habit_step.dart';
import '../data/models/journey_summary.dart';
import '../data/models/wishlist_item.dart';
import '../utils/habit_ui_helpers.dart';

/// Tab 1: Halaman "Hari Ini" menggunakan CustomScrollView + SliverList.builder
/// untuk rendering hemat memori & mulus di setiap perangkat.
class TodayPage extends StatelessWidget {
  final AppController controller;
  final VoidCallback onOpenWishlistTab;

  const TodayPage({
    super.key,
    required this.controller,
    required this.onOpenWishlistTab,
  });

  Future<void> _confirmDeleteStep(BuildContext context, HabitStep step) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kebiasaan?'),
        content: Text(
          'Kebiasaan "${step.title}" akan dihapus dari daftar aktif. Riwayat hari sebelumnya tetap tersimpan di Perjalanan.',
        ),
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
    await controller.deleteStep(step);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${step.title}" dihapus.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => controller.restoreStep(step),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteActivity(
    BuildContext context,
    DailyActivity activity,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Aktivitas?'),
        content: Text('Hapus catatan "${activity.title}" dari hari ini?'),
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
    if (confirmed == true) {
      await controller.deleteActivity(
        dateKey: controller.todayKey,
        activityId: activity.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final summary = controller.summary;
    final todayLog = controller.todayLog;
    final scheduledSteps = controller.todayScheduledSteps;
    final otherSteps = controller.otherDaySteps;
    final completedCount = controller.todayCompletedScheduledCount;
    final totalCount = scheduledSteps.length;
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;

    final activeWishlists =
        controller.wishlists.where((w) => !w.isAchieved).toList();
    final achievedWishlistsCount =
        controller.wishlists.length - activeWishlists.length;

    return CustomScrollView(
      key: const PageStorageKey<String>('today_scroll'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RepaintBoundary(
                  child: _buildJourneyHeroCard(
                    context,
                    settings.nickname,
                    summary,
                  ),
                ),
                const SizedBox(height: 12),
                _buildWishlistBanner(
                  context,
                  activeWishlists: activeWishlists,
                  achievedCount: achievedWishlistsCount,
                ),
                const SizedBox(height: 12),
                _buildCheckInCard(context, summary.currentDayNumber, todayLog),
                const SizedBox(height: 16),
                _buildHabitSectionHeader(
                  context,
                  completedCount,
                  totalCount,
                  progress,
                ),
              ],
            ),
          ),
        ),
        if (scheduledSteps.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Card(
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      controller.steps.isEmpty
                          ? 'Belum ada kebiasaan. Tekan tombol + untuk mulai langkah pertamamu.'
                          : 'Tidak ada kebiasaan yang dijadwalkan hari ini. Cek "Jadwal Hari Lain" di bawah.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: scheduledSteps.length,
              itemBuilder: (context, index) {
                final step = scheduledSteps[index];
                final linkedWishlist = controller.wishlistById(step.wishlistId);
                return StepCard(
                  step: step,
                  isCompleted: controller.isStepCompletedToday(step.id),
                  linkedWishlistTitle: linkedWishlist?.title,
                  onToggle: (val) => controller.toggleStepForDate(step, val),
                  onEdit: () => showStepFormDialog(
                    context: context,
                    wishlists: controller.wishlists,
                    onSave: (s, {required isEdit}) =>
                        controller.saveStep(s, isEdit: isEdit),
                    existing: step,
                  ),
                  onDelete: () => _confirmDeleteStep(context, step),
                );
              },
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Aktivitas Hari ke-${summary.currentDayNumber}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => showActivityFormDialog(
                    context: context,
                    dayNumber: summary.currentDayNumber,
                    wishlists: controller.wishlists,
                    onSave: (title, {wishlistId}) => controller.addActivity(
                      title: title,
                      wishlistId: wishlistId,
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
          ),
        ),
        if (todayLog.activities.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Belum ada aktivitas tambahan dicatat hari ini. Misalnya: daftar gym, lari sore, atau mulai proyek baru.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: todayLog.activities.length,
              itemBuilder: (context, index) {
                final activity = todayLog.activities[index];
                final scheme = Theme.of(context).colorScheme;
                final linkedWishlist =
                    controller.wishlistById(activity.wishlistId);
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.bolt, color: scheme.primary),
                    title: Text(activity.title),
                    subtitle: Text(
                      linkedWishlist != null
                          ? '${HabitUiHelpers.formatTime(activity.createdAt)} • Menuju: ${linkedWishlist.title}'
                          : HabitUiHelpers.formatTime(activity.createdAt),
                    ),
                    trailing: IconButton(
                      tooltip: 'Hapus aktivitas',
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: () => _confirmDeleteActivity(context, activity),
                    ),
                  ),
                );
              },
            ),
          ),
        if (otherSteps.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Jadwal Hari Lain (${otherSteps.length})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Kebiasaan yang tidak aktif hari ini'),
                children: otherSteps.map((step) {
                  final linkedWishlist =
                      controller.wishlistById(step.wishlistId);
                  return StepCard(
                    step: step,
                    isCompleted: false,
                    linkedWishlistTitle: linkedWishlist?.title,
                    onEdit: () => showStepFormDialog(
                      context: context,
                      wishlists: controller.wishlists,
                      onSave: (s, {required isEdit}) =>
                          controller.saveStep(s, isEdit: isEdit),
                      existing: step,
                    ),
                    onDelete: () => _confirmDeleteStep(context, step),
                  );
                }).toList(),
              ),
            ),
          ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 88)),
      ],
    );
  }

  Widget _buildJourneyHeroCard(
    BuildContext context,
    String? nickname,
    JourneySummary summary,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cleanName = nickname?.trim() ?? '';

    return Card(
      elevation: 0,
      color: scheme.primaryContainer.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cleanName.isEmpty ? 'Halo, Pejuang!' : 'Halo, $cleanName!',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        HabitUiHelpers.formatFullDate(controller.todayDate),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Hari ke-${summary.currentDayNumber}',
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatPill(
                  icon: Icons.local_fire_department_outlined,
                  label: 'Streak: ${summary.currentStreak} hari',
                ),
                _StatPill(
                  icon: Icons.emoji_events_outlined,
                  label: 'Terbaik: ${summary.bestStreak} hari',
                ),
                _StatPill(
                  icon: Icons.stars_outlined,
                  label: 'Lv.${summary.level} ${summary.levelTitle}',
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: summary.levelProgress,
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${summary.xpInCurrentLevel} / ${summary.xpForNextLevel} XP menuju Level ${summary.level + 1}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWishlistBanner(
    BuildContext context, {
    required List<WishlistItem> activeWishlists,
    required int achievedCount,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final spotlight = _pickSpotlightWishlist(activeWishlists);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: scheme.secondaryContainer,
          child: Icon(
            spotlight != null
                ? HabitUiHelpers.categoryIcon(spotlight.category)
                : Icons.flag_outlined,
            color: scheme.onSecondaryContainer,
          ),
        ),
        title: Text(
          spotlight != null
              ? 'Fokus Wishlist: ${spotlight.title}'
              : 'Belum ada wishlist aktif',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          _wishlistBannerSubtitle(
            spotlight: spotlight,
            activeCount: activeWishlists.length,
            achievedCount: achievedCount,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpenWishlistTab,
      ),
    );
  }

  WishlistItem? _pickSpotlightWishlist(List<WishlistItem> active) {
    if (active.isEmpty) return null;
    WishlistItem? earliestTarget;
    for (final item in active) {
      if (item.targetDate == null) continue;
      if (earliestTarget == null ||
          item.targetDate!.isBefore(earliestTarget.targetDate!)) {
        earliestTarget = item;
      }
    }
    return earliestTarget ?? active.first;
  }

  String _wishlistBannerSubtitle({
    required WishlistItem? spotlight,
    required int activeCount,
    required int achievedCount,
  }) {
    if (spotlight == null) {
      if (achievedCount > 0) {
        return '$achievedCount wishlist sudah tercapai! Tambah target barumu.';
      }
      return 'Tetapkan impian besarmu agar tiap langkah terasa bermakna.';
    }
    final remaining = spotlight.daysRemaining(now: controller.now);
    final parts = <String>[];
    if (remaining != null) {
      parts.add('$remaining hari lagi');
    }
    parts.add('$activeCount aktif');
    if (achievedCount > 0) {
      parts.add('$achievedCount tercapai');
    }
    return parts.join(' • ');
  }

  Widget _buildCheckInCard(
    BuildContext context,
    int dayNumber,
    DailyLog todayLog,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasCheckIn =
        todayLog.reflection.trim().isNotEmpty || todayLog.mood != null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Gimana progresmu hari ini?',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                if (todayLog.mood != null)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      HabitUiHelpers.moodIcon(todayLog.mood!),
                      size: 16,
                      color: HabitUiHelpers.moodColor(todayLog.mood!),
                    ),
                    label: Text(todayLog.mood!.label),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              todayLog.reflection.trim().isNotEmpty
                  ? todayLog.reflection
                  : 'Catat sedikit ceritamu hari ini atau aktivitas yang kamu kerjakan untuk melangkah menuju wishlist.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: todayLog.reflection.trim().isNotEmpty
                    ? scheme.onSurface
                    : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => showDailyCheckInDialog(
                    context: context,
                    dayNumber: dayNumber,
                    initialReflection: todayLog.reflection,
                    initialMood: todayLog.mood,
                    onSave: (reflection, mood, {required clearMood}) =>
                        controller.updateDailyCheckIn(
                      reflection: reflection,
                      mood: mood,
                      clearMood: clearMood,
                    ),
                  ),
                  icon: Icon(hasCheckIn ? Icons.edit_note : Icons.mood),
                  label: Text(hasCheckIn ? 'Edit Check-in' : 'Isi Check-in'),
                ),
                OutlinedButton.icon(
                  onPressed: () => showActivityFormDialog(
                    context: context,
                    dayNumber: dayNumber,
                    wishlists: controller.wishlists,
                    onSave: (title, {wishlistId}) => controller.addActivity(
                      title: title,
                      wishlistId: wishlistId,
                    ),
                  ),
                  icon: const Icon(Icons.add_task),
                  label: const Text('Catat Aktivitas'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHabitSectionHeader(
    BuildContext context,
    int completedCount,
    int totalCount,
    double progress,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Kebiasaan Hari Ini',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '$completedCount / $totalCount selesai',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: progress, minHeight: 7),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
