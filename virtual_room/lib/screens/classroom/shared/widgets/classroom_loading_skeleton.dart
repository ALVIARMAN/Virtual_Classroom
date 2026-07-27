import 'package:flutter/material.dart';

class ClassroomLoadingSkeleton extends StatelessWidget {
  const ClassroomLoadingSkeleton({super.key, this.itemCount = 3});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 14, width: 180, color: color),
              const SizedBox(height: 10),
              Container(height: 12, width: double.infinity, color: color),
              const SizedBox(height: 8),
              Container(height: 12, width: 240, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
