import csv
import io
from collections import defaultdict

from django.db.models import Avg, Max, Min
from django.http import HttpResponse
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from assignments.models import Assignment
from common.scoping import get_classroom_or_404, is_classroom_teacher
from enrollments.models import Enrollment
from submissions.models import Submission


def _percentage(points, max_points):
    if not max_points:
        return 0
    return round((points / max_points) * 100, 1)


def _distribution_bucket(percentage):
    if percentage < 60:
        return '0-59'
    if percentage < 70:
        return '60-69'
    if percentage < 80:
        return '70-79'
    if percentage < 90:
        return '80-89'
    return '90-100'


class ClassroomGradeStatsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        stats = Submission.objects.filter(
            assignment__classroom=classroom,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).aggregate(
            average=Avg('points_awarded'),
            high=Max('points_awarded'),
            low=Min('points_awarded'),
        )
        return Response({
            'classroom_id': classroom.id,
            'average': stats['average'],
            'high': stats['high'],
            'low': stats['low'],
        })


class ClassroomGradeDashboardView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        if not is_classroom_teacher(request.user, classroom):
            from rest_framework.exceptions import NotFound
            raise NotFound()

        published_submissions = Submission.objects.filter(
            assignment__classroom=classroom,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).select_related('student', 'assignment')

        stats = published_submissions.aggregate(
            average=Avg('points_awarded'),
            high=Max('points_awarded'),
            low=Min('points_awarded'),
        )

        student_scores = defaultdict(list)
        for sub in published_submissions:
            student_scores[sub.student_id].append({
                'points': sub.points_awarded,
                'max_points': sub.assignment.max_points,
                'name': sub.student.full_name,
            })

        performers = []
        for student_id, scores in student_scores.items():
            if not scores:
                continue
            percentages = [_percentage(s['points'], s['max_points']) for s in scores]
            performers.append({
                'student_id': student_id,
                'student_name': scores[0]['name'],
                'average_percentage': round(sum(percentages) / len(percentages), 1),
                'graded_count': len(scores),
            })
        performers.sort(key=lambda x: x['average_percentage'], reverse=True)

        distribution_counts = defaultdict(int)
        for sub in published_submissions:
            bucket = _distribution_bucket(_percentage(sub.points_awarded, sub.assignment.max_points))
            distribution_counts[bucket] += 1

        distribution = [
            {'bucket': bucket, 'count': distribution_counts.get(bucket, 0)}
            for bucket in ('0-59', '60-69', '70-79', '80-89', '90-100')
        ]

        assignment_averages = (
            published_submissions.values('assignment_id', 'assignment__title')
            .annotate(average=Avg('points_awarded'), max_points=Max('assignment__max_points'))
            .order_by('assignment__title')
        )
        per_assignment = [
            {
                'assignment_id': row['assignment_id'],
                'assignment_title': row['assignment__title'],
                'average': round(row['average'], 1) if row['average'] is not None else None,
                'max_points': row['max_points'],
            }
            for row in assignment_averages
        ]

        student_ids = set(
            Enrollment.objects.filter(
                classroom=classroom,
                role=Enrollment.Role.STUDENT,
                status=Enrollment.Status.APPROVED,
            ).values_list('user_id', flat=True)
        )
        published_assignments = Assignment.objects.filter(
            classroom=classroom,
            status=Assignment.Status.PUBLISHED,
        )
        missing = []
        for assignment in published_assignments:
            submitted_ids = set(
                Submission.objects.filter(assignment=assignment).values_list('student_id', flat=True)
            )
            for student_id in student_ids - submitted_ids:
                from django.contrib.auth import get_user_model
                user = get_user_model().objects.filter(pk=student_id).first()
                if user:
                    missing.append({
                        'student_id': student_id,
                        'student_name': user.full_name,
                        'assignment_id': assignment.id,
                        'assignment_title': assignment.title,
                    })

        pending_grading = Submission.objects.filter(
            assignment__classroom=classroom,
            status__in=[Submission.Status.SUBMITTED, Submission.Status.LATE],
        ).exclude(
            grade_status=Submission.GradeStatus.PUBLISHED,
        ).select_related('student', 'assignment').order_by('-submitted_at')[:50]

        pending = [
            {
                'submission_id': s.id,
                'student_id': s.student_id,
                'student_name': s.student.full_name,
                'assignment_id': s.assignment_id,
                'assignment_title': s.assignment.title,
                'status': s.status,
                'submitted_at': s.submitted_at,
                'max_points': s.assignment.max_points,
            }
            for s in pending_grading
        ]

        return Response({
            'classroom_id': classroom.id,
            'average': stats['average'],
            'high': stats['high'],
            'low': stats['low'],
            'top_performers': performers[:5],
            'lowest_performers': list(reversed(performers[-5:])),
            'grade_distribution': distribution,
            'per_assignment_averages': per_assignment,
            'missing_submissions': missing[:50],
            'pending_grading': pending,
        })


class ClassroomStudentGradeTrendView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        submissions = Submission.objects.filter(
            student=request.user,
            assignment__classroom=classroom,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).select_related('assignment').order_by('graded_at')

        trend = [
            {
                'assignment_id': s.assignment_id,
                'assignment_title': s.assignment.title,
                'points_awarded': s.points_awarded,
                'max_points': s.assignment.max_points,
                'percentage': _percentage(s.points_awarded, s.assignment.max_points),
                'graded_at': s.graded_at,
            }
            for s in submissions
        ]
        return Response({'trend': trend, 'classroom_id': classroom.id})


class ClassroomGradesExportView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        classroom = get_classroom_or_404(request.user, pk)
        if not is_classroom_teacher(request.user, classroom):
            from rest_framework.exceptions import NotFound
            raise NotFound()

        submissions = Submission.objects.filter(
            assignment__classroom=classroom,
        ).select_related('student', 'assignment').order_by(
            'student__first_name',
            'student__last_name',
            'assignment__title',
        )

        buffer = io.StringIO()
        writer = csv.writer(buffer)
        writer.writerow([
            'Student',
            'Assignment',
            'Status',
            'Points',
            'Max Points',
            'Percentage',
            'Feedback',
            'Submitted At',
            'Graded At',
        ])
        for s in submissions:
            max_pts = s.assignment.max_points
            pct = (
                _percentage(s.points_awarded, max_pts)
                if s.points_awarded is not None
                else ''
            )
            writer.writerow([
                s.student.full_name,
                s.assignment.title,
                s.status,
                s.points_awarded if s.points_awarded is not None else '',
                max_pts,
                pct,
                s.feedback,
                s.submitted_at.isoformat() if s.submitted_at else '',
                s.graded_at.isoformat() if s.graded_at else '',
            ])

        response = HttpResponse(buffer.getvalue(), content_type='text/csv')
        response['Content-Disposition'] = f'attachment; filename="class_{classroom.id}_grades.csv"'
        return response


class StudentGradeTrendView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        submissions = Submission.objects.filter(
            student=request.user,
            grade_status=Submission.GradeStatus.PUBLISHED,
            points_awarded__isnull=False,
        ).select_related('assignment').order_by('graded_at')

        trend = [
            {
                'assignment_id': s.assignment_id,
                'assignment_title': s.assignment.title,
                'points_awarded': s.points_awarded,
                'max_points': s.assignment.max_points,
                'percentage': _percentage(s.points_awarded, s.assignment.max_points),
                'graded_at': s.graded_at,
            }
            for s in submissions
        ]
        return Response({'trend': trend})
