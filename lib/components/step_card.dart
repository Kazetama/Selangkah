import 'package:material_ui/material_ui.dart';

import '../data/models/habit_step.dart';
import '../utils/habit_ui_helpers.dart';

/// Kartu tampilan satu kebiasaan harian dengan status centang hari ini,
/// tautan wishlist (bila ada), serta menu Edit & Hapus yang aman.
class StepCard extends StatelessWidget {
  final HabitStep step;
  final bool isCompleted;
  final String? linkedWishlistTitle;
  final ValueChanged<bool>? onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const StepCard({
    super.key,
    required this.step,
    required this.isCompleted,
    this.linkedWishlistTitle,
    this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = HabitUiHelpers.categoryColor(step.category);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isCompleted
              ? color.withValues(alpha: 0.45)
              : scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onToggle != null ? () => onToggle!(!isCompleted) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (onToggle != null)
                Checkbox(
                  value: isCompleted,
                  activeColor: color,
                  onChanged: (val) => onToggle!(val ?? false),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Icon(
                    HabitUiHelpers.categoryIcon(step.category),
                    color: color,
                  ),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            isCompleted ? TextDecoration.lineThrough : null,
                        color: isCompleted
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MiniTag(
                          icon: HabitUiHelpers.categoryIcon(step.category),
                          label: step.category.label,
                          color: color,
                        ),
                        Text(
                          '• ${step.scheduleLabel}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (linkedWishlistTitle != null &&
                            linkedWishlistTitle!.isNotEmpty)
                          _MiniTag(
                            icon: Icons.flag_outlined,
                            label: linkedWishlistTitle!,
                            color: scheme.primary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opsi kebiasaan',
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => const [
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
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MiniTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
