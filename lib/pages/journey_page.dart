import 'package:material_ui/material_ui.dart';

import '../components/activity_form_dialog.dart';
import '../components/daily_checkin_dialog.dart';
import '../data/app_controller.dart';
import '../data/models/daily_log.dart';
import '../data/models/journey_summary.dart';
import '../utils/habit_ui_helpers.dart';

/// Tab 2: Timeline Perjalanan ("Hari ke-1, Hari ke-2, ... ngapain aja")
/// menggunakan CustomScrollView + SliverList.builder agar tetap mulus di ratusan/ribuan hari.
class JourneyPage extends StatefulWidget {
  final AppController controller;

  const JourneyPage({super.key, required this.controller});

  @override
  State<JourneyPage> createState() => _JourneyPageState();
}

class _JourneyPageState extends State<JourneyPage> {
  bool _fromDayOne = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final summary = controller.summary;
    final logs = controller.journeyLogs(ascending: _fromDayOne);

    return CustomScrollView(
      key: const PageStorageKey<String>('journey_scroll'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RepaintBoundary(child: _buildLevelCard(context, summary)),
                const SizedBox(height: 14),
                _buildMilestonesSection(context, summary),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Jejak Perjalanan Harian',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ChoiceChip(
                      label: Text(_fromDayOne ? 'Dari Hari ke-1' : 'Terbaru'),
                      selected: _fromDayOne,
                      onSelected: (val) => setState(() => _fromDayOne = val),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (logs.isEmpty)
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
                        Icons.timeline,
                        size: 42,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Perjalananmu baru dimulai!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Centang kebiasaan, catat aktivitas, atau isi check-in harian agar Hari ke-1 dan seterusnya terekam di sini.',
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
              itemCount: logs.length,
              itemBuilder: (context, index) {
                final log = logs[index];
                return RepaintBoundary(
                  child: _buildTimelineEntry(context, controller, log),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildLevelCard(BuildContext context, JourneySummary summary) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      color: scheme.secondaryContainer.withValues(alpha: 0.55),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: scheme.primary,
                  child: Text(
                    'L${summary.level}',
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.levelTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${summary.totalXp} Total XP • Hari ke-${summary.currentDayNumber} perjalanan',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: summary.levelProgress,
                minHeight: 7,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    value: '${summary.totalActiveDays}',
                    label: 'Hari Aktif',
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    value: '${summary.currentStreak}',
                    label: 'Streak',
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    value: '${summary.bestStreak}',
                    label: 'Terbaik',
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    value: '${summary.achievedWishlists}',
                    label: 'Wishlist',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMilestonesSection(BuildContext context, JourneySummary summary) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Lencana Milestone',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${summary.unlockedBadgeCount} / ${summary.badges.length} terbuka',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 122,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: summary.badges.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final badge = summary.badges[index];
              return Container(
                width: 156,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: badge.unlocked
                      ? scheme.primaryContainer.withValues(alpha: 0.7)
                      : scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: badge.unlocked
                        ? scheme.primary.withValues(alpha: 0.5)
                        : scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          badge.unlocked
                              ? Icons.workspace_premium
                              : Icons.lock_outline,
                          size: 20,
                          color: badge.unlocked
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        const Spacer(),
                        Text(
                          '${badge.currentValue.clamp(0, badge.targetValue)}/${badge.targetValue}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      badge.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Expanded(
                      child: Text(
                        badge.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: badge.progress,
                        minHeight: 4,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineEntry(
    BuildContext context,
    AppController controller,
    DailyLog log,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dayNumber = controller.dayNumberForKey(log.dateKey);
    final parsedDate =
        JourneySummary.parseDateKey(log.dateKey) ?? controller.todayDate;
    final isToday = log.dateKey == controller.todayKey;

    final habitTitles = log.completedHabitIds.map((id) {
      final snapshot = log.completedHabitSnapshots[id];
      if (snapshot != null && snapshot.trim().isNotEmpty) return snapshot;
      for (final step in controller.steps) {
        if (step.id == id) return step.title;
      }
      return 'Kebiasaan selesai';
    }).toList();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isToday
              ? scheme.primary.withValues(alpha: 0.55)
              : scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isToday
                        ? scheme.primary
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Hari ke-$dayNumber',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isToday
                          ? scheme.onPrimary
                          : scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    HabitUiHelpers.formatFullDate(parsedDate),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (log.mood != null)
                  Icon(
                    HabitUiHelpers.moodIcon(log.mood!),
                    size: 20,
                    color: HabitUiHelpers.moodColor(log.mood!),
                  ),
                IconButton(
                  tooltip: 'Edit refleksi hari ini',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => showDailyCheckInDialog(
                    context: context,
                    dayNumber: dayNumber,
                    initialReflection: log.reflection,
                    initialMood: log.mood,
                    onSave: (reflection, mood, {required clearMood}) =>
                        controller.updateDailyCheckIn(
                      dateKey: log.dateKey,
                      reflection: reflection,
                      mood: mood,
                      clearMood: clearMood,
                    ),
                  ),
                ),
              ],
            ),
            if (habitTitles.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Kebiasaan Selesai (${habitTitles.length})',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: habitTitles
                    .map(
                      (title) => Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(
                          Icons.check_circle,
                          size: 16,
                          color: scheme.primary,
                        ),
                        label: Text(title),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (log.activities.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Aktivitas Dilakukan (${log.activities.length})',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              ...log.activities.map((activity) {
                final wishlist = controller.wishlistById(activity.wishlistId);
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(
                        child: Text(
                          wishlist != null
                              ? '${activity.title} (${wishlist.title})'
                              : activity.title,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            if (log.reflection.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '"${log.reflection}"',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => showActivityFormDialog(
                  context: context,
                  dayNumber: dayNumber,
                  wishlists: controller.wishlists,
                  onSave: (title, {wishlistId}) => controller.addActivity(
                    title: title,
                    dateKey: log.dateKey,
                    wishlistId: wishlistId,
                  ),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Tambah Aktivitas'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String value;
  final String label;

  const _MetricTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
