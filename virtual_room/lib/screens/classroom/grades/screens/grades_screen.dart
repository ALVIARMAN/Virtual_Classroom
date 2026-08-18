import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../widgets/virtual_class_card.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../models/grade_dashboard.dart';
import '../providers/grades_provider.dart';
import '../widgets/grade_distribution_chart.dart';
import '../widgets/grade_trend_chart.dart';
import 'bulk_grade_screen.dart';

class GradesScreen extends ConsumerWidget {
  const GradesScreen({super.key, required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(classroomSessionProvider(classId));

    return session.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(classroomSessionProvider(classId)),
      ),
      data: (sessionData) => sessionData.isTeacher
          ? _TeacherGrades(classId: classId)
          : _StudentGrades(classId: classId),
    );
  }
}

class _TeacherGrades extends ConsumerWidget {
  const _TeacherGrades({required this.classId});

  final String classId;

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      final bytes = await ref.read(gradesRepositoryProvider).exportGradesCsv(classId);
      final file = XFile.fromData(
        Uint8List.fromList(bytes),
        name: 'class_${classId}_grades.csv',
        mimeType: 'text/csv',
      );
      await Share.shareXFiles([file], text: 'Class grades export');
    } catch (e) {
      if (context.mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(teacherGradeDashboardProvider(classId));

    return dashboard.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(teacherGradeDashboardProvider(classId)),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () => ref.read(teacherGradeDashboardProvider(classId).notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Class Overview', style: Theme.of(context).textTheme.titleLarge),
                ),
                IconButton(
                  tooltip: 'Export CSV',
                  onPressed: () => _export(context, ref),
                  icon: const Icon(Icons.download_outlined),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatCard(
                  label: 'Class Average',
                  value: '${data.averagePercentage.toStringAsFixed(1)}%',
                ),
                _StatCard(label: 'Graded Assignments', value: data.perAssignmentStats.length.toString()),
                _StatCard(label: 'Needs Grading', value: data.pendingCount.toString()),
              ],
            ),
            const SizedBox(height: 20),
            Text('Per Assignment Stats', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (data.perAssignmentStats.isEmpty)
              const ClassroomEmptyState(icon: Icons.assignment_outlined, title: 'No assignments graded yet')
            else
              for (final stats in data.perAssignmentStats)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: VirtualClassCard(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      collapsedShape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      title: Text(
                        stats.assignmentTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Average: ${stats.averagePercentage}%'),
                          Text('High: ${stats.high ?? '-'} / ${stats.maxPoints} | Low: ${stats.low ?? '-'} / ${stats.maxPoints}'),
                        ],
                      ),
                      children: [
                        const Divider(height: 1),
                        if (stats.studentMarks.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text('No student marks available'),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: stats.studentMarks.length,
                            itemBuilder: (context, index) {
                              final mark = stats.studentMarks[index];
                              return ListTile(
                                dense: true,
                                title: Text(mark.studentName),
                                trailing: Text(
                                  '${mark.points} / ${stats.maxPoints} pts (${mark.percentage}%)',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            VirtualClassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Grade Distribution', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  GradeDistributionChart(distribution: data.distribution),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (data.pendingCount > 0)
              Card(
                color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                child: ListTile(
                  leading: Icon(Icons.fact_check_outlined, color: Theme.of(context).colorScheme.primary),
                  title: const Text('Go to Bulk Grading', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${data.pendingCount} submissions waiting'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BulkGradeScreen(
                          classId: classId,
                          pending: data.pendingItems,
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            _PerformerSection(title: 'Top Performers', performers: data.topPerformers),
            const SizedBox(height: 16),
            _PerformerSection(title: 'Needs Support', performers: data.lowestPerformers),
            const SizedBox(height: 16),
            Text('Missing Submissions', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (data.missingSubmissions.isEmpty)
              const ClassroomEmptyState(
                icon: Icons.check_circle_outline,
                title: 'Everyone has submitted',
              )
            else
              for (final missing in data.missingSubmissions.take(10))
                Card(
                  child: ListTile(
                    title: Text(missing.studentName),
                    subtitle: Text(missing.assignmentTitle),
                    leading: const Icon(Icons.warning_amber_outlined),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _StudentGrades extends ConsumerWidget {
  const _StudentGrades({required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(studentClassGradesProvider(classId));

    return trend.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(studentClassGradesProvider(classId)),
      ),
      data: (items) {
        final percentages = items.map((p) => p.percentage.toDouble()).toList();
        final avg = percentages.isEmpty
            ? 0.0
            : percentages.reduce((a, b) => a + b) / percentages.length;

        return RefreshIndicator(
          onRefresh: () => ref.read(studentClassGradesProvider(classId).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _StatCard(label: 'Average %', value: '${avg.toStringAsFixed(1)}%'),
                  _StatCard(label: 'Graded Items', value: '${items.length}'),
                  _StatCard(
                    label: 'Latest Score',
                    value: items.isEmpty ? '-' : '${items.last.percentage.toStringAsFixed(0)}%',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              VirtualClassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Performance Trend', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    GradeTrendChart(points: items),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const ClassroomEmptyState(icon: Icons.grade_outlined, title: 'No grades yet'),
              for (final item in items.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: VirtualClassCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.label.isEmpty ? 'Grade' : item.label),
                      subtitle: Text('${item.value} / ${item.maxPoints} points'),
                      trailing: Text('${item.percentage.toStringAsFixed(0)}%'),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PerformerSection extends StatelessWidget {
  const _PerformerSection({required this.title, required this.performers});

  final String title;
  final List<StudentPerformer> performers;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (performers.isEmpty)
          const Text('Not enough data yet')
        else
          for (final p in performers)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text(p.studentName.isNotEmpty ? p.studentName[0] : '?')),
                title: Text(p.studentName),
                subtitle: Text('${p.gradedCount} graded items'),
                trailing: Text('${p.averagePercentage}%'),
              ),
            ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: VirtualClassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
