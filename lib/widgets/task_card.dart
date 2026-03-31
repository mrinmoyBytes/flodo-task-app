import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final String searchQuery;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    required this.searchQuery,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final isBlocked = provider.isTaskBlocked(task);
    final blockerTask = task.blockedById != null
        ? provider.getTaskById(task.blockedById!)
        : null;

    final isOverdue = task.dueDate.isBefore(DateTime.now()) &&
        task.status != TaskStatus.done;

    return Opacity(
      opacity: isBlocked ? 0.45 : 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isBlocked
                ? AppTheme.border.withOpacity(0.5)
                : task.status == TaskStatus.done
                    ? AppTheme.success.withOpacity(0.25)
                    : AppTheme.border,
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Status chip
                      _StatusChip(status: task.status),
                      const Spacer(),
                      // Due date
                      if (isOverdue)
                        _DueBadge(date: task.dueDate, isOverdue: true)
                      else
                        _DueBadge(date: task.dueDate, isOverdue: false),
                      const SizedBox(width: 8),
                      // Delete
                      GestureDetector(
                        onTap: onDelete,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppTheme.dangerDim,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: AppTheme.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Title with search highlight
                  _HighlightedText(
                    text: task.title,
                    highlight: searchQuery,
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          decoration: task.status == TaskStatus.done
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: AppTheme.textMuted,
                          color: isBlocked
                              ? AppTheme.textSecondary
                              : AppTheme.textPrimary,
                        ),
                  ),
                  if (task.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      task.description,
                      style: Theme.of(context).textTheme.bodyMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (isBlocked && blockerTask != null) ...[
                    const SizedBox(height: 10),
                    _BlockedBanner(blockerTitle: blockerTask.title),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final TaskStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.statusColor(status);
    final dimColor = AppTheme.statusColorDim(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dimColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              fontFamily: 'Syne',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _DueBadge extends StatelessWidget {
  final DateTime date;
  final bool isOverdue;
  const _DueBadge({required this.date, required this.isOverdue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOverdue ? AppTheme.dangerDim : AppTheme.border.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_today_rounded,
            size: 10,
            color: isOverdue ? AppTheme.danger : AppTheme.textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            DateFormat('MMM d').format(date),
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isOverdue ? AppTheme.danger : AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockedBanner extends StatelessWidget {
  final String blockerTitle;
  const _BlockedBanner({required this.blockerTitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.dangerDim,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.danger.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded, size: 12, color: AppTheme.danger),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: 'Blocked by: ',
                style: const TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 11,
                  color: AppTheme.danger,
                ),
                children: [
                  TextSpan(
                    text: blockerTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Highlights matching substring in text
class _HighlightedText extends StatelessWidget {
  final String text;
  final String highlight;
  final TextStyle style;

  const _HighlightedText({
    required this.text,
    required this.highlight,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    if (highlight.isEmpty) {
      return Text(text, style: style);
    }

    final lowerText = text.toLowerCase();
    final lowerHighlight = highlight.toLowerCase();
    final spans = <TextSpan>[];
    int start = 0;

    while (true) {
      final idx = lowerText.indexOf(lowerHighlight, start);
      if (idx == -1) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx)));
      }
      spans.add(TextSpan(
        text: text.substring(idx, idx + highlight.length),
        style: const TextStyle(
          backgroundColor: AppTheme.accentDim,
          color: AppTheme.accent,
          fontWeight: FontWeight.w700,
        ),
      ));
      start = idx + highlight.length;
    }

    return Text.rich(TextSpan(children: spans, style: style));
  }
}
