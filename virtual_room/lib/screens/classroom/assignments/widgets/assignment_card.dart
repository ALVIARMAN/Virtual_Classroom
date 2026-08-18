import 'package:flutter/material.dart';

import '../../../../models/app_models.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../shared/utils/classroom_date_format.dart';

class AssignmentCard extends StatelessWidget {
  const AssignmentCard({
    super.key,
    required this.assignment,
    required this.actions,
    this.statusLabel,
    this.scoreLabel,
  });

  final Assignment assignment;
  final List<Widget> actions;
  final String? statusLabel;
  final String? scoreLabel;

  @override
  Widget build(BuildContext context) {
    return VirtualClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(assignment.title, style: Theme.of(context).textTheme.titleMedium),
              ),
              if (statusLabel != null || scoreLabel != null)
                Chip(
                  label: Text(scoreLabel ?? statusLabel!),
                  backgroundColor: scoreLabel != null 
                    ? Theme.of(context).colorScheme.primaryContainer 
                    : null,
                  labelStyle: scoreLabel != null 
                    ? TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold) 
                    : null,
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(assignment.description),
          const SizedBox(height: 8),
          Text('Due ${formatClassroomDate(assignment.deadline)} • ${assignment.maxPoints} points'),
          if (assignment.attachments.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.attach_file, size: 16, color: Theme.of(context).colorScheme.outline),
                const SizedBox(width: 4),
                Text(
                  '${assignment.attachments.length} attachment${assignment.attachments.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    );
  }
}
